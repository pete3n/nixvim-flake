# Rust: rustaceanvim's rust-analyzer reports the type mismatch natively, or
# through clippy once the file is saved; either wording is accepted.
{
  filetype = "rust";
  # cargo links with the system C linker, which users have and the
  # configuration doesn't ship; the debug build needs one.
  testInputs = [ "stdenv.cc" ];
  grammar.fixture = "format/expected.rs";
  timeout = 300;
  lsp = {
    client = "rust-analyzer";
    fixture = "check/src/main.rs";
    save = true;
    message = [
      "expected i32"
      "mismatched types"
    ];
  };
  format = {
    input = "format/input.rs";
    expected = "format/expected.rs";
  };
  # Debugged the way a user does it: ":RustLsp debug" with the cursor in
  # main. rustaceanvim asks rust-analyzer for the target, builds it with
  # cargo and starts codelldb, so the test waits for rust-analyzer first.
  debug = {
    fixture = "debug/src/main.rs";
    waitForLsp = "rust-analyzer";
    command = "RustLsp debug";
    commandLine = 1;
    line = 3;
    variable = "answer";
    value = "42";
    # A debugger for compiled code: skipped on macOS (see default.nix).
    native = true;
  };
}
