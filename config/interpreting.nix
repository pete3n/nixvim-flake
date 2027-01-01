# All configuration related to LSPs that applies to every Language.
# Each Language's servers live in ./languages/<name>.nix.
{ pkgs, ... }:
{
  extraPlugins = with pkgs.vimPlugins; [
    nvim-lspconfig
    webapi-vim
  ];

  diagnostic.settings = {
    virtual_lines = {
      current_line = true;
    };
    virtual_text = false;
  };

  # Defaults merged into every enabled server's config.
  lsp.servers."*" = {
    enable = true;
    config = {
      capabilities = {
        textDocument = {
          semanticTokens = {
            multilineTokenSupport = true;
          };
        };
      };
      root_markers = [
        ".git"
      ];
    };
  };

  plugins.lspconfig.enable = true;
}
