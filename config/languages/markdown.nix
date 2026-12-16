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
in
{
  options.language_support.markdown = langLib.mkLanguageOptions {
    inherit config;
    name = "Markdown";
  };

  config = lib.mkIf cfg.enable {
    extraPackages = with pkgs; [
      marksman
      markdownlint-cli
      python311Packages.pylatexenc # LaTeX rendering for render-markdown
    ];

    lsp.servers.marksman.enable = true;

    plugins.conform-nvim.settings = {
      formatters_by_ft.markdown = [ "prettier" ];
      formatters = langLib.prettierFormatters;
    };

    plugins.lint.lintersByFt.markdown = [ "markdownlint" ];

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

    # markdown and markdown_inline are in the Base Grammar Set already
    # because hover docs and noice need them.
  };
}
