# TOML
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.toml;
  langLib = import ./lib.nix { inherit lib pkgs; };
in
{
  options.language_support.toml = langLib.mkLanguageOptions {
    inherit config;
    name = "TOML";
    defaultEnable = true;
  };

  config = lib.mkIf cfg.enable {
    # tombi provides the LSP, formatter, and linter.
    extraPackages = [ pkgs.tombi ];

    lsp.servers.tombi.enable = true;

    plugins.conform-nvim.settings = {
      formatters_by_ft.toml = [ "tombi" ];
      formatters.tombi = {
        command = lib.getExe pkgs.tombi;
        # Offline allows tombi to function without downloading the SchemaStore catalog
        args = [
          "format"
          "--offline"
          "--stdin-filename"
          "$FILENAME"
          "-"
        ];
      };
    };

    language_support.grammars = [ langLib.grammars.toml ];
  };
}
