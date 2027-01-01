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
  # osv debugs Lua running inside a Neovim, so a second Neovim (the
  # debuggee) starts osv's server, we attach to it, and then it runs the
  # fixture with :luafile.
  debug = {
    fixture = "debug/main.lua";
    configuration = "Attach to running Neovim";
    debuggee = {
      setup = "require('osv').launch({ port = 8086 })";
      run = "luafile";
    };
    line = 3;
    variable = "answer";
    value = "42";
  };
}
