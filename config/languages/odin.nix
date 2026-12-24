# Odin
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.odin;
  langLib = import ./lib.nix { inherit lib pkgs; };
in
{
  options.language_support.odin = langLib.mkLanguageOptions {
    inherit config;
    name = "Odin";
    hasDebug = true;
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        extraPackages = with pkgs; [
          odin
          ols
        ];

        lsp.servers.ols.enable = true;

        plugins.conform-nvim.settings = {
          formatters_by_ft.odin = [ "odinfmt" ];
          formatters.odinfmt.command = lib.getExe' pkgs.ols "odinfmt";
        };

        language_support.grammars = [ langLib.grammars.odin ];
      }

      (lib.mkIf cfg.debug.enable {
        language_support.activeDebuggers = [ "odin" ];

        extraPackages = [ pkgs.lldb ];

        plugins.dap = {
          adapters.executables = { inherit (langLib.dapAdapters) lldb; };
          configurations.odin = [
            (
              langLib.mkLaunchConfiguration {
                adapter = "lldb";
                prompt = "Path of the executable: ";
              }
              // {
                args = [ ];
              }
            )
          ];
        };
      })
    ]
  );
}
