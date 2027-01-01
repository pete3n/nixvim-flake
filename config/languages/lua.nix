# Lua (on by default: Neovim is configured in Lua)
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.lua;
  langLib = import ./lib.nix { inherit lib pkgs; };
in
{
  options.language_support.lua = langLib.mkLanguageOptions {
    inherit config;
    name = "Lua";
    defaultEnable = true;
    hasDebug = true;
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        extraPackages = [
          pkgs.lua-language-server
          pkgs.luajitPackages.luacheck
        ];

        lsp.servers.lua_ls = {
          enable = true;
          config = {
            cmd = [ "lua-language-server" ];
            filetypes = [ "lua" ];
            # lua_ls runs no diagnostics at all without a workspace root, so a
            # project's own .luarc.json should count as one.
            root_markers = [
              ".git"
              ".luarc.json"
              ".luarc.jsonc"
              "lua_ls_config.json"
              "init.lua"
            ];
            settings.Lua = {
              workspace.checkThirdParty = false;
              telemetry.enable = false;
              diagnostics.globals = [ "vim" ];
            };
          };
        };

        plugins.lazydev.enable = true;

        plugins.conform-nvim.settings = {
          formatters_by_ft.lua = [ "stylua" ];
          formatters.stylua = {
            command = lib.getExe pkgs.stylua;
            args = [
              "--search-parent-directories"
              "--stdin-filepath"
              "$FILENAME"
              "--"
              "-"
            ];
            stdin = true;
          };
        };

        plugins.lint.lintersByFt.lua = [ "luacheck" ];

        # Add vim global to suppress (W113) in every Neovim Lua file.
        extraConfigLuaPost = # lua
          ''
            local luacheck = require("lint").linters.luacheck
            if luacheck.args then
            	-- At the front, ahead of the "-" (read stdin) at the end.
            	table.insert(luacheck.args, 1, "vim")
            	table.insert(luacheck.args, 1, "--globals")
            end
          '';

        # lua and luadoc are in the Base Grammar Set already because noice and
        # Nix-embedded Lua need them.
      }

      /*
        Debug Lua running inside Neovim (a config or plugin) with osv. It
        takes two Neovims: in the one running the code, start osv's server
        (<leader>dns); from a second one, set breakpoints and attach with
        "Attach to running Neovim". Then make the first one run the code.
      */
      (lib.mkIf cfg.debug.enable {
        language_support.activeDebuggers = [ "lua" ];

        extraPlugins = [ pkgs.vimPlugins.one-small-step-for-vimkind ];

        plugins.dap = {
          # osv's server listens here; 8086 is the port its docs use.
          adapters.servers.nlua = {
            host = "127.0.0.1";
            port = 8086;
          };
          configurations.lua = [
            {
              name = "Attach to running Neovim";
              type = "nlua";
              request = "attach";
            }
          ];
        };

        keymaps = [
          {
            key = "<leader>dns";
            mode = "n";
            action.__raw = ''
              function()
              	require("osv").launch({ port = 8086 })
              end
            '';
            options = {
              silent = true;
              desc = "start debug server in this Neovim";
            };
          }
          {
            key = "<leader>dnx";
            mode = "n";
            action.__raw = ''
              function()
              	require("osv").stop()
              end
            '';
            options = {
              silent = true;
              desc = "stop debug server";
            };
          }
        ];

        extraConfigLuaPost = # lua
          ''
            if wk_available then
            	wk.add({
            		{ "<leader>dn", group = "neovim lua", icon = " " },
            	})
            end
          '';
      })
    ]
  );
}
