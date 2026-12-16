# All configuration related to linting that applies to every Language.
# Each Language's linters live in ./languages/<name>.nix.
{
  plugins = {
    lint.enable = true;
    trouble.enable = true;
  };

  extraConfigLuaPost = # lua
    ''
      local lint = require("lint")
      local lint_augroup = vim.api.nvim_create_augroup("lint", { clear = true })

      vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
      	group = lint_augroup,
      	callback = function()
      		lint.try_lint()
      	end,
      })

      local lint_progress = function()
      	local linters = require("lint").get_running()
      	if #linters == 0 then
      		return "󰦕"
      	end
      	return "󱉶 " .. table.concat(linters, ", ")
      end
    '';
}
