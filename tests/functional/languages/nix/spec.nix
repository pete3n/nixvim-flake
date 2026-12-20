# Nix: the nix linter runs `nix-instantiate --parse`, which the
# configuration expects the user's system to provide, so the test adds nix.
{
  filetype = "nix";
  grammar.fixture = "format/expected.nix";
  testInputs = [ "nix" ];
  lsp = {
    client = "nixd";
    fixture = "check/duplicate.nix";
    message = "duplicated attrname";
  };
  format = {
    input = "format/input.nix";
    expected = "format/expected.nix";
  };
  lint = {
    linter = "nix";
    fixture = "check/syntax.nix";
    message = "syntax error";
  };
}
