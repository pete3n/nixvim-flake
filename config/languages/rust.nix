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

        # rustaceanvim starts and manages rust-analyzer so there is no 
				# no lsp.servers.rust_analyzer or it would start a second rust-analyzer.
        plugins.rustaceanvim = {
          enable = true;

          # nixpkgs runs rustaceanvim's own test suite while building it, and
          # its LSP integration tests fail on aarch64-linux (seen on 26.11,
          # rustaceanvim 9.2.2). TODO: Remove once nixpkgs is fixed.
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

        plugins.rustaceanvim.settings.dap = {
          autoloadConfigurations = true;

          # rustaceanvim prefers codelldb, but only finds it on PATH or
          # through Mason, and Nix keeps it inside the VS Code extension.
          adapter.__raw =
            let
              extension = "${pkgs.vscode-extensions.vadimcn.vscode-lldb}/share/vscode/extensions/vadimcn.vscode-lldb";
              liblldb = "${extension}/lldb/lib/liblldb${pkgs.stdenv.hostPlatform.extensions.sharedLibrary}";
            in
            ''require("rustaceanvim.config").get_codelldb_adapter("${extension}/adapter/codelldb", "${liblldb}")'';
        };
      })
    ]
  );
}
