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
}
