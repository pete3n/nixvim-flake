# C and C++
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.c;
  langLib = import ./lib.nix { inherit lib pkgs; };
  inherit (pkgs.stdenv.hostPlatform) isDarwin;

  # gdb is not supported on Darwin, so use lldb there.
  debugAdapter = if isDarwin then "lldb" else "gdb";
  launch = langLib.mkLaunchConfiguration {
    adapter = debugAdapter;
    prompt = "Path of the executable: ";
  };
in
{
  options.language_support.c = langLib.mkLanguageOptions {
    inherit config;
    name = "C/C++";
    hasDebug = true;
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        # clang-tools provides both clangd and clang-tidy
        extraPackages = [ pkgs.clang-tools ];

        lsp.servers.clangd.enable = true;

        plugins.conform-nvim.settings = {
          formatters_by_ft = {
            c = [ "astyle" ];
            cpp = [ "astyle" ];
          };
          formatters.astyle.command = lib.getExe pkgs.astyle;
        };

        plugins.lint.lintersByFt = {
          c = [ "clangtidy" ];
          cpp = [ "clangtidy" ];
        };

        language_support.grammars = with langLib.grammars; [
          c
          cpp
        ];
      }

      (lib.mkIf cfg.debug.enable {
        language_support.activeDebuggers = [ "c" ];

        extraPackages = [
          pkgs.lldb
          pkgs.libgcc
          pkgs.llvmPackages.bintools-unwrapped # objdump, addr2line, ...
        ]
        ++ lib.optionals (!isDarwin) [
          pkgs.gdb
          pkgs.rr
        ];

        plugins.dap = {
          adapters.executables.${debugAdapter} = langLib.dapAdapters.${debugAdapter};
          configurations = {
            c = [ launch ];
            cpp = [ launch ];
          };
        };
      })
    ]
  );
}
