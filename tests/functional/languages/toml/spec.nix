# TOML: tombi is the LSP (which also lints) and the formatter.
{
  filetype = "toml";
  grammar.fixture = "format/expected/settings.toml";
  lsp = {
    client = "tombi";
    fixture = "check/duplicate.toml";
    message = "duplicate key: title";
  };
  format = {
    input = "format/input/settings.toml";
    expected = "format/expected/settings.toml";
  };
}
