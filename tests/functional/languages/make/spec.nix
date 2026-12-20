# Make: checkmake runs through none-ls, which shows up as the "null-ls"
# LSP client. There is no formatter yet (mbake is a TODO).
{
  filetype = "make";
  grammar.fixture = "check/Makefile";
  lsp = {
    client = "null-ls";
    fixture = "check/Makefile";
    save = true;
    message = "Missing required phony target";
  };
}
