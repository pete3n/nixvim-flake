# Go
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.go;
  langLib = import ./lib.nix { inherit lib pkgs; };
in
{
  options.language_support.go = langLib.mkLanguageOptions {
    inherit config;
    name = "Go";
    hasDebug = true;
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        extraPackages = with pkgs; [
          go
          gopls
          golangci-lint
        ];

        lsp.servers.gopls.enable = true;

        plugins.conform-nvim.settings = {
          formatters_by_ft.go = [
            "goimports"
            "gofumpt"
            "golines"
          ];
          formatters = {
            gofumpt.command = lib.getExe pkgs.gofumpt;
            golines.command = lib.getExe' pkgs.golines "golines";
            goimports.command = lib.getExe' pkgs.gotools "goimports";
          };
        };

        plugins.lint.lintersByFt.go = [ "golangcilint" ];

        # golangci-lint takes a lock while it runs, and by default a second
        # copy started meanwhile quits with "parallel golangci-lint is
        # running". The editor often starts one per open or saved file, so
        # every run but the first came back empty and the file looked clean.
        # --allow-serial-runners makes it wait for the lock instead.
        extraConfigLuaPost = # lua
          ''
            local golangcilint = require("lint").linters.golangcilint
            if golangcilint.args then
            	-- Right after "run", ahead of the file path argument at the end.
            	table.insert(golangcilint.args, 2, "--allow-serial-runners")
            end
          '';

        language_support.grammars = with langLib.grammars; [
          go
          gomod
          gosum
          gowork
        ];
      }

      (lib.mkIf cfg.debug.enable {
        language_support.activeDebuggers = [ "go" ];

        extraPackages = [ pkgs.delve ];

        plugins.dap-go.enable = true;

        keymaps = [
          {
            key = "<leader>dgt";
            mode = "n";
            action = "<cmd>lua require'dap-go'.debug_test()<CR>";
            options = {
              silent = true;
              desc = "go debug test";
            };
          }
          {
            key = "<leader>dgl";
            mode = "n";
            action = "<cmd>lua require'dap-go'.debug_last()<CR>";
            options = {
              silent = true;
              desc = "go debug last";
            };
          }
        ];

        extraConfigLuaPost = # lua
          ''
            if wk_available then
            	wk.add({
            		{ "<leader>dg", group = "go", icon = " " },
            	})
            end
          '';
      })
    ]
  );
}
