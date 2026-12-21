# CMake: cmake-language-server reports no diagnostics, so the LSP test only
# checks that it attaches.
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
}
