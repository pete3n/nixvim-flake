# Lua: lua_ls and luacheck both flag the unused local. The .luarc.json at the
# fixture root gives lua_ls a workspace root; without one it reports nothing.
{
  filetype = "lua";
  grammar.fixture = "format/expected.lua";
  lsp = {
    client = "lua_ls";
    fixture = "check/unused.lua";
    message = "Unused local";
  };
  format = {
    input = "format/input.lua";
    expected = "format/expected.lua";
  };
  lint = {
    linter = "luacheck";
    fixture = "check/unused.lua";
    message = "unused variable";
  };
}
