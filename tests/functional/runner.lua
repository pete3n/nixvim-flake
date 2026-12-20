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

local function run(component, test)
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
		wait_for_client(bufnr, spec.lsp.client)
		if spec.lsp.save then
			vim.cmd.write()
		end
		if spec.lsp.message then
			wait_for_diagnostic(bufnr, spec.lsp.message)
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
		require("conform").format({
			bufnr = bufnr,
			async = false,
			timeout_ms = timeout_ms,
			lsp_format = "fallback",
		})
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
		local bufnr = open_fixture(spec.lint.fixture)
		local lint = require("lint")
		lint.try_lint(spec.lint.linter)
		wait_for_diagnostic(bufnr, spec.lint.message, lint.get_namespace(spec.lint.linter))
	end)
end

if failures > 0 then
	log(string.format("%d component(s) failed", failures))
	vim.cmd("cquit 1")
else
	vim.cmd("quitall!")
end
