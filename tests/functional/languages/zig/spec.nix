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
}
