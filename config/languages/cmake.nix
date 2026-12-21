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
      # conform's built-in formatter is called cmake_format (underscore). The
      # dashed name made a new formatter with no arguments, which never
      # reformatted anything.
      formatters_by_ft.cmake = [ "cmake_format" ];
      formatters.cmake_format.command = lib.getExe pkgs.cmake-format;
    };

    language_support.grammars = [ langLib.grammars.cmake ];
  };
}
