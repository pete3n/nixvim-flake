# Assembly
#
# Neovim calls .s, .S and .asm files "asm" and .nasm files "nasm"; both get
# asm-lsp and a Treesitter grammar.
#
# asm-lsp picks its instruction set from the machine it runs on (x86-64 on
# x86_64, ARM64 on aarch64) and assumes the GNU assembler. A project can
# choose others in a .asm-lsp.toml (see README). Its diagnostics come from
# running gcc or clang on the file, so they only appear when the project
# provides one; this configuration ships no assembler, the same way Python
# uses the project's own interpreter.
#
# The debugger only debugs programs for the machine's own CPU.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.asm;
  langLib = import ./lib.nix { inherit lib pkgs; };
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
in
{
  options.language_support.asm = langLib.mkLanguageOptions {
    inherit config;
    name = "Assembly";
    hasDebug = true;
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        extraPackages = [ pkgs.asm-lsp ];

        lsp.servers.asm_lsp = {
          enable = true;
          # lspconfig leaves out nasm, but asm-lsp understands NASM too.
          config.filetypes = [
            "asm"
            "nasm"
            "vmasm"
          ];
        };

        plugins.conform-nvim.settings = {
          formatters_by_ft = {
            asm = [ "asmfmt" ];
            nasm = [ "nasmfmt" ];
          };
          # nasmfmt rewrites files in place unless it is given "-", which
          # makes it read the buffer from stdin and print the result.
          formatters.nasmfmt = {
            command = lib.getExe pkgs.nasmfmt;
            args = [ "-" ];
            stdin = true;
          };
          # asmfmt only knows Go's assembler syntax and would restyle GNU or
          # NASM files into it, so it runs only on files that look like Go
          # assembly. Go writes every symbol as name(SB).
          formatters.asmfmt = {
            command = lib.getExe pkgs.asmfmt;
            stdin = true;
            condition.__raw = # lua
              ''
                function(_, context)
                  local lines = vim.api.nvim_buf_get_lines(context.buf, 0, 500, false)
                  for _, line in ipairs(lines) do
                    if line:find("(SB)", 1, true) then
                      return true
                    end
                  end
                  return false
                end
              '';
          };
        };

        language_support.grammars = with langLib.grammars; [
          asm
          nasm
        ];
      }

      (lib.mkIf cfg.debug.enable {
        language_support.activeDebuggers = [ "asm" ];

        # gdb is not supported on Darwin.
        extraPackages =
          if isDarwin then
            [ pkgs.lldb ]
          else
            [
              pkgs.gdb
              pkgs.rr
            ];

        plugins.dap = {
          adapters.executables =
            if isDarwin then { inherit (langLib.dapAdapters) lldb; } else { inherit (langLib.dapAdapters) gdb; };
          configurations.asm = [
            (langLib.mkLaunchConfiguration {
              adapter = if isDarwin then "lldb" else "gdb";
              prompt = "Path of the executable: ";
            })
          ];
        };
      })
    ]
  );
}
