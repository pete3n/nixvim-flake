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
      sources.diagnostics.checkmake.enable = true;
    };

    language_support.grammars = [ langLib.grammars.make ];
  };
}
