# Rust
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.rust;
  langLib = import ./lib.nix { inherit lib pkgs; };
in
{
  options.language_support.rust = langLib.mkLanguageOptions {
    inherit config;
    name = "Rust";
    hasDebug = true;
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        extraPackages = with pkgs; [
          cargo
          clippy
          rust-analyzer
          rustc
          rustfmt
        ];

        # rustaceanvim starts and manages rust-analyzer itself, so there is
        # deliberately no lsp.servers.rust_analyzer entry: it would start a
        # second rust-analyzer.
        plugins.rustaceanvim = {
          enable = true;

          # nixpkgs runs rustaceanvim's own test suite while building it, and
          # its LSP integration tests fail on aarch64-linux (seen on 26.11,
          # rustaceanvim 9.2.2). Skip those tests there only, so the other
          # platforms still use the binary cache. Remove once nixpkgs is fixed.
          package = lib.mkIf (pkgs.stdenv.hostPlatform.system == "aarch64-linux") (
            pkgs.neovimUtils.buildNeovimPlugin {
              luaAttr = pkgs.luajitPackages.rustaceanvim.overrideAttrs { doCheck = false; };
            }
          );

          settings.server.default_settings.rust-analyzer = {
            cargo = {
              buildScripts.enable = true;
              features = "all";
            };

            diagnostics = {
              enable = true;
              styleLints.enable = true;
            };

            checkOnSave = true;
            check = {
              command = "clippy";
              features = "all";
            };

            files.excludeDirs = [
              ".cargo"
              ".direnv"
              ".git"
              "node_modules"
              "target"
            ];

            inlayHints = {
              bindingModeHints.enable = true;
              closureStyle = "rust_analyzer";
              closureReturnTypeHints.enable = "always";
              discriminantHints.enable = "always";
              expressionAdjustmentHints.enable = "always";
              implicitDrops.enable = true;
              lifetimeElisionHints.enable = "always";
              rangeExclusiveHints.enable = true;
            };

            procMacro.enable = true;

            # No rustc.source = "discover": it is only for crates that use
            # the compiler's private APIs (rustc_private). It makes every
            # project run cargo metadata on the compiler's own source, which
            # downloads hundreds of crates. Offline that hangs and holds
            # cargo's package lock, so rust-analyzer never loads the project.
          };
        };

        plugins.conform-nvim.settings = {
          formatters_by_ft.rust = [ "rustfmt" ];
          formatters.rustfmt.command = lib.getExe pkgs.rustfmt;
        };

        language_support.grammars = [ langLib.grammars.rust ];
      }

      # rustaceanvim finds lldb-dap / codelldb on PATH and builds its own
      # debug configurations from cargo metadata.
      (lib.mkIf cfg.debug.enable {
        language_support.activeDebuggers = [ "rust" ];

        extraPackages = [
          pkgs.lldb
          pkgs.vscode-extensions.vadimcn.vscode-lldb
        ];

        plugins.rustaceanvim.settings.dap.autoloadConfigurations = true;
      })
    ]
  );
}
