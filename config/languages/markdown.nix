# Markdown
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.markdown;
  langLib = import ./lib.nix { inherit lib pkgs; };

  # Avoid triggering MD013 line-length errors for tables and code_blocks.
  markdownlintDefaults = pkgs.writeText "markdownlint-defaults.json" (
    builtins.toJSON {
      MD013 = {
        tables = false;
        code_blocks = false;
      };
    }
  );
in
{
  options.language_support.markdown = langLib.mkLanguageOptions {
    inherit config;
    name = "Markdown";
    defaultEnable = true;
  };

  config = lib.mkIf cfg.enable {
    extraPackages = with pkgs; [
      marksman
      markdownlint-cli
      python3Packages.pylatexenc
    ];

    lsp.servers.marksman.enable = true;

    plugins.conform-nvim.settings = {
      formatters_by_ft.markdown = [ "prettier" ];
      formatters = langLib.prettierFormatters;
    };

    plugins.lint = {
      lintersByFt.markdown = [ "markdownlint" ];
      # Use a project's own markdownlint config if found.
      linters.markdownlint.args = [
        "--stdin"
        {
          __raw = # lua
            ''
              function()
                local project_config = vim.fs.find({
                	".markdownlint.jsonc",
                	".markdownlint.json",
                	".markdownlint.yaml",
                	".markdownlint.yml",
                	".markdownlintrc",
                }, { upward = true, path = vim.fs.dirname(vim.api.nvim_buf_get_name(0)) })[1]
                return "--config=" .. (project_config or "${markdownlintDefaults}")
              end
            '';
        }
      ];
    };

    plugins.render-markdown.enable = true;

    keymaps = [
      {
        key = "<leader>fr";
        mode = "n";
        action = "<cmd>RenderMarkdown toggle<CR>";
        options = {
          silent = true;
          desc = "render markdown toggle";
        };
      }
    ];

    extraConfigLuaPost = # lua
      ''
        if wk_available then
        	wk.add({
        		{ "<leader>fr", icon = " ", desc = "render markdown toggle" },
        	})
        end
      '';
  };
}
