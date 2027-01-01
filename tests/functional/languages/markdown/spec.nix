# Markdown: marksman gives no diagnostics for a lone file, so the LSP test
# only checks that it attaches; markdownlint provides the diagnostic.
{
  filetype = "markdown";
  grammar.fixture = "format/expected.md";
  lsp = {
    client = "marksman";
    fixture = "format/expected.md";
  };
  format = {
    input = "format/input.md";
    expected = "format/expected.md";
  };
  lint = {
    linter = "markdownlint";
    fixture = "check/headings.md";
    message = "Heading levels should only increment";
    # The fixture's long table row and code line must not count toward
    # MD013's line length (see markdownlintDefaults in markdown.nix).
    absentMessage = "Line length";
  };
}
