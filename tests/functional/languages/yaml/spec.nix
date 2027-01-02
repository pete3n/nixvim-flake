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
    fixture = "check/workflow.yaml";
    message = "duplication of key";
    # The fixture is otherwise ordinary YAML as prettier writes it, so these
    # must stay quiet (see yamllintDefaults in yaml.nix).
    absentMessage = [
      "missing document start"
      "line too long"
      "truthy value"
      "too many spaces inside braces"
      "too few spaces before comment"
    ];
  };
}
