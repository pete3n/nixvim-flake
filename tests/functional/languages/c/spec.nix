# C/C++: clangd and clang-tidy both report the undeclared identifier
# (clangd capitalises the message; matching ignores case).
{
  filetype = "c";
  testInputs = [ "stdenv.cc" ];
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
  # The configuration ships no compiler (users bring their own), so the
  # test brings the platform's usual one: gcc on Linux, clang on macOS.
  debug = {
    fixture = "debug/main.c";
    build = [
      "cc"
      "-g"
      "-O0"
      "-o"
      "debug/main"
      "debug/main.c"
    ];
    configuration = "Launch";
    # A debugger for compiled code: skipped on macOS (see default.nix).
    native = true;
    program = "debug/main";
    line = 5;
    variable = "answer";
    value = "42";
  };
}
