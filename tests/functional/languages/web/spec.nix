# Web: typescript-tools reports type errors; prettier formats. ESLint needs
# a project-local eslint install, so it is not tested here.
{
  filetype = "typescript";
  grammar.fixture = "format/expected.ts";
  lsp = {
    client = "typescript-tools";
    fixture = "check/mismatch.ts";
    message = "is not assignable to type 'number'";
  };
  format = {
    input = "format/input.ts";
    expected = "format/expected.ts";
  };
}
