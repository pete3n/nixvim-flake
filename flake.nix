{
  description = "A cross-platform NixVim flake with package, dev-shell, and Docker image outputs";

  inputs = {
    nixvim.url = "github:nix-community/nixvim/main";
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixvim,
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin" # Not tested on bare metal
      ];

      config = import ./config;

      forAllSystems = f: nixpkgs.lib.genAttrs systems f;

      overlaysBySystem = forAllSystems (
        system:
        [
          (final: prev: {
            bashdb = prev.bashdb.overrideAttrs (oldAttrs: {
              meta = oldAttrs.meta // {
                platforms = final.lib.platforms.linux ++ final.lib.platforms.darwin;
              };
            });
          })

          (_final: _prev: {
            inherit (nixpkgs.legacyPackages.${system}) mbake;
          })

        ]
        # No rustfmt override here. A Darwin-only rustfmt overlay (added
        # 2025-07 for a linker bug) changed rustfmt's hash, so nothing that
        # depends on it matched cache.nixos.org: rust-bindgen wraps rustfmt,
        # aws-lc uses bindgen, pnpm uses aws-lc, and the bash/TypeScript
        # language servers use pnpm. Darwin CI built that whole chain from
        # source (~40 minutes) on every run. Use the cached nixpkgs rustfmt.
      );

      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          overlays = overlaysBySystem.${system};
        };

      languageNames = import ./config/languages/list.nix;

      /*
        Turn every Language on or off at once. Used to build the `full`
        package and the `bare` base that the per-Language checks start from.
        mkDefault lets a later `.extend` (e.g. one per-Language check) flip a
        single Language without a conflicting-definition error.
      */
      setAllLanguages = enable: {
        language_support = nixpkgs.lib.genAttrs languageNames (_name: {
          enable = nixpkgs.lib.mkDefault enable;
        });
      };

      /*
        The Neovim builds this flake knows about, for one system:
          default - Lua and Nix only (the option defaults)
          full    - every Language, every debugger, every grammar
          bare    - no Languages at all; used by the checks
      */
      nvimVariantsFor =
        system:
        let
          default = nixvim.legacyPackages.${system}.makeNixvimWithModule {
            pkgs = pkgsFor system;
            module = config;
          };
        in
        {
          inherit default;
          full = default.extend (
            nixpkgs.lib.recursiveUpdate (setAllLanguages true) { language_support.allGrammars = true; }
          );
          bare = default.extend (setAllLanguages false);
        };
    in
    {
      # Bring this configuration into your own nixvim, home-manager or NixOS
      # setup. Note: the overlays above are not applied for you there.
      nixvimModules.default = config;

      packages = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          inherit (nvimVariantsFor system) default full;
          isLinux = pkgs.stdenv.hostPlatform.isLinux;
        in
        {
          inherit default full;
        }
        // pkgs.lib.optionalAttrs isLinux {
          # The container is meant to work out of the box, so it ships `full`.
          dockerImage = pkgs.dockerTools.buildImage {
            name = "nixvim-dev-container";
            tag = "unstable";
            copyToRoot = pkgs.buildEnv {
              name = "nixvim-docker-root";
              paths = [
                full
                pkgs.git
                pkgs.curl
                pkgs.bashInteractive
              ];
            };
            config = {
              Cmd = [ "${full}/bin/nvim" ];
              Env = [
                "HOME=/root"
                "TERM=xterm-256color"
                "VIMRUNTIME=${full}/share/nvim/runtime"
              ];
            };
          };
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          nvim = self.packages.${system}.default;
          runtimePath = "${nvim}/share/nvim/runtime";
        in
        {
          default = pkgs.mkShell {
            name = "Nixvim unstable dev-shell";

            buildInputs = with pkgs; [
              lua-language-server
              luajitPackages.busted
              luajitPackages.luacheck
              mbake
              nil
              nvim
              stylua
            ];

            shellHook = ''
							echo "[devShell] Configuring Neovim dev environment"
              export VIMRUNTIME="${runtimePath}"
              export NVIM_RTP="${runtimePath}"
              export NVIM_PACKPATH="${runtimePath}"
              export LUA_PATH="./lua/?.lua;./lua/?/init.lua;./plugin/?.lua;./plugin/?/init.lua;$LUA_PATH"
							echo "[devShell] VIMRUNTIME=$VIMRUNTIME"
							#echo "[devShell] LUA_PATH=$LUA_PATH"

              alias vim=nvim
            '';
          };
        }
      );

      checks = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          inherit (pkgs) lib;
          variants = nvimVariantsFor system;
          nixvimLib = nixvim.lib.${system};

          # Start Neovim and fail on any error during startup.
          startupCheck =
            name: nvim:
            nixvimLib.check.mkTestDerivationFromNvim {
              inherit nvim name;
            };

          # One check per Language: everything else off, only this one on
          # (with its debugger). Catches hidden links between Languages.
          perLanguageChecks = lib.listToAttrs (
            map (
              name:
              lib.nameValuePair "language-${name}" (
                startupCheck "Only the ${name} Language" (
                  variants.bare.extend { language_support.${name}.enable = true; }
                )
              )
            ) languageNames
          );

          /*
            With every Language off, none of the heavy toolchains may be in
            the closure. If one shows up, some Language Module (or Shared
            Configuration) is installing it without checking its switch.
          */
          forbiddenInBare = [
            "cargo"
            "clang"
            "clang-tools"
            "clang-wrapper"
            "delve"
            "gdb"
            "go"
            "lldb"
            "nodejs"
            "nodejs-slim"
            "python3" # once came in through full git's git-p4; see editing.nix
            "rustc"
            "rustc-wrapper"
            "typescript"
            "zig"
          ];
          closureLeakCheck =
            pkgs.runCommand "nixvim-bare-closure-leak-check"
              {
                closure = pkgs.closureInfo { rootPaths = [ variants.bare ]; };
                pattern = "^${builtins.storeDir}/[a-z0-9]{32}-(${lib.concatStringsSep "|" forbiddenInBare})-[0-9]";
              }
              ''
                if grep -E "$pattern" "$closure/store-paths"; then
                  echo "These packages leaked into the closure with every Language disabled." >&2
                  exit 1
                fi
                touch "$out"
              '';
        in
        {
          default = startupCheck "The default nixvim configuration" variants.default;
          full = startupCheck "The full nixvim configuration" variants.full;
          closure-leak = closureLeakCheck;
        }
        // perLanguageChecks
      );

      /*
        Functional Tests: does each Language's tooling actually work against
        real files? Deliberately a non-standard output, not `checks`, so
        `nix flake check` stays fast; CI builds these in its own workflow:
          nix build .#functionalTests.<system>.all --keep-going
      */
      functionalTests = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
        in
        import ./tests/functional {
          inherit pkgs languageNames;
          inherit (pkgs) lib;
          inherit (nvimVariantsFor system) bare;
        }
      );

      formatter = forAllSystems (system: (import nixpkgs { inherit system; }).nixfmt);
    };
}
