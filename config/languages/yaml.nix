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

  # yamllint's own defaults complain about normal YAML and about the way
  # prettier formats it, so saving a file could never clear the warnings.
  yamllintDefaults = pkgs.writeText "yamllint-defaults.yaml" (
    builtins.toJSON {
      extends = "default";
      rules = {
        # Most files hold one document and don't need a leading `---`.
        document-start = "disable";
        # Long commands and URLs are common in CI files.
        line-length = {
          max = 120;
          level = "warning";
        };
        # GitHub workflows use `on:` as a key. Values are still checked.
        truthy.check-keys = false;
        # prettier writes `{ a: 1 }` and puts one space before a comment.
        braces.max-spaces-inside = 1;
        comments.min-spaces-from-content = 1;
      };
    }
  );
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

    plugins.lint = {
      lintersByFt.yaml = [ "yamllint" ];
      # Use our defaults only when the project and the user have no yamllint
      # config. --config-file makes yamllint skip its own search, so look in
      # the same places here, in the same order.
      linters.yamllint.args = [
        "--format"
        "parsable"
        {
          __raw = # lua
            ''
              function()
                local project_config = vim.fs.find({
                	".yamllint",
                	".yamllint.yaml",
                	".yamllint.yml",
                }, {
                	upward = true,
                	type = "file",
                	path = vim.fs.dirname(vim.api.nvim_buf_get_name(0)),
                })[1]
                local config_home = vim.env.XDG_CONFIG_HOME or vim.fs.normalize("~/.config")
                local user_config = vim.fs.normalize(
                	vim.env.YAMLLINT_CONFIG_FILE or vim.fs.joinpath(config_home, "yamllint", "config")
                )
                if vim.fn.filereadable(user_config) == 0 then
                	user_config = nil
                end
                return "--config-file=" .. (project_config or user_config or "${yamllintDefaults}")
              end
            '';
        }
        "-"
      ];
    };

    language_support.grammars = [ langLib.grammars.yaml ];
  };
}
