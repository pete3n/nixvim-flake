# Go: each check lives in its own module so the packages don't collide.
{
  filetype = "go";
  grammar.fixture = "format/expected.go";
  # golangci-lint's first run type-checks the standard library with a cold
  # cache. On a busy builder that took over two minutes, so allow five.
  timeout = 300;
  lsp = {
    client = "gopls";
    fixture = "check/main.go";
    message = "undefined: missingThing";
  };
  format = {
    input = "format/input.go";
    expected = "format/expected.go";
  };
  lint = {
    linter = "golangcilint";
    fixture = "lint/main.go";
    message = "declared and not used";
  };
  # dap-go's "Debug" runs the current file's package through delve.
  debug = {
    fixture = "debug/main.go";
    configuration = "Debug";
    # A debugger for compiled code: skipped on macOS (see default.nix).
    native = true;
    line = 7;
    variable = "answer";
    value = "42";
  };
}
