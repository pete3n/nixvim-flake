# Makefiles
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.make;
  langLib = import ./lib.nix { inherit lib pkgs; };
in
{
  options.language_support.make = langLib.mkLanguageOptions {
    inherit config;
    name = "Make";
  };

  config = lib.mkIf cfg.enable {
    extraPackages = [
      pkgs.mbake # Makefile formatter - TODO: implement
    ];

    plugins.none-ls = {
      enable = true;
      sources.diagnostics.checkmake = {
        enable = true;
        # checkmake 0.3 prints "Error: violations found" on stderr whenever
        # it finds a problem. none-ls takes any stderr as a failed run and
        # drops the diagnostics, so a bad Makefile would look clean.
        settings.ignore_stderr = true;
      };
    };

    language_support.grammars = [ langLib.grammars.make ];
  };
}
