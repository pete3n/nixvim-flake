# YAML: yamlls reports syntax errors, yamllint style problems.
{
  filetype = "yaml";
  grammar.fixture = "format/expected.yaml";
  lsp = {
    client = "yamlls";
    fixture = "check/nested.yaml";
    message = "Nested mappings are not allowed";
  };
  format = {
    input = "format/input.yaml";
    expected = "format/expected.yaml";
  };
  lint = {
    linter = "yamllint";
    fixture = "check/no_start.yaml";
    message = "missing document start";
  };
}
