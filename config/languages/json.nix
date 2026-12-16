# JSON
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.json;
  langLib = import ./lib.nix { inherit lib pkgs; };
in
{
  options.language_support.json = langLib.mkLanguageOptions {
    inherit config;
    name = "JSON";
  };

  config = lib.mkIf cfg.enable {
    extraPackages = [ pkgs.vscode-langservers-extracted ];

    lsp.servers.jsonls.enable = true;

    plugins.conform-nvim.settings = {
      formatters_by_ft.json = [ "prettier" ];
      formatters = langLib.prettierFormatters;
    };

    # TODO: Find a replacement for nodePackages.jsonlint

    # The json grammar also covers .jsonc files.
    language_support.grammars = [ langLib.grammars.json ];
  };
}
