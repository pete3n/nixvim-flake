# Web: JavaScript, TypeScript, JSX/TSX, HTML and CSS
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.web;
  langLib = import ./lib.nix { inherit lib pkgs; };

  prettierFirst = [
    "prettierd"
    "prettier"
  ];
in
{
  options.language_support.web = langLib.mkLanguageOptions {
    inherit config;
    name = "Web (JavaScript, TypeScript, HTML, CSS)";
  };

  config = lib.mkIf cfg.enable {
    extraPackages = with pkgs; [
      superhtml
      typescript # provides tsserver for typescript-tools
      vscode-langservers-extracted # cssls and eslint
    ];

    # typescript-tools talks to tsserver directly, so there is deliberately
    # no ts_ls server: it would start a second tsserver.
    extraPlugins = [ pkgs.vimPlugins.typescript-tools-nvim ];

    # The eslint language server provides diagnostics and code actions, so
    # there is no separate eslint_d linter.
    lsp.servers = {
      cssls.enable = true;
      eslint.enable = true;
      superhtml.enable = true;
    };

    plugins.conform-nvim.settings = {
      formatters_by_ft = {
        css = prettierFirst;
        html = prettierFirst;
        javascript = prettierFirst;
        javascriptreact = [ "prettier" ];
        typescript = prettierFirst;
        typescriptreact = [ "prettier" ];
      };
      formatters = langLib.prettierFormatters;
    };

    extraConfigLuaPost = # lua
      ''
        require("typescript-tools").setup {
        	settings = {
        		-- spawn additional tsserver instance to calculate diagnostics on it
        		separate_diagnostic_server = true,
        		-- "change"|"insert_leave" determine when the client asks the server about diagnostic
        		publish_diagnostic_on = "insert_leave",
        		-- specify commands exposed as code_actions
        		expose_as_code_action = {},
        		-- nil means use the standard tsserver path resolution
        		tsserver_path = nil,
        		tsserver_plugins = {},
        		-- passed to node's --max-old-space-size
        		tsserver_max_memory = "auto",
        		tsserver_format_options = {},
        		tsserver_file_preferences = {},
        		tsserver_locale = "en",
        		-- mirror of VSCode's `typescript.suggest.completeFunctionCalls`
        		complete_function_calls = false,
        		include_completions_with_insert_text = true,
        		-- CodeLens is experimental and can be slow
        		code_lens = "off",
        		disable_member_code_lens = true,
        		-- Off to avoid clashing with nvim-ts-autotag
        		jsx_close_tag = {
        			enable = false,
        			filetypes = { "javascriptreact", "typescriptreact" },
        		}
        	},
        }
      '';

    language_support.grammars = with langLib.grammars; [
      css
      html
      javascript
      jsdoc
      tsx
      typescript
    ];
  };
}
