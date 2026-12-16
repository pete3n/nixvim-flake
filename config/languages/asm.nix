# Assembly
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.asm;
  langLib = import ./lib.nix { inherit lib pkgs; };
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
in
{
  options.language_support.asm = langLib.mkLanguageOptions {
    inherit config;
    name = "Assembly";
    hasDebug = true;
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        extraPackages = [ pkgs.asm-lsp ];

        # TODO: Fix this https://github.com/bergercookie/asm-lsp/issues/193
        lsp.servers.asm_lsp.enable = true;

        plugins.conform-nvim.settings = {
          formatters_by_ft.asm = [ "asmfmt" ];
          formatters.asmfmt = {
            command = lib.getExe pkgs.asmfmt;
            stdin = true;
          };
        };

        language_support.grammars = [ langLib.grammars.asm ];
      }

      (lib.mkIf cfg.debug.enable {
        language_support.activeDebuggers = [ "asm" ];

        # gdb is not supported on Darwin, so use lldb there.
        extraPackages =
          if isDarwin then
            [ pkgs.lldb ]
          else
            [
              pkgs.gdb
              pkgs.rr
            ];

        plugins.dap = {
          adapters.executables =
            if isDarwin then { inherit (langLib.dapAdapters) lldb; } else { inherit (langLib.dapAdapters) gdb; };
          configurations.asm = [
            (langLib.mkLaunchConfiguration {
              adapter = if isDarwin then "lldb" else "gdb";
              prompt = "Path of the executable: ";
            })
          ];
        };
      })
    ]
  );
}
