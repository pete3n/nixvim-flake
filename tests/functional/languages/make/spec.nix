# Make: autotools-language-server is the LSP (checked only for attaching),
# mbake formats and checkmake lints through nvim-lint.
{
  filetype = "make";
  grammar.fixture = "check/Makefile";
  lsp = {
    client = "autotools_ls";
    fixture = "check/Makefile";
  };
  format = {
    input = "format/input/Makefile";
    expected = "format/expected/Makefile";
  };
  lint = {
    linter = "checkmake";
    fixture = "check/Makefile";
    # checkmake 0.3 reworded this from "Missing required phony target".
    message = "Required target \"all\" is missing";
  };
}
