-- Starts the runner and makes sure Neovim exits if the runner crashes.
--
-- A Lua error in a -c command does not stop headless Neovim: it just sits
-- there until the outer `timeout` kills it, which hides the real error behind
-- a 15 minute wait. Catching the error here prints it and exits at once.
local runner_ok, runner_error = pcall(dofile, os.getenv("NIXVIM_TEST_RUNNER"))
if not runner_ok then
	io.stderr:write("FAIL runner crashed: " .. tostring(runner_error) .. "\n")
	vim.cmd("cquit 2")
end
