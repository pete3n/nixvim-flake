# Python: ruff is the language server (diagnostics) and the formatter.
{
  filetype = "python";
  grammar.fixture = "format/expected.py";
  lsp = {
    client = "ruff";
    fixture = "check/unused_import.py";
    message = "imported but unused";
  };
  format = {
    input = "format/input.py";
    expected = "format/expected.py";
  };
  # dap-python's "file" configuration runs the current file under debugpy.
  debug = {
    fixture = "debug/main.py";
    configuration = "file";
    line = 2;
    variable = "answer";
    value = "42";
  };
}
