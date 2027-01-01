# XML
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.xml;
  langLib = import ./lib.nix { inherit lib pkgs; };
  xmllint = lib.getExe' pkgs.libxml2 "xmllint";
in
{
  options.language_support.xml = langLib.mkLanguageOptions {
    inherit config;
    name = "XML";
    defaultEnable = true;
  };

  config = lib.mkIf cfg.enable {
    plugins.conform-nvim.settings = {
      formatters_by_ft.xml = [ "xmllint" ];
      formatters.xmllint.command = xmllint;
    };

    # Create a basic xmlling linter for nvim-lint; read the buffer on stdin
    # and print on stderr as "-:<line>: parser error : <message>".
    plugins.lint = {
      customLinters.xmllint = {
        cmd = xmllint;
        args = [
          "--noout"
          "-"
        ];
        stdin = true;
        stream = "stderr";
        ignore_exitcode = true;
        parser.__raw = ''
          require("lint.parser").from_pattern(
          	"^%-:(%d+): (.+)$",
          	{ "lnum", "message" },
          	nil,
          	{ source = "xmllint", severity = vim.diagnostic.severity.ERROR }
          )
        '';
      };
      lintersByFt.xml = [ "xmllint" ];
    };

    language_support.grammars = [ langLib.grammars.xml ];
  };
}
