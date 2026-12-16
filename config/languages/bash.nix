# Bash and POSIX shell
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.bash;
  langLib = import ./lib.nix { inherit lib pkgs; };
in
{
  options.language_support.bash = langLib.mkLanguageOptions {
    inherit config;
    name = "Bash";
    hasDebug = true;
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        extraPackages = with pkgs; [
          bash-language-server
          shellcheck
        ];

        lsp.servers.bashls.enable = true;

        plugins.conform-nvim.settings = {
          formatters_by_ft = {
            sh = [ "shfmt" ];
            bash = [ "shfmt" ];
          };
          formatters.shfmt.command = lib.getExe pkgs.shfmt;
        };

        plugins.lint.lintersByFt = {
          sh = [ "shellcheck" ];
          bash = [ "shellcheck" ];
        };

        language_support.grammars = [ langLib.grammars.bash ];
      }

      # bashdb is a terminal debugger only; there is no DAP adapter wired up
      # for it yet, so it does not count towards activeDebuggers.
      (lib.mkIf cfg.debug.enable {
        extraPackages = [ pkgs.bashdb ];
      })
    ]
  );
}
