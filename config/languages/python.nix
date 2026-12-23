# Python
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.python;
  langLib = import ./lib.nix { inherit lib pkgs; };
in
{
  options.language_support.python = langLib.mkLanguageOptions {
    inherit config;
    name = "Python";
    defaultEnable = true;
    hasDebug = true;
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        # ruff is the language server, linter and formatter in one.
        extraPackages = [ pkgs.ruff ];

        lsp.servers.ruff = {
          enable = true;
          config.filetypes = [ "python" ];
        };

        plugins.conform-nvim.settings.formatters_by_ft.python = [ "ruff_format" ];

        language_support.grammars = [ langLib.grammars.python ];
      }

      # dap-python runs the adapter from its own Python with debugpy. The
      # program being debugged uses whatever python is on PATH, which should
      # come from the project's venv or devShell.
      (lib.mkIf cfg.debug.enable {
        language_support.activeDebuggers = [ "python" ];
        plugins.dap-python.enable = true;
      })
    ]
  );
}
