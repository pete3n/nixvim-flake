# All configuration related to completing code/text

{ config, ... }:
{
  plugins = {
    blink-cmp = {
      enable = true;
      settings = {
        keymap = {
          preset = "default";
        };
        appearance = {
          nerd_font_variant = "mono";
        };
        sources = {
          default = [
            "lsp"
            "path"
            "snippets"
            "buffer"
          ];
          per_filetype = {
            sql = [
              "snippets"
              "dadbod"
              "buffer"
            ];
          };
        };
        completion = {
          documentation = {
            auto_show = true;
            auto_show_delay_ms = 300;
          };
        };
        fuzzy = {
          implementation = "prefer_rust_with_warning";
        };
      };
    };
    luasnip.enable = true;
    friendly-snippets.enable = true;
    lspkind.enable = true;
    nvim-autopairs = {
      enable = true;
      settings = {
        check_ts = true;
      };
    };
    vim-dadbod-completion.enable = config.plugins.vim-dadbod.enable; # Dependency
    vim-dadbod-ui.enable = config.plugins.vim-dadbod.enable; # Dependency
  };
}
