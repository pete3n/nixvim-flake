# JSON: jsonls reports syntax errors and duplicate keys, so there is no
# separate linter; prettier formats.
{
  filetype = "json";
  grammar.fixture = "format/expected.json";
  lsp = {
    client = "jsonls";
    fixture = "check/trailing.json";
    message = "Trailing comma";
  };
  format = {
    input = "format/input.json";
    expected = "format/expected.json";
  };
}
