# Zig: zls reports ast-check errors and also formats (through conform's
# LSP fallback, so the format test waits for zls first).
{
  filetype = "zig";
  grammar.fixture = "format/expected.zig";
  lsp = {
    client = "zls";
    fixture = "check/unused.zig";
    message = "unused local constant";
  };
  format = {
    input = "format/input.zig";
    expected = "format/expected.zig";
    waitForLsp = "zls";
  };
  # zlint lints every .zig file under the working directory and nvim-lint
  # keeps the ones for this buffer. Its no-print rule (on by default) flags
  # std.debug.print.
  lint = {
    linter = "zlint";
    fixture = "lint/print.zig";
    message = "Using `std.debug.print` is not allowed";
  };
  # Built with -fllvm: Zig's own code generator (its default for Debug
  # builds on x86_64) writes debug info LLDB can't read, so LLDB stops at the
  # breakpoint but shows no local variables. That depends on how a program
  # is built, not on this configuration; a project can set `.use_llvm = true`
  # in build.zig for the same effect.
  debug = {
    fixture = "debug/main.zig";
    build = [
      "zig"
      "build-exe"
      "-O"
      "Debug"
      "-fllvm"
      "-femit-bin=debug/main"
      "debug/main.zig"
    ];
    configuration = "Launch";
    # A debugger for compiled code: skipped on macOS (see default.nix).
    native = true;
    program = "debug/main";
    line = 8;
    variable = "answer";
    value = "42";
  };
}
