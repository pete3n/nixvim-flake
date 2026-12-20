# Go: each check lives in its own module so the packages don't collide.
{
  filetype = "go";
  grammar.fixture = "format/expected.go";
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
}
