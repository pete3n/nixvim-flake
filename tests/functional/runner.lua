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
	-- Editing a missing file just gives an empty buffer, and the test then
	-- fails somewhere confusing. A flake build only sees files git tracks,
	-- so a new fixture that was never added is the usual cause.
	if vim.fn.filereadable(path) == 0 then
		error(string.format("fixture %s does not exist (is it tracked by git?)", path))
	end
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

-- The last lines of a log file, each cut to a readable length (a log line
-- can hold a whole protocol message).
local function log_tail(log_path, line_count)
	local log_file = io.open(log_path, "r")
	if not log_file then
		return "  (no log at " .. log_path .. ")"
	end
	local lines = {}
	for line in log_file:lines() do
		table.insert(lines, line)
	end
	log_file:close()
	local first = math.max(1, #lines - line_count + 1)
	local tail = {}
	for index = first, #lines do
		table.insert(tail, "  " .. lines[index]:sub(1, 800))
	end
	return #tail > 0 and table.concat(tail, "\n") or "  (the log is empty)"
end

-- What a debug adapter wrote to stderr. nvim-dap keeps it in its own file
-- next to dap.log (dap-<adapter>-stderr.log), and only when the adapter
-- exited with an error; a crash's stack trace is only found there.
local function adapter_stderr(dap_log)
	local log_dir = vim.fs.dirname(dap_log)
	local sections = {}
	for _, stderr_log in ipairs(vim.fn.glob(log_dir .. "/dap-*-stderr.log", false, true)) do
		table.insert(
			sections,
			"\n" .. vim.fs.basename(stderr_log) .. " (last 50 lines):\n" .. log_tail(stderr_log, 50)
		)
	end
	return table.concat(sections)
end

-- Neovim's LSP log. A server that crashes or refuses a workspace writes the
-- reason there, not into a diagnostic.
local function lsp_log_tail(line_count)
	return log_tail(vim.lsp.log.get_filename(), line_count)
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

-- Grammar and format checks take one case, or a list of cases for Languages
-- that cover several file types or styles (Assembly: Go, GAS and NASM). A
-- list labels each result with its fixture so a failure says which one.
local function each_case(cases, component, fixture_field, test)
	if not vim.islist(cases) then
		run(component, function()
			test(cases)
		end)
		return
	end
	for _, case in ipairs(cases) do
		run(component .. " " .. case[fixture_field], function()
			test(case)
		end)
	end
end

-- Grammar: the fixture gets the expected filetype and its Treesitter parser
-- loads and parses it.
if spec.grammar then
	each_case(spec.grammar, "grammar", "fixture", function(grammar)
		local bufnr = open_fixture(grammar.fixture)
		local filetype = vim.bo[bufnr].filetype
		local expected_filetype = grammar.filetype or spec.filetype
		if filetype ~= expected_filetype then
			error(string.format("expected filetype %q, got %q", expected_filetype, filetype))
		end
		local language = grammar.parser or vim.treesitter.language.get_lang(filetype) or filetype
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
	each_case(spec.format, "format", "input", function(format)
		local bufnr = open_fixture(format.input)
		if format.waitForLsp then
			wait_for_client(bufnr, format.waitForLsp)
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
		-- `noFormatter` cases check that a file is left alone because no
		-- formatter applies to it, which conform reports as an error.
		local no_formatter = format_error and tostring(format_error):find("No formatters available", 1, true)
		if format.noFormatter and not no_formatter then
			error("expected no formatter to apply, but conform reported: " .. tostring(format_error))
		end
		if format_error and not format.noFormatter then
			error("conform reported: " .. tostring(format_error))
		end
		local actual = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
		local expected = read_lines(format.expected)
		if not vim.deep_equal(actual, expected) then
			error(string.format(
				"formatted output differs from %s.\n--- expected\n%s\n--- actual\n%s\n---",
				format.expected,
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

		-- `absentMessage` is a diagnostic the linter must not report, such
		-- as a rule the configuration turns off. One linter run reports
		-- everything at once, so once the expected message is there, the
		-- rest of that run's diagnostics are too.
		if spec.lint.absentMessage then
			for _, diagnostic in ipairs(vim.diagnostic.get(bufnr, { namespace = lint.get_namespace(spec.lint.linter) })) do
				if message_matches(diagnostic.message, spec.lint.absentMessage) then
					error(string.format(
						"the linter reported %s, which should be off. Diagnostics seen:\n%s",
						vim.inspect(diagnostic.message),
						describe_diagnostics(vim.diagnostic.get(bufnr))
					))
				end
			end
		end
	end)
end

-- Ask the debug adapter for something and wait for the answer. nvim-dap's
-- requests take a callback; the test needs the answer before going on.
local function dap_request(session, command, arguments)
	local answered, failure, response = false, nil, nil
	session:request(command, arguments, function(request_error, result)
		answered, failure, response = true, request_error, result
	end)
	if not vim.wait(10000, function()
		return answered
	end, 50) then
		error(string.format("the debug adapter never answered a %q request", command))
	end
	if failure then
		error(string.format("the debug adapter refused a %q request: %s", command, vim.inspect(failure)))
	end
	return response
end

-- The value of the variable called `name` in the stopped frame, looking
-- through every scope the adapter offers (Locals, Globals, Registers, ...).
local function read_variable(session, frame, name)
	local seen = {}
	local scopes = dap_request(session, "scopes", { frameId = frame.id }).scopes
	-- Adapters mark some scopes, often CPU registers, as expensive to fetch.
	-- Look in those last: assembly has no variables, so its test reads one.
	for _, want_expensive in ipairs({ false, true }) do
		for _, scope in ipairs(scopes) do
			if (scope.expensive == true) == want_expensive then
				local variables = dap_request(session, "variables", { variablesReference = scope.variablesReference })
				for _, variable in ipairs(variables.variables) do
					if variable.name == name then
						return variable.value
					end
					table.insert(seen, string.format("  %s: %s = %s", scope.name, variable.name, variable.value))
				end
			end
		end
	end
	error(string.format(
		"no variable named %q in the stopped frame. Variables seen:\n%s",
		name,
		#seen > 0 and table.concat(vim.list_slice(seen, 1, 40), "\n") or "  (none)"
	))
end

-- Whether this machine can give a program a terminal. Debug adapters often
-- start the program in one (lldb, and debugpy's "integratedTerminal"), and
-- when the build sandbox has no working /dev/pts that fails with "No such
-- file or directory", which looks just like a missing program.
local function terminal_check()
	local devices = {}
	for _, device in ipairs({ "/dev/ptmx", "/dev/pts", "/dev/pts/ptmx" }) do
		table.insert(devices, device .. (vim.uv.fs_stat(device) and " exists" or " is missing"))
	end
	local buffer = vim.api.nvim_create_buf(false, true)
	local started, result = pcall(vim.api.nvim_buf_call, buffer, function()
		return vim.fn.jobstart({ "true" }, { term = true })
	end)
	pcall(vim.api.nvim_buf_delete, buffer, { force = true })
	local outcome
	if not started then
		outcome = "failed: " .. tostring(result)
	elseif result <= 0 then
		outcome = "failed: jobstart returned " .. tostring(result)
	else
		outcome = "works"
	end
	return "  starting a program in a terminal " .. outcome .. "\n  " .. table.concat(devices, ", ")
end

-- Debugger: the Language's own DAP configuration, picked by name, runs the
-- fixture program. It must stop at the breakpoint and show the variable.
if spec.debug and spec.debug.skipped then
	log("SKIP debug: " .. spec.debug.skipped)
elseif spec.debug then
	run("debug", function()
		local dap = require("dap")
		local debug_spec = spec.debug

		-- Compiled Languages build the fixture first. The build runs with
		-- Neovim's PATH, so it uses the toolchain the configuration ships.
		if debug_spec.build then
			local build = vim.system(debug_spec.build, { text = true }):wait()
			if build.code ~= 0 then
				error(string.format(
					"building the fixture failed (exit code %d):\n%s%s",
					build.code,
					build.stdout or "",
					build.stderr or ""
				))
			end
		end

		-- What the debug adapter printed and the events it sent, kept for
		-- the failure report: a failed launch only shows up there.
		local adapter_output = {}
		local stopped = nil
		local ended = false
		dap.listeners.after.event_output.functional_test = function(_, body)
			table.insert(adapter_output, body.output)
		end
		dap.listeners.after.event_stopped.functional_test = function(_, body)
			stopped = body
		end
		dap.listeners.after.event_terminated.functional_test = function()
			ended = true
		end
		dap.listeners.after.event_exited.functional_test = function()
			ended = true
		end
		-- An adapter that refuses to start the program answers the launch
		-- request with an error. Stop waiting then, rather than at the timeout.
		local launch_error = nil
		dap.listeners.after.launch.functional_test = function(_, request_error)
			if request_error then
				launch_error = request_error
			end
		end

		-- Plugins report a failed start (such as a build error) through
		-- vim.notify, which headless Neovim drops. Keep them for the report.
		local notifications = {}
		local original_notify = vim.notify
		vim.notify = function(message, ...)
			table.insert(notifications, tostring(message))
			return original_notify(message, ...)
		end

		-- A language server answers requests before it has loaded the
		-- project, and a request that early finds nothing to debug. Note
		-- when it last reported progress, from before the file opens.
		local last_progress_ms = nil
		local progress_autocmd = vim.api.nvim_create_autocmd("LspProgress", {
			callback = function()
				last_progress_ms = vim.uv.now()
			end,
		})

		local bufnr = open_fixture(debug_spec.fixture)

		-- Most Languages start from a configuration in dap.configurations,
		-- picked by name. Some plugins build the configuration themselves
		-- when asked (rustaceanvim's ":RustLsp debug"); their spec names that
		-- command and the line to put the cursor on before running it.
		local start_session
		if debug_spec.command then
			if debug_spec.waitForLsp then
				wait_for_client(bufnr, debug_spec.waitForLsp)
				-- Loaded means it reported progress and then went quiet.
				vim.wait(timeout_ms, function()
					return last_progress_ms ~= nil and vim.uv.now() - last_progress_ms > 5000
				end, 200)
			end
			start_session = function()
				vim.api.nvim_win_set_cursor(0, { debug_spec.commandLine, 0 })
				vim.cmd(debug_spec.command)
			end
		else
			local filetype = vim.bo[bufnr].filetype
			local configuration = nil
			local names = {}
			for _, candidate in ipairs(dap.configurations[filetype] or {}) do
				table.insert(names, candidate.name)
				if candidate.name == debug_spec.configuration then
					configuration = candidate
				end
			end
			start_session = function()
				-- Raised here, inside the protected call below, so the cleanup
				-- after it still runs.
				if not configuration then
					error(string.format(
						"no DAP configuration named %q for filetype %q. Configurations: %s",
						debug_spec.configuration,
						filetype,
						#names > 0 and table.concat(names, ", ") or "(none)"
					))
				end
				dap.run(configuration)
			end
		end

		vim.api.nvim_win_set_cursor(0, { debug_spec.line, 0 })
		dap.set_breakpoint()

		-- Launch configurations ask for the program's path; answer with the
		-- built fixture, as a user would type it at the prompt.
		local original_input = vim.fn.input
		if debug_spec.program then
			vim.fn.input = function()
				return vim.fn.getcwd() .. "/" .. debug_spec.program
			end
		end

		-- Wait for the next stop. An adapter that crashes sends no event at
		-- all; nvim-dap just closes the session. Notice that rather than wait
		-- the full timeout: once a session has been seen, its disappearing
		-- means the adapter is gone.
		local function wait_for_stop()
			local saw_session = false
			local session_closed = false
			if not vim.wait(timeout_ms, function()
				if dap.session() then
					saw_session = true
				elseif saw_session then
					session_closed = true
				end
				return stopped ~= nil or ended or launch_error ~= nil or session_closed
			end, 200) then
				error(string.format("the program did not stop within %ds", timeout_ms / 1000))
			end
			if session_closed and not (stopped or ended or launch_error) then
				error("the debug session closed before the program stopped (did the adapter crash?)")
			end
			if launch_error then
				-- nvim-dap gives its errors a readable tostring().
				error("the debug adapter could not start the program: " .. tostring(launch_error))
			end
			if not stopped then
				error(string.format("the program ran to the end without stopping at line %d", debug_spec.line))
			end
		end

		-- nvim-dap fetches the stack just after a stop, and keeps the last
		-- frame while the program runs again. So wait for a frame that is
		-- not the one from an earlier stop.
		local function wait_for_frame(session, old_frame)
			vim.wait(10000, function()
				return session and session.current_frame ~= nil and session.current_frame ~= old_frame
			end, 100)
			local frame = session and session.current_frame
			if not frame or frame == old_frame then
				error("the program stopped, but nvim-dap got no stack frame: " .. vim.inspect(stopped))
			end
			return frame
		end

		-- Some debuggers attach to a program that is already running instead
		-- of starting it: osv debugs Lua inside another Neovim. For those the
		-- spec has a debuggee: a second headless Neovim, sharing this one's
		-- plugins, runs debuggee.setup (Lua that starts the debug server)
		-- before we attach, and runs the Ex command debuggee.run on the
		-- fixture after we attach.
		local debuggee = nil
		local function start_debuggee()
			debuggee = vim.fn.jobstart({ vim.v.progpath, "-u", "NONE", "-i", "NONE", "-n", "--embed", "--headless" }, {
				rpc = true,
			})
			if debuggee <= 0 then
				error("could not start the Neovim to debug")
			end
			vim.fn.rpcrequest(debuggee, "nvim_exec_lua", "vim.o.runtimepath = ...", { vim.o.runtimepath })
			vim.fn.rpcrequest(debuggee, "nvim_exec_lua", "vim.o.packpath = ...", { vim.o.packpath })
			vim.fn.rpcrequest(debuggee, "nvim_exec_lua", debug_spec.debuggee.setup, {})
		end
		local function run_in_debuggee(session)
			-- Run the code only once nvim-dap has sent the breakpoints, or it
			-- would run past them.
			if not vim.wait(10000, function()
				return session and session.initialized
			end, 100) then
				error("attached, but nvim-dap never finished setting the breakpoints")
			end
			-- A notification, not a request: the debuggee stops at the
			-- breakpoint and won't answer until it continues.
			local fixture_path = vim.fn.getcwd() .. "/" .. debug_spec.fixture
			vim.fn.rpcnotify(debuggee, "nvim_command", debug_spec.debuggee.run .. " " .. vim.fn.fnameescape(fixture_path))
		end

		local passed, problem = pcall(function()
			if debug_spec.debuggee then
				start_debuggee()
			end
			start_session()
			if debug_spec.debuggee then
				-- Wait for the session to appear before asking it anything.
				vim.wait(10000, function()
					return dap.session() ~= nil
				end, 100)
				run_in_debuggee(dap.session())
			end
			wait_for_stop()
			local session = dap.session()
			local frame = wait_for_frame(session, nil)

			-- Some debuggers always pause on the program's first line (bashdb
			-- does, and its adapter has no setting to skip that). The spec
			-- says so with stopsOnEntry; carry on to the breakpoint, as a
			-- user would. Continue only once nvim-dap has sent the
			-- breakpoints, or the program would run past them.
			if debug_spec.stopsOnEntry then
				if not vim.wait(10000, function()
					return session.initialized
				end, 100) then
					error("the program paused on entry, but nvim-dap never finished setting the breakpoints")
				end
				stopped = nil
				dap.continue()
				wait_for_stop()
				frame = wait_for_frame(session, frame)
			end
			if frame.line ~= debug_spec.line then
				error(string.format(
					"stopped at line %d of %s, expected line %d (reason: %s)",
					frame.line,
					frame.source and frame.source.path or "?",
					debug_spec.line,
					stopped.reason or "?"
				))
			end
			-- Most adapters list the frame's variables. Some only answer
			-- expressions (the Bash adapter lists just $PWD and $?), so a spec
			-- can name an expression to evaluate instead, as a hover or watch
			-- would.
			local value, what
			if debug_spec.expression then
				what = debug_spec.expression
				value = dap_request(session, "evaluate", {
					expression = debug_spec.expression,
					frameId = frame.id,
					context = "watch",
				}).result
			else
				what = debug_spec.variable
				value = read_variable(session, frame, debug_spec.variable)
			end
			if value ~= debug_spec.value then
				error(string.format("%s is %s, expected %s", what, value, debug_spec.value))
			end
		end)

		vim.fn.input = original_input
		vim.notify = original_notify
		vim.api.nvim_del_autocmd(progress_autocmd)
		if dap.session() then
			dap.terminate()
			vim.wait(5000, function()
				return dap.session() == nil
			end, 100)
		end
		dap.clear_breakpoints()
		if debuggee and debuggee > 0 then
			vim.fn.jobstop(debuggee)
		end

		if not passed then
			local output = vim.trim(table.concat(adapter_output, ""))
			-- The configuration sets nvim-dap's log to DEBUG, so it holds every
			-- message to and from the adapter, including a failed launch.
			local dap_log = require("dap.log").create_logger("dap.log"):get_path()
			error(
				tostring(problem)
					.. "\nDebug adapter output:\n"
					.. (output ~= "" and ("  " .. output:gsub("\n", "\n  ")) or "  (none)")
					.. "\nNotifications:\n"
					.. (#notifications > 0 and ("  " .. table.concat(notifications, "\n  ")) or "  (none)")
					.. "\nTerminal check:\n"
					.. terminal_check()
					.. "\nnvim-dap log (last 150 lines):\n"
					.. log_tail(dap_log, 150)
					.. adapter_stderr(dap_log),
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
