# C/C++: clangd and clang-tidy both report the undeclared identifier
# (clangd capitalises the message; matching ignores case).
{
  filetype = "c";
  grammar.fixture = "format/expected.c";
  lsp = {
    client = "clangd";
    fixture = "check/undeclared.c";
    message = "use of undeclared identifier 'missing'";
  };
  format = {
    input = "format/input.c";
    expected = "format/expected.c";
  };
  lint = {
    linter = "clangtidy";
    fixture = "check/undeclared.c";
    message = "use of undeclared identifier 'missing'";
  };
}
