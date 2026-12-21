# Rust: rustaceanvim's rust-analyzer reports the type mismatch natively, or
# through clippy once the file is saved; either wording is accepted.
{
  filetype = "rust";
  grammar.fixture = "format/expected.rs";
  timeout = 300;
  lsp = {
    client = "rust-analyzer";
    fixture = "check/src/main.rs";
    save = true;
    message = [
      "expected i32"
      "mismatched types"
    ];
  };
  format = {
    input = "format/input.rs";
    expected = "format/expected.rs";
  };
}
