# Bash: bashls runs shellcheck itself, and nvim-lint runs it separately.
{
  filetype = "sh";
  grammar.fixture = "format/expected.sh";
  lsp = {
    client = "bashls";
    fixture = "check/unused.sh";
    message = "appears unused";
  };
  format = {
    input = "format/input.sh";
    expected = "format/expected.sh";
  };
  lint = {
    linter = "shellcheck";
    fixture = "check/unused.sh";
    message = "appears unused";
  };
}
