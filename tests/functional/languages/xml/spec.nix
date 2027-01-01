# XML: no LSP (see config/languages/xml.nix); xmllint lints and formats.
{
  filetype = "xml";
  grammar.fixture = "format/expected.xml";
  format = {
    # xmllint adds an <?xml ...?> declaration to files without one, so the
    # fixtures have one already.
    input = "format/input.xml";
    expected = "format/expected.xml";
  };
  lint = {
    linter = "xmllint";
    fixture = "check/mismatch.xml";
    message = "Opening and ending tag mismatch";
  };
}
