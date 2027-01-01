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
  # The "Bash Debug" adapter runs the current file under bashdb. bashdb
  # traces the script from inside bash, so unlike compiled code this is not
  # `native` and still runs on macOS.
  debug = {
    fixture = "debug/main.sh";
    configuration = "Launch file";
    # bashdb always pauses on the script's first command (line 2).
    stopsOnEntry = true;
    line = 3;
    # The adapter lists no script variables, only $PWD and $?, so the value
    # is read the way a watch expression would. It answers with the text
    # bashdb printed, wrapped in single quotes.
    expression = "$answer";
    value = "'42'";
  };
}
