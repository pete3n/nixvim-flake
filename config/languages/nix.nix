# Nix (on by default: this configuration is written in Nix)
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.nix;
  langLib = import ./lib.nix { inherit lib pkgs; };
  inherit (lib) mkOption types;

  # nixd reads option definitions from a flake in the working directory.
  flakeAttr = attrPath: ''(builtins.getFlake ("git+file://" + toString ./.)).${attrPath}.options'';
in
{
  options.language_support.nix =
    langLib.mkLanguageOptions {
      inherit config;
      name = "Nix";
      defaultEnable = true;
    }
    // {
      nixd = {
        nixosConfiguration = mkOption {
          type = types.nullOr types.str;
          default = null;
          example = "my-laptop";
          description = ''
            Name of a nixosConfigurations entry in the flake you open Neovim
            in. When set, nixd completes NixOS options from it.
          '';
        };
        homeConfiguration = mkOption {
          type = types.nullOr types.str;
          default = null;
          example = "me@my-laptop";
          description = ''
            Name of a homeConfigurations entry in the flake you open Neovim
            in. When set, nixd completes home-manager options from it.
          '';
        };
        darwinConfiguration = mkOption {
          type = types.nullOr types.str;
          default = null;
          example = "my-mac";
          description = ''
            Name of a darwinConfigurations entry in the flake you open Neovim
            in. When set, nixd completes nix-darwin options from it.
          '';
        };
      };
    };

  config = lib.mkIf cfg.enable {
    extraPackages = with pkgs; [
      nixd
      nixfmt # also used by nixd's own formatting
      nixpkgs-fmt
      jq # nix-prefetch.nvim
      nix-prefetch-git # nix-prefetch.nvim
    ];

    extraPlugins = [
      (pkgs.vimUtils.buildVimPlugin {
        name = "nix-prefetch.nvim";
        src = pkgs.fetchFromGitHub {
          owner = "pete3n";
          repo = "nix-prefetch.nvim";
          rev = "da3ac5dee22738335473721cca201b10d97f852a";
          hash = "sha256-qSUJLFVAUyuvqMx4FqUfLjjcpfGpSRaPh923uLvWEzs=";
        };
      })
    ];

    lsp.servers.nixd = {
      enable = true;
      config = {
        cmd = [ "nixd" ];
        filetypes = [ "nix" ];
        root_markers = [
          "flake.nix"
          "default.nix"
          ".git"
        ];
        settings.nixd = {
          nixpkgs.expr = "import <nixpkgs> { }";
          formatting.command = [ "nixfmt" ];
          options =
            lib.optionalAttrs (cfg.nixd.nixosConfiguration != null) {
              nixos.expr = flakeAttr ''nixosConfigurations."${cfg.nixd.nixosConfiguration}"'';
            }
            // lib.optionalAttrs (cfg.nixd.homeConfiguration != null) {
              home_manager.expr = flakeAttr ''homeConfigurations."${cfg.nixd.homeConfiguration}"'';
            }
            // lib.optionalAttrs (cfg.nixd.darwinConfiguration != null) {
              nix_darwin.expr = flakeAttr ''darwinConfigurations."${cfg.nixd.darwinConfiguration}"'';
            };
        };
      };
    };

    plugins.conform-nvim.settings = {
      formatters_by_ft.nix = [ "nixfmt" ];
      formatters.nixfmt.command = lib.getExe pkgs.nixfmt;
    };

    plugins.lint.lintersByFt.nix = [ "nix" ];

    # Auto-terminate Nix assignments with ;
    plugins.nvim-autopairs.luaConfig.post = # lua
      ''
        local npairs = require("nvim-autopairs")
        local Rule = require("nvim-autopairs.rule")
        npairs.add_rules({
        	Rule("= {", " };", "nix"):use_key("{"),
        	Rule("={", "};", "nix"):use_key("{"),
        	Rule("= [", " ];", "nix"):use_key("["),
        	Rule("=[", "];", "nix"):use_key("["),
        })
      '';

    extraConfigLuaPost = # lua
      ''
        -- nvim-lint's nix linter expects `error: <message> at <file>:<line>:<col>`
        -- on one line. Newer Nix puts the position on the next line instead, so
        -- the stock parser finds nothing and a broken file looks clean. This
        -- parser reads both layouts.
        require("lint").linters.nix.parser = function(output, bufnr)
        	local layouts = {
        		"error: ([^\n]+)\n%s*at [^\n]-:(%d+):(%d+):", -- newer Nix: position on its own line
        		"error: ([^\n]-) at [^\n]-:(%d+):(%d+)", -- older Nix: all on one line
        	}
        	local diagnostics = {}
        	for _, layout in ipairs(layouts) do
        		for message, line, column in output:gmatch(layout) do
        			table.insert(diagnostics, {
        				bufnr = bufnr,
        				lnum = tonumber(line) - 1,
        				col = tonumber(column) - 1,
        				severity = vim.diagnostic.severity.ERROR,
        				source = "nix",
        				message = message,
        			})
        		end
        		-- Stop at the first layout that matched so one error isn't reported twice.
        		if #diagnostics > 0 then
        			break
        		end
        	end
        	return diagnostics
        end

        if wk_available then
        	wk.add({
        		{ "<leader>puu", "<Plug>(NixPrefetchUpdate)", desc = "nix-prefetch update" },
        		{ "<leader>pub", "<Plug>(NixPrefetchUpdateBranch)", desc = "nix-prefetch update branch" },
        		{ "<leader>pur", "<Plug>(NixPrefetchUpdateRev)", desc = "nix-prefetch update rev" },
        		{ "<leader>un", "<cmd>NPUpdateRepo<CR>", desc = "update github repo info", mode = "n", icon = "󰚰 " },
        	})
        end
      '';

    language_support.grammars = [ langLib.grammars.nix ];
  };
}
