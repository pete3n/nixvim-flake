# Odin: ols runs `odin check` when a file is saved and reports its errors,
# so the LSP test saves first.
{
  filetype = "odin";
  grammar.fixture = "format/expected.odin";
  lsp = {
    client = "ols";
    fixture = "check/undeclared.odin";
    save = true;
    message = "Undeclared name";
  };
  format = {
    input = "format/input.odin";
    expected = "format/expected.odin";
  };
  # Odin bundles its own clang and lld, so the build needs nothing else.
  debug = {
    fixture = "debug/main.odin";
    build = [
      "odin"
      "build"
      "debug/main.odin"
      "-file"
      "-debug"
      "-out:debug/main"
    ];
    configuration = "Launch";
    # A debugger for compiled code: skipped on macOS (see default.nix).
    native = true;
    program = "debug/main";
    line = 7;
    variable = "answer";
    value = "42";
  };
}
