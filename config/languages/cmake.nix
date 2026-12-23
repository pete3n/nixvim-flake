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
    extraPackages = [
      pkgs.cmake-language-server
      # nvim-lint runs a bare "cmake-lint", so its package must be on PATH.
      pkgs.cmake-format
    ];

    lsp.servers.cmake.enable = true;

    plugins.conform-nvim.settings = {
      # conform's built-in formatter is called cmake_format.
      formatters_by_ft.cmake = [ "cmake_format" ];
      formatters.cmake_format.command = lib.getExe pkgs.cmake-format;
    };

    # cmake-lint comes in the cmake-format package.
    plugins.lint.lintersByFt.cmake = [ "cmake_lint" ];

    language_support.grammars = [ langLib.grammars.cmake ];
  };
}
