# Zig
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.zig;
  langLib = import ./lib.nix { inherit lib pkgs; };
in
{
  options.language_support.zig = langLib.mkLanguageOptions {
    inherit config;
    name = "Zig";
    hasDebug = true;
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        extraPackages = with pkgs; [
          zig
          zls
          # The Zig linter. pkgs.zlint is an unrelated X.509 certificate linter.
          zig-zlint
        ];

        lsp.servers.zls.enable = true;

        plugins.lint.lintersByFt.zig = [ "zlint" ];

        language_support.grammars = [ langLib.grammars.zig ];
      }

      (lib.mkIf cfg.debug.enable {
        language_support.activeDebuggers = [ "zig" ];

        extraPackages = [ pkgs.lldb ];

        plugins.dap = {
          adapters.executables = { inherit (langLib.dapAdapters) lldb; };
          configurations.zig = [
            (
              langLib.mkLaunchConfiguration {
                adapter = "lldb";
                prompt = "Root path of executable: ";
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
