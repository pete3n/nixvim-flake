# YAML
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.yaml;
  langLib = import ./lib.nix { inherit lib pkgs; };
in
{
  options.language_support.yaml = langLib.mkLanguageOptions {
    inherit config;
    name = "YAML";
    defaultEnable = true;
  };

  config = lib.mkIf cfg.enable {
    extraPackages = with pkgs; [
      yaml-language-server
      yamllint
    ];

    lsp.servers.yamlls.enable = true;

    plugins.conform-nvim.settings = {
      formatters_by_ft.yaml = [
        "prettierd"
        "prettier"
      ];
      formatters = langLib.prettierFormatters;
    };

    plugins.lint.lintersByFt.yaml = [ "yamllint" ];

    language_support.grammars = [ langLib.grammars.yaml ];
  };
}
