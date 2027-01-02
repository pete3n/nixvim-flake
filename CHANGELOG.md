# Changelog

All notable changes to this flake are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### Unreleased Changed

- YAML: yamllint no longer warns about a missing `---`, the `on:` key in
  GitHub workflows, or the brace and comment spacing prettier produces. Lines
  may be 120 columns long, and longer ones are a warning instead of an error.
  A project's own yamllint config, found from the file's folder upward, or
  your user-wide one replaces these defaults.

## [0.3.1] - 25-Dec-2026

### 0.3.1 Fixed

- Overlay to workaround upstream lldb [build issue for Darwin:
(https://github.com/NixOS/nixpkgs/pull/567008)]

## [0.3.0] - 24-Dec-2026

### 0.3.0 Added

- Nix: `language_support.nix.nixd.darwinConfiguration` names a
  `darwinConfigurations` entry in the flake you open Neovim in, so nixd
  completes and documents nix-darwin options, the same way
  `nixosConfiguration` and `homeConfiguration` already work.
- Checks: `nixd-option-sets` confirms the three nixd configuration names
  produce the expressions nixd expects. A wrong one only shows up as
  missing completion, with no error.

### 0.3.0 Changed

- CI: the FlakeHub publish job stops after 30 minutes and logs at debug
  level. The v0.3.0 publish hung with no output until it was cancelled.
- CI: the publish job uses the flakehub-push program built from the same
  commit as the pinned v7 action, instead of whatever is newest on its main
  branch.

## [0.2.0] - 24-Dec-2026

### 0.2.0 Added

- Odin Language (`language_support.odin`, off by default): ols for the
  language server (it runs `odin check` on save), odinfmt for formatting and
  lldb for debugging. The Odin compiler is installed with it.
- Assembly: NASM files (`.nasm`) now get asm-lsp and the nasm Treesitter
  grammar, and are formatted with nasmfmt.
- Assembly: asm-lsp's diagnostics are tested on every system. They need the
  project's own gcc or clang, since this configuration ships no assembler.

### 0.2.0 Changed

- Assembly: asmfmt formats only Go assembly. It used to restyle every `.s`
  and `.asm` file in Go's style; GNU assembler files are now left as written.
- README: the Assembly row is now "Assembly (GAS, NASM, Go)", and a note
  explains asm-lsp's defaults and `.asm-lsp.toml`.
- CI: builds are cached in FlakeHub Cache instead of the GitHub Actions
  cache. Every action is pinned to a commit, and Dependabot opens weekly
  pull requests to update the pins.

### 0.2.0 Removed

- drop.nvim, a screensaver plugin that was installed but never set up.

### 0.2.0 Fixed

- Markdown: markdownlint no longer counts table rows or code blocks toward
  its 80-column line length (MD013), since neither can be wrapped. A
  project's own markdownlint config, found from the file's folder upward,
  replaces these defaults.
- README: added FlakeHub install instructions, and fixed the Nix flake
  examples (an unclosed `inputs` block, and `outputs` arguments that didn't
  match the inputs).
- README: CMake's Lint column now shows cmake-lint, and the platform table
  lists Lua among the debuggers CI tests on macOS.

## [0.1.0] - 23-Dec-2026

The first tagged release.

### Outputs

Built and tested on x86_64-linux, aarch64-linux and aarch64-darwin.

- `packages.<system>.default`: Neovim with the default Languages on.
- `packages.<system>.full`: every Language, every debugger and every
  Treesitter grammar.
- `packages.<system>.dockerImage` (Linux only): the `full` package in a
  container.
- `devShells.<system>.default`: a shell with the `default` package.
- `nixvimModules.default`: the whole configuration, for your own nixvim,
  home-manager or NixOS config.

### Languages

Each Language is switched on or off with `language_support.<name>.enable`, and
its debugger with `language_support.<name>.debug.enable`. On by default:
Bash, CSV, JSON, Lua, Markdown, Nix, Python, TOML, XML and YAML.

| Language | LSP | Lint | Format | Debug |
| --- | --- | --- | --- | --- |
| Assembly | asm-lsp | | asmfmt | gdb (Linux), lldb (macOS) |
| Bash | bash-language-server | shellcheck | shfmt | bashdb |
| C / C++ | clangd | clang-tidy | astyle | gdb (Linux), lldb (macOS) |
| CMake | cmake-language-server | cmake-lint | cmake-format | |
| CSV, TSV, PSV | | | | |
| Go | gopls | golangci-lint | goimports, gofumpt, golines | delve |
| JSON | vscode-json-language-server | (by the LSP) | prettier | |
| Lua | lua-language-server | luacheck | stylua | osv (Lua inside Neovim) |
| Make | autotools-language-server | checkmake | mbake | |
| Markdown | marksman | markdownlint | prettier | |
| Nix | nixd | nix | nixfmt | |
| Python | ruff | ruff | ruff | debugpy |
| Rust | rust-analyzer (rustaceanvim) | clippy | rustfmt | codelldb |
| TOML | tombi | (by the LSP) | tombi | |
| Web (JS, TS, JSX, HTML, CSS) | typescript-tools, cssls, superhtml, eslint | (by eslint) | prettier | |
| XML | | xmllint | xmllint | |
| YAML | yaml-language-server | yamllint | prettier | |
| Zig | zls | zlint | zig fmt (through zls) | lldb |

CSV, TSV and PSV get Treesitter grammars and csvview.nvim for column display.

### Testing

- `nix flake check` builds every package, starts Neovim cleanly, builds each
  Language on its own, and checks that the configuration with no Languages
  contains no heavy toolchains.
- Functional Tests (`functionalTests.<system>.all`) open a real file for each
  Language and confirm that the LSP attaches, the linter reports, the
  formatter rewrites the file and the debugger stops at a breakpoint. macOS
  CI skips the debuggers for compiled Languages, because macOS needs a user to
  approve a debugger.

### Known limitations

- Assembly support assumes x86-64 by default, and asmfmt reformats in Go's
  assembly style.
- CMake, Make and Web have no debugger yet.
- Lua debugging covers Lua running inside Neovim only, not standalone scripts.

[0.2.0]: https://github.com/pete3n/nixvim-flake/releases/tag/v0.2.0
[0.1.0]: https://github.com/pete3n/nixvim-flake/releases/tag/v0.1.0
