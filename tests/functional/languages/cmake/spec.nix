# CMake: cmake-language-server reports no diagnostics, so the LSP test only
# checks that it attaches. cmake-lint does the linting.
{
  filetype = "cmake";
  grammar.fixture = "format/expected/CMakeLists.txt";
  lsp = {
    client = "cmake";
    fixture = "format/expected/CMakeLists.txt";
  };
  format = {
    input = "format/input/CMakeLists.txt";
    expected = "format/expected/CMakeLists.txt";
  };
  lint = {
    linter = "cmake_lint";
    fixture = "check/CMakeLists.txt";
    message = "Invalid function name \"BadName\"";
  };
}
