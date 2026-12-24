# Assembly: Go, GNU (GAS) and NASM sources. asm-lsp's diagnostics come from
# running gcc or clang on the file, which the test brings (see testInputs).
{
  filetype = "asm";
  testInputs = [ "stdenv.cc" ];
  grammar = [
    { fixture = "format/gas.s"; }
    {
      fixture = "format/nasm-input.nasm";
      filetype = "nasm";
    }
  ];
  lsp = {
    client = "asm_lsp";
    fixture = "lsp/bad.s";
    save = true;
    # The GNU assembler and clang word an unknown instruction differently.
    # The bad instruction has no operands, because x86 operands are
    # themselves errors to an ARM assembler and clang then reports those
    # instead.
    message = [
      "notaninstruction"
      "mnemonic"
    ];
  };
  format = [
    # asmfmt formats Go assembly.
    {
      input = "format/go-input.s";
      expected = "format/go-expected.s";
    }
    # asmfmt only knows Go's syntax, so it must not touch a GAS file.
    {
      input = "format/gas.s";
      expected = "format/gas.s";
      noFormatter = true;
    }
    # nasmfmt formats NASM.
    {
      input = "format/nasm-input.nasm";
      expected = "format/nasm-expected.nasm";
    }
  ];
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
