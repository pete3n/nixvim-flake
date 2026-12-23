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
    extraPackages = with pkgs; [
      autotools-language-server
      checkmake
      mbake
    ];

    # Also covers automake (Makefile.am) and autoconf (configure.ac) files.
    lsp.servers.autotools_ls.enable = true;

    plugins.conform-nvim.settings = {
      # conform calls mbake's formatter "bake".
      formatters_by_ft.make = [ "bake" ];
      formatters.bake.command = lib.getExe pkgs.mbake;
    };

    # checkmake prints "Error: violations found" on stderr whenever it finds
    # a problem. nvim-lint reads only stdout here, so that line is ignored.
    plugins.lint.lintersByFt.make = [ "checkmake" ];

    language_support.grammars = [ langLib.grammars.make ];
  };
}
