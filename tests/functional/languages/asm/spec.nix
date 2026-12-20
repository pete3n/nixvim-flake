# Assembly: asm-lsp gives no diagnostics without a project config, so the
# LSP test only checks that it attaches.
{
  filetype = "asm";
  grammar.fixture = "format/expected.s";
  lsp = {
    client = "asm_lsp";
    fixture = "format/expected.s";
  };
  format = {
    input = "format/input.s";
    expected = "format/expected.s";
  };
}
