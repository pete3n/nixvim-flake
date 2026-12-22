# Assembly: asm-lsp gives no diagnostics without a project config, so the
# LSP test only checks that it attaches.
{
  filetype = "asm";
  testInputs = [ "stdenv.cc" ];
  grammar.fixture = "format/expected.s";
  lsp = {
    client = "asm_lsp";
    fixture = "format/expected.s";
  };
  format = {
    input = "format/input.s";
    expected = "format/expected.s";
  };
  # The configuration ships no assembler or linker (users bring their own),
  # so the test brings the platform's usual C toolchain, which has both.
  # Assembly only builds for one CPU, so each has its own fixture, and it
  # has no named variables, so the test reads the register set to 42.
  debug = {
    configuration = "Launch";
    program = "debug/main";
    line = 5;
    value = "42";
    # A debugger for compiled code: skipped on macOS (see default.nix).
    native = true;
    perCpu = {
      x86_64 = {
        fixture = "debug/x86_64.s";
        build = [
          "cc"
          "-g"
          "-nostdlib"
          "-static"
          "-o"
          "debug/main"
          "debug/x86_64.s"
        ];
        variable = "rax";
      };
      aarch64 = {
        fixture = "debug/aarch64.s";
        build = [
          "cc"
          "-g"
          "-nostdlib"
          "-static"
          "-o"
          "debug/main"
          "debug/aarch64.s"
        ];
        variable = "x0";
      };
    };
  };
}
