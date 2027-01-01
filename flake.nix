{
  description = "A cross-platform NixVim flake with package, dev-shell, and Docker image outputs";

  inputs = {
    nixvim.url = "github:nix-community/nixvim/nixos-26.11";
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      nixvim,
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      config = import ./config;

      forAllSystems = f: nixpkgs.lib.genAttrs systems f;

      overlaysBySystem = forAllSystems (system: [
        (final: prev: {
          bashdb = prev.bashdb.overrideAttrs (oldAttrs: {
            meta = oldAttrs.meta // {
              platforms = final.lib.platforms.linux ++ final.lib.platforms.darwin;
            };
          });
        })

        (_final: _prev: {
          inherit (nixpkgs-unstable.legacyPackages.${system}) mbake;
        })

        # LLDB 23 always signs its macOS binary with `xcrun codesign`, but the
        # Nix build has no codesign tool. Give it the one from sigtool.
        # Older versions are left alone, so they still come from the binary cache.
        # TODO: Remove once nixpkgs has https://github.com/NixOS/nixpkgs/pull/567008
        (
          final: prev:
          nixpkgs.lib.optionalAttrs (nixpkgs.lib.hasSuffix "-darwin" system) {
            lldb =
              if nixpkgs.lib.versionAtLeast (nixpkgs.lib.getVersion prev.lldb) "23" then
                prev.lldb.overrideAttrs (oldAttrs: {
                  nativeBuildInputs = (oldAttrs.nativeBuildInputs or [ ]) ++ [ final.darwin.sigtool ];
                  cmakeFlags = (oldAttrs.cmakeFlags or [ ]) ++ [ "-DCMAKE_CODESIGN=codesign" ];
                })
              else
                prev.lldb;
          }
        )
      ]);

      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          overlays = overlaysBySystem.${system};
        };

      languageNames = import ./config/languages/list.nix;

      #Turn every Language on or off at once. Used to build the `full`
      # package and the `bare` base.
      setAllLanguages = enable: {
        language_support = nixpkgs.lib.genAttrs languageNames (_name: {
          enable = nixpkgs.lib.mkDefault enable;
        });
      };

      /*
        Neovim build variants:
          default - the Languages whose option defaults to on (see README)
          full    - every Language, every debugger, every grammar
          bare    - no Languages at all; used for the Neovim checks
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
      # setup. Note: the overlays are note applied.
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
            tag = "v26.11";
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
            name = "Pete3n Nixvim v26.11";

            buildInputs = with pkgs; [
              lua-language-server
              luajitPackages.busted
              luajitPackages.luacheck
              mbake
              nil
              nvim
              stylua
            ];

            shellHook = # sh
              ''
                echo "[devShell] Configuring Neovim dev environment"
                export VIMRUNTIME="${runtimePath}"
                export NVIM_RTP="${runtimePath}"
                export NVIM_PACKPATH="${runtimePath}"
                export LUA_PATH="./lua/?.lua;./lua/?/init.lua;./plugin/?.lua;./plugin/?/init.lua;$LUA_PATH"
                alias vim=nvim
                # Debug env vars
                #echo "[devShell] VIMRUNTIME=$VIMRUNTIME"
                #echo "[devShell] LUA_PATH=$LUA_PATH"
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

          # One check per Language to debug inter-language dependencies.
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

          # Check for stray packages in the bare configuration.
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
            "python3"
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

          # The nixd configuration names turn into expressions that nixd runs
          # against the flake you open. A typo in one only shows up as missing
          # completion, with no error, so compare the generated expressions to
          # the ones we expect.
          nixdOptionSets =
            (variants.bare.extend {
              language_support.nix = {
                enable = true;
                nixd = {
                  nixosConfiguration = "laptop";
                  homeConfiguration = "me@laptop";
                  darwinConfiguration = "mac";
                };
              };
            }).config.lsp.servers.nixd.config.settings.nixd.options;
          expectedNixdOptionSets =
            let
              flakeOptions = attrPath: ''(builtins.getFlake ("git+file://" + toString ./.)).${attrPath}.options'';
            in
            {
              nixos.expr = flakeOptions ''nixosConfigurations."laptop"'';
              home_manager.expr = flakeOptions ''homeConfigurations."me@laptop"'';
              nix_darwin.expr = flakeOptions ''darwinConfigurations."mac"'';
            };
          nixdOptionSetsCheck =
            assert lib.assertMsg (nixdOptionSets == expectedNixdOptionSets) ''
              The nixd option sets are not what the nixd.*Configuration options should produce.
              Got:      ${builtins.toJSON nixdOptionSets}
              Expected: ${builtins.toJSON expectedNixdOptionSets}
            '';
            pkgs.runCommand "nixvim-nixd-option-sets-check" { } "touch $out";
        in
        {
          default = startupCheck "The default nixvim configuration" variants.default;
          full = startupCheck "The full nixvim configuration" variants.full;
          closure-leak = closureLeakCheck;
          nixd-option-sets = nixdOptionSetsCheck;
        }
        // perLanguageChecks
      );

      # Functional language tests. Run with:
      # nix build .#functionalTests.<system>.all --keep-going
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
