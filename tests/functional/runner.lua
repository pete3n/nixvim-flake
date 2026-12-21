-- Shared Functional Test runner.
--
-- Runs inside a headless Neovim built with exactly one Language enabled. It
-- reads that Language's Spec (as JSON, path in $NIXVIM_TEST_SPEC), checks each
-- Component the Spec lists, prints one line per result, and exits non-zero
-- if anything failed. The working directory holds a writable copy of the
-- Language's fixture files, so Spec paths are relative to it.

-- Look the path up on its own line: assert() hands back every argument it
-- was given, so nesting it inside io.open() would pass the error message
-- along as the file mode.
local spec_path = os.getenv("NIXVIM_TEST_SPEC")
assert(spec_path, "NIXVIM_TEST_SPEC not set")
local spec_file = assert(io.open(spec_path, "r"))
local spec = vim.json.decode(spec_file:read("*a"))
spec_file:close()

-- Seconds to wait for slow things such as a language server indexing.
local timeout_ms = (spec.timeout or 120) * 1000

local failures = 0

-- Headless print() output is easy to lose; write straight to stderr so the
-- Nix build log shows it.
local function log(message)
	io.stderr:write(message .. "\n")
end

local function read_lines(path)
	local lines = {}
	for line in io.lines(path) do
		table.insert(lines, line)
	end
	return lines
end

local function open_fixture(path)
	vim.cmd.edit(vim.fn.fnameescape(path))
	return vim.api.nvim_get_current_buf()
end

-- Spec messages can be one string or a list of alternatives. Matching ignores
-- case because tools disagree on it (clangd capitalises, clang-tidy doesn't).
local function message_matches(actual, expected)
	local alternatives = type(expected) == "table" and expected or { expected }
	for _, wanted in ipairs(alternatives) do
		if actual:lower():find(wanted:lower(), 1, true) then
			return true
		end
	end
	return false
end

local function describe_diagnostics(diagnostics)
	if #diagnostics == 0 then
		return "  (no diagnostics at all)"
	end
	local lines = {}
	for _, diagnostic in ipairs(diagnostics) do
		table.insert(lines, string.format("  [%s] %s", diagnostic.source or "?", diagnostic.message))
	end
	return table.concat(lines, "\n")
end

-- Wait until a diagnostic matching `expected` shows up. `namespace` narrows
-- the search to one source (used for nvim-lint linters).
local function wait_for_diagnostic(bufnr, expected, namespace)
	local found = vim.wait(timeout_ms, function()
		for _, diagnostic in ipairs(vim.diagnostic.get(bufnr, { namespace = namespace })) do
			if message_matches(diagnostic.message, expected) then
				return true
			end
		end
		return false
	end, 200)
	if not found then
		error(string.format(
			"no diagnostic matching %s within %ds. Diagnostics seen:\n%s",
			vim.inspect(expected),
			timeout_ms / 1000,
			describe_diagnostics(vim.diagnostic.get(bufnr))
		))
	end
end

local function wait_for_client(bufnr, client_name)
	local attached = vim.wait(timeout_ms, function()
		return #vim.lsp.get_clients({ bufnr = bufnr, name = client_name }) > 0
	end, 200)
	if not attached then
		local names = {}
		for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
			table.insert(names, client.name)
		end
		error(string.format(
			"LSP client %q did not attach within %ds. Attached: %s",
			client_name,
			timeout_ms / 1000,
			#names > 0 and table.concat(names, ", ") or "(none)"
		))
	end
end

-- The last lines of Neovim's LSP log. A server that crashes or refuses a
-- workspace writes the reason there, not into a diagnostic.
local function lsp_log_tail(line_count)
	local log_path = vim.lsp.log.get_filename()
	local log_file = io.open(log_path, "r")
	if not log_file then
		return "  (no LSP log at " .. log_path .. ")"
	end
	local lines = {}
	for line in log_file:lines() do
		table.insert(lines, line)
	end
	log_file:close()
	local first = math.max(1, #lines - line_count + 1)
	local tail = {}
	for index = first, #lines do
		table.insert(tail, "  " .. lines[index])
	end
	return #tail > 0 and table.concat(tail, "\n") or "  (LSP log is empty)"
end

-- nvim-lint hides a linter's own output when it fails to parse it, so a
-- broken linter just looks like a clean file. Run the same command again
-- by hand and show what it printed.
local function run_linter_by_hand(linter_name, bufnr)
	local linter = require("lint").linters[linter_name]
	if type(linter) == "function" then
		linter = linter()
	end
	if not linter then
		return "  (nvim-lint has no linter named " .. linter_name .. ")"
	end
	if linter.unwrapped then
		linter = vim.tbl_extend("force", linter, linter.unwrapped)
	end
	local command = linter.cmd
	if type(command) == "function" then
		command = command()
	end
	local argv = { command }
	for _, argument in ipairs(linter.args or {}) do
		if type(argument) == "function" then
			argument = argument()
		end
		table.insert(argv, argument)
	end
	local filename = vim.api.nvim_buf_get_name(bufnr)
	local stdin_text = nil
	if linter.stdin then
		stdin_text = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), "\n") .. "\n"
	elseif linter.append_fname ~= false then
		table.insert(argv, filename)
	end
	local ran, result = pcall(function()
		return vim.system(argv, { stdin = stdin_text, cwd = vim.fn.fnamemodify(filename, ":h"), text = true }):wait()
	end)
	if not ran then
		return "  could not run " .. vim.inspect(argv) .. ": " .. tostring(result)
	end
	return string.format(
		"  command: %s\n  exit code: %d\n  stdout:\n%s\n  stderr:\n%s",
		table.concat(argv, " "),
		result.code,
		result.stdout or "",
		result.stderr or ""
	)
end

-- Start a Component with no language servers running and no files open, so
-- one Component cannot change what the next one sees. Without this, a
-- server started for an earlier fixture gets reused: rust-analyzer started
-- for the loose grammar fixture was handed the Cargo fixture too, it never
-- loaded the Cargo project, and clippy never reported the error.
--
-- Some plugins start their server a moment after a file opens (rustaceanvim
-- first looks for the project in the background), so a server can appear
-- after the others were stopped. Wait for things to go quiet, stop every
-- server, and repeat until a quiet spell ends with none running.
local settle_ms = 2000
local function reset_editor()
	vim.cmd("silent! %bwipeout!")
	for _ = 1, 5 do
		vim.wait(settle_ms, function()
			return false
		end, 100)
		local clients = vim.lsp.get_clients()
		if #clients == 0 then
			return
		end
		for _, client in ipairs(clients) do
			client:stop(true)
		end
		vim.wait(10000, function()
			return #vim.lsp.get_clients() == 0
		end, 100)
	end
end

local function run(component, test)
	reset_editor()
	local ok, err = pcall(test)
	if ok then
		log(string.format("PASS %s", component))
	else
		failures = failures + 1
		log(string.format("FAIL %s: %s", component, err))
	end
end

-- Grammar: the fixture gets the expected filetype and its Treesitter parser
-- loads and parses it.
if spec.grammar then
	run("grammar", function()
		local bufnr = open_fixture(spec.grammar.fixture)
		local filetype = vim.bo[bufnr].filetype
		if filetype ~= spec.filetype then
			error(string.format("expected filetype %q, got %q", spec.filetype, filetype))
		end
		local language = spec.grammar.parser or vim.treesitter.language.get_lang(filetype) or filetype
		local parser = vim.treesitter.get_parser(bufnr, language, { error = false })
		if not parser then
			error(string.format("no Treesitter parser for %q", language))
		end
		parser:parse()
	end)
end

-- LSP: the expected server attaches, and (when a message is given) reports a
-- matching diagnostic. `save` writes the file first, for servers that only
-- check on save.
if spec.lsp then
	run("lsp", function()
		local bufnr = open_fixture(spec.lsp.fixture)
		local passed, problem = pcall(function()
			wait_for_client(bufnr, spec.lsp.client)
			if spec.lsp.save then
				vim.cmd("silent write")
			end
			if spec.lsp.message then
				wait_for_diagnostic(bufnr, spec.lsp.message)
			end
		end)
		if not passed then
			error(tostring(problem) .. "\nLSP log (last 40 lines):\n" .. lsp_log_tail(40), 0)
		end
	end)
end

-- Formatter: conform turns the input into exactly the expected file.
-- `waitForLsp` is for Languages that format through their language server.
if spec.format then
	run("format", function()
		local bufnr = open_fixture(spec.format.input)
		if spec.format.waitForLsp then
			wait_for_client(bufnr, spec.format.waitForLsp)
		end
		-- The callback still runs for a synchronous format; it is the only
		-- place conform reports why a formatter failed.
		local format_error = nil
		require("conform").format({
			bufnr = bufnr,
			async = false,
			timeout_ms = timeout_ms,
			lsp_format = "fallback",
		}, function(problem)
			format_error = problem
		end)
		if format_error then
			error("conform reported: " .. tostring(format_error))
		end
		local actual = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
		local expected = read_lines(spec.format.expected)
		if not vim.deep_equal(actual, expected) then
			error(string.format(
				"formatted output differs from %s.\n--- expected\n%s\n--- actual\n%s\n---",
				spec.format.expected,
				table.concat(expected, "\n"),
				table.concat(actual, "\n")
			))
		end
	end)
end

-- Linter: the named nvim-lint linter reports a matching diagnostic.
if spec.lint then
	run("lint", function()
		local lint = require("lint")

		-- Record every time nvim-lint hands output to the parser, and what
		-- the parser made of it. A linter that runs fine by hand can still
		-- come back empty here, and this shows which side lost it.
		local parser_calls = {}
		-- nvim-lint discards a linter's stderr unless it parses it, so a failed
		-- run only says "exited with code N". Run the linter through a shell
		-- that appends each run's stderr and exit code to a log instead.
		local stderr_log = vim.fn.getcwd() .. "/linter-stderr.log"
		local function record_stderr(linter)
			-- A linter that reports on stderr already hands it to the parser,
			-- which is recorded below; wrapping it would hide its output.
			if linter.stream == "stderr" or linter.stream == "both" then
				return linter
			end
			local original_command = linter.cmd
			local original_args = linter.args or {}
			-- Kept so the run by hand below uses the real command, not the wrapper.
			linter.unwrapped = { cmd = original_command, args = original_args }
			linter.cmd = os.getenv("SHELL") or "sh"
			linter.args = {
				"-c",
				[["$0" "$@" 2>>"$LINTER_STDERR_LOG"; code=$?; echo "== process $$ exited with code $code" >>"$LINTER_STDERR_LOG"; exit $code]],
				function()
					return type(original_command) == "function" and original_command() or original_command
				end,
			}
			vim.list_extend(linter.args, original_args)
			return linter
		end
		vim.env.LINTER_STDERR_LOG = stderr_log

		local function record_parser(linter)
			record_stderr(linter)
			local original_parser = linter.parser
			linter.parser = function(output, ...)
				local parsed, result = pcall(original_parser, output, ...)
				table.insert(parser_calls, {
					output = output,
					result = parsed and string.format("%d diagnostic(s)", #result) or ("parser error: " .. tostring(result)),
				})
				if not parsed then
					error(result, 0)
				end
				return result
			end
			return linter
		end
		local registered = lint.linters[spec.lint.linter]
		if type(registered) == "function" then
			lint.linters[spec.lint.linter] = function()
				return record_parser(registered())
			end
		elseif registered then
			record_parser(registered)
		end

		-- nvim-lint reports a failed run through vim.notify, which headless
		-- Neovim drops. Keep those messages for the failure report.
		local notifications = {}
		local original_notify = vim.notify
		vim.notify = function(message, ...)
			table.insert(notifications, tostring(message))
			return original_notify(message, ...)
		end

		local bufnr = open_fixture(spec.lint.fixture)
		lint.try_lint(spec.lint.linter)
		local passed, problem = pcall(wait_for_diagnostic, bufnr, spec.lint.message, lint.get_namespace(spec.lint.linter))
		vim.notify = original_notify
		if not passed then
			local calls = {}
			for index, call in ipairs(parser_calls) do
				table.insert(calls, string.format("  run %d: %s; output was:\n%s", index, call.result, call.output:sub(1, 2000)))
			end
			-- A linter still running here was too slow, not broken; say so
			-- before the hand run below, which may succeed on a warm cache.
			local still_running = lint.get_running(bufnr)
			error(
				tostring(problem)
					.. "\nLinters still running at the timeout: "
					.. (#still_running > 0 and table.concat(still_running, ", ") or "(none)")
					.. "\nWhat nvim-lint's own runs gave the parser:\n"
					.. (#calls > 0 and table.concat(calls, "\n") or "  (the parser was never called)")
					.. "\nNotifications:\n"
					.. (#notifications > 0 and ("  " .. table.concat(notifications, "\n  ")) or "  (none)")
					.. "\nStderr of nvim-lint's own runs:\n"
					.. (vim.uv.fs_stat(stderr_log) and table.concat(read_lines(stderr_log), "\n") or "  (no log written)")
					.. "\nRunning the linter by hand:\n"
					.. run_linter_by_hand(spec.lint.linter, bufnr),
				0
			)
		end
	end)
end

if failures > 0 then
	log(string.format("%d component(s) failed", failures))
	vim.cmd("cquit 1")
else
	vim.cmd("quitall!")
end
