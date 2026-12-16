# CMake
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.cmake;
  langLib = import ./lib.nix { inherit lib pkgs; };
in
{
  options.language_support.cmake = langLib.mkLanguageOptions {
    inherit config;
    name = "CMake";
  };

  config = lib.mkIf cfg.enable {
    extraPackages = [ pkgs.cmake-language-server ];

    lsp.servers.cmake.enable = true;

    plugins.conform-nvim.settings = {
      formatters_by_ft.cmake = [ "cmake-format" ];
      formatters.cmake-format.command = lib.getExe pkgs.cmake-format;
    };

    language_support.grammars = [ langLib.grammars.cmake ];
  };
}
