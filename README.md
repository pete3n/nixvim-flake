# Pete3n's Nixvim Flake

This is a Nix flake that provides outputs for a fully configured Neovim built with
the [Nixvim project](https://github.com/nix-community/nixvim).

My desire was to use my own opinionated defaults to provide a "batteries included"
project for anyone wanting to get started with Nix and Neovim.

This flake provides outputs for a package, dockerImage, and development shell
with Neovim fully configured with LSPs, linters, formatters, debuggers, styling,
and popular navigation plugins. It supports a number of languages which can be
enabled or disabled individually (see [Choosing languages](#choosing-packaged-languages)).

## Status: this branch tracks NixOS 26.11 (stable)

Status of the latest CI run on `main`, which tracks nixpkgs unstable:\
**Checks** confirm every configuration builds and starts cleanly.\
**Functional** tests confirm each language's server, formatter, linter, grammar
and debugger function on sample files.

|                |                                                                                                             x86_64-linux                                                                                                             |                                                                                                             aarch64-linux                                                                                                              |                                                                                                              aarch64-darwin                                                                                                              |
| -------------- | :----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------: | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------: | :--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------: |
| **Checks**     |       [![checks x86_64-linux](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/checks-x86_64-linux.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/checks.yml)       |       [![checks aarch64-linux](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/checks-aarch64-linux.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/checks.yml)       |       [![checks aarch64-darwin](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/checks-aarch64-darwin.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/checks.yml)       |
| **Functional** | [![functional x86_64-linux](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/functional-x86_64-linux.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/functional.yml) | [![functional aarch64-linux](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/functional-aarch64-linux.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/functional.yml) | [![functional aarch64-darwin](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/functional-aarch64-darwin.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/functional.yml) |

### Platform differences

|                                                     |      x86_64-linux      |     aarch64-linux      |     aarch64-darwin     |
| --------------------------------------------------- | :--------------------: | :--------------------: | :--------------------: |
| `default` and `full` packages                       |           ✅           |           ✅           |           ✅           |
| Docker image (`dockerImage`)                        |           ✅           |           ✅           |           —            |
| C / C++ and Assembly debugger                       | gdb (rr installed too) | gdb (rr installed too) |          lldb          |
| Bash, Go, Lua, Odin, Python, Rust and Zig debuggers |           ✅           |           ✅           |           ✅           |
| Debuggers tested in CI                              |          all           |          all           | Bash, Lua and Python\* |

\*macOS permissions preclude automated CI testing for Assembly, C / C++, Go,
Odin, Rust and Zig debuggers on. They are installed and configured, but not tested
in CI.

## Setup

Include this stable branch as a flake input with:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    nixvim = {
      url = "github:pete3n/nixvim-flake?ref=nixos-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixvim, ... }: {
    # Use in your outputs
  };
}
```

Published releases on Determinate's FlakeHub are built from `main` and track
nixpkgs unstable, not this branch:
[![FlakeHub](https://img.shields.io/endpoint?url=https://flakehub.com/f/pete3n/nixvim-flake/badge)](https://flakehub.com/flake/pete3n/nixvim-flake)

```nix
{
  inputs = {
    nixpkgs-unstable.url = "https://flakehub.com/f/NixOS/nixpkgs/0.1";
    nixvim = {
      url = "https://flakehub.com/f/pete3n/nixvim-flake/0.2.0";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs = { self, nixvim, ... }: {
    # Use in your outputs
  };
}
```

### Using the Developement Shell

To use Nixvim from the dev shell:
```sh
git clone https://github.com/pete3n/nixvim-flake.git
cd nixvim-flake
nix develop
```

or run it directly from Github with:
```sh
nix develop github:pete3n/nixvim-flake
```

You can create a persistent profile link for the development environment with:
```sh
nix develop --profile ./nixvim
```

"nixvim" is an arbitrary name. Use whatever name you like. This will create a
symlink to the Nix store environment derivation. You can re-open the profile with:
```sh
nix develop ./nixvim
```

### Don't Have Nix?

This flake can be built with the Nix package manager or with a NixOS system
configured with flake support. [Follow these instructions](https://nixos.org/download#download-nix)
to download and install the Nix package manager for your system.

Once you have the package manager installed, enable flake support by adding
the following line to ~/.config/nix/nix.conf or /etc/nix/nix.conf:

```ini
experimental-features = nix-command flakes
```

You will need to restart your shell or terminal session for the setting to take
effect.

## Styling

- Theme is [Tokyo Night](https://github.com/folke/tokyonight.nvim) with
  [noice](https://github.com/folke/noice.nvim) UI from [@folke](https://github.com/folke)
- [lualine](https://github.com/nvim-lualine/lualine.nvim) with onedark theme

![NixVim Demo](nixvim.gif)

## Language Support
---

| Language                     | Option                      | Default | LSP | Lint | Format | Debug |
| ---------------------------- | --------------------------- | :-----: | :-: | :--: | :----: | :---: |
| Assembly (GAS, NASM, Go)     | `language_support.asm`      |         | ✅  |  ✅  |   ✅   |  ✅   |
| Bash / sh                    | `language_support.bash`     | **on**  | ✅  |  ✅  |   ✅   |  ✅   |
| C / C++                      | `language_support.c`        |         | ✅  |  ✅  |   ✅   |  ✅   |
| CMake                        | `language_support.cmake`    |         | ✅  |  ✅  |   ✅   |   —   |
| CSV, TSV, PSV                | `language_support.csv`      | **on**  | N/A | N/A  |  N/A   |  N/A  |
| Go                           | `language_support.go`       |         | ✅  |  ✅  |   ✅   |  ✅   |
| JSON                         | `language_support.json`     | **on**  | ✅  |  ✅  |   ✅   |  N/A  |
| Lua                          | `language_support.lua`      | **on**  | ✅  |  ✅  |   ✅   |  ✅   |
| Make                         | `language_support.make`     |         | ✅  |  ✅  |   ✅   |   —   |
| Markdown                     | `language_support.markdown` | **on**  | ✅  |  ✅  |   ✅   |  N/A  |
| Nix                          | `language_support.nix`      | **on**  | ✅  |  ✅  |   ✅   |   —   |
| Odin                         | `language_support.odin`     |         | ✅  |  ✅  |   ✅   |  ✅   |
| Python                       | `language_support.python`   | **on**  | ✅  |  ✅  |   ✅   |  ✅   |
| Rust                         | `language_support.rust`     |         | ✅  |  ✅  |   ✅   |  ✅   |
| TOML                         | `language_support.toml`     | **on**  | ✅  |  ✅  |   ✅   |  N/A  |
| Web (JS, TS, JSX, HTML, CSS) | `language_support.web`      |         | ✅  |  ✅  |   ✅   |   —   |
| XML                          | `language_support.xml`      | **on**  |  —  |  ✅  |   ✅   |  N/A  |
| YAML                         | `language_support.yaml`     | **on**  | ✅  |  ✅  |   ✅   |  N/A  |
| Zig                          | `language_support.zig`      |         | ✅  |  ✅  |   ✅   |  ✅   |

---
✅ supported\
— not yet supported\
N/A does not apply\

### Choosing Packaged Languages

Enabling a language enables its language server, formatter, linter, debugger and
Treesitter grammars.

The flake provides two pre-configured packages:

- `packages.<system>.default`: Bash, CSV, JSON, Lua, Markdown, Nix, Python,
  TOML, XML and YAML
- `packages.<system>.full`: every language, every debugger and every
  Treesitter grammar (this is the default for the Docker image)

### Customize Language Support
```nix
# Example flake.nix with Nixvim
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    nixvim = {
      url = "github:pete3n/nixvim-flake?ref=nixos-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    {
      nixpkgs,
      home-manager,
      nixvim-flake,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      # The default languages, plus Go, Rust and Zig.
      nvim = nixvim-flake.packages.${system}.default.extend {
        language_support = {
          go.enable = true;
          rust.enable = true;
          zig = {
            enable = true;
            debug.enable = false; # Zig without debugging support
          };

          # Let nixd complete and document options from your flake's own
          # configurations. The names must match their keys.
          nix.nixd = {
            nixosConfiguration = "laptop";
            homeConfiguration = "user@laptop";
            # For a nix-darwin flake:
            # darwinConfiguration = "my-mac";
          };
        };
      };
    in
    {
      nixosConfigurations."laptop" = nixpkgs.lib.nixosSystem {
        modules = [
          ./configuration.nix
        ];
      };
      homeConfigurations."user@laptop" = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [
          {
            home.packages = [ nvim ];
            home.sessionVariables.EDITOR = "nvim";
          }
        ];
      };
    };
}
```

### Additional Language Options
Set the default behavior of debug support for all enabled languages:
```nix
language_support = {
    debug.enable = false # Default true
};
```
If set to false, then individual languages can still override it with their own
debug.enable option.

Install every Treesitter grammar instead of only the base set and the enabled
languages':
```nix
language_support= {
    allGrammars = true; # Default false
};
```

To provide the whole configuration for your own nixvim, home-manager or NixOS
config, import `nixvimModules.default`. The flake's package overlays will not be
applied.

### Notes
- Debugging for Python uses the project's own Python (from its venv or
devShell) to run the program being debugged.

- Assembly: asm-lsp uses the instruction set of the machine Neovim runs on
(x86-64 or ARM64) and assumes the GNU assembler. Its diagnostics come from
running your project's `gcc` or `clang` on the file.

- Go assembly is formatted with asmfmt and NASM with nasmfmt. To work with
another instruction set or assembler, add a `.asm-lsp.toml` to the project root,
for example:

```toml
[default_config]
assembler = "nasm"           # gas, nasm, masm, fasm, go, ca65, avr, mars
instruction_set = "x86-64"   # x86, x86-64, arm, arm64, riscv, mips
```
See the [asm-lsp README](https://github.com/bergercookie/asm-lsp) for the
diagnostics options, such as running `nasm` instead of `gcc`.

- The Assembly debugger only runs programs built for the machine's own CPU.

- Debugging for Lua is for Lua running inside Neovim, such as your config or a
plugin, through [osv](https://github.com/jbyuki/one-small-step-for-vimkind).
In the Neovim that runs the code, start the debug server with `<leader>dns`.
In a second Neovim instance, set breakpoints and start the "Attach to running Neovim"
configuration (`<F5>`). Then make the first Neovim instance run the code.

## Dependencies
Thanks to everyone who has helped to build a great software ecosystem around
Nix and Neovim by building and and maintaining these projects:

### Foundational

- [Neovim] - The amazing editor that everything is built around and with.
- [Nixvim] - The Neovim configuration system that makes this project possible.
- [Nix and nixpkgs] - Making declarative and reproducible software possible.
- [Tree-sitter] - The reason I don't have to write REGEX.

[Neovim]: https://neovim.io
[Nixvim]: https://github.com/nix-community/nixvim
[Nix and nixpkgs]: https://nixos.org
[Tree-sitter]: https://github.com/tree-sitter/tree-sitter

### Plugins

Plugins marked with a Language are installed only when that language is
enabled. The debugging plugins are installed only when at least one language
has its debugger enabled.

#### Completion

- [blink.cmp] - Code completion
- [friendly-snippets] - Snippet collection
- [lspkind] - Icons in the completion menu
- [LuaSnip] - Snippet engine
- [nvim-autopairs] - Close brackets and quotes automatically

[blink.cmp]: https://github.com/saghen/blink.cmp
[friendly-snippets]: https://github.com/rafamadriz/friendly-snippets
[lspkind]: https://github.com/onsails/lspkind.nvim
[LuaSnip]: https://github.com/L3MON4D3/LuaSnip
[nvim-autopairs]: https://github.com/windwp/nvim-autopairs

#### Debugging

- [nvim-dap] - Debug Adapter Protocol client
- [nvim-dap-ui] - Debugger UI
- [nvim-dap-virtual-text] - Variable values as virtual text
- [telescope-dap] - Telescope pickers for breakpoints, frames and variables

[nvim-dap]: https://codeberg.org/mfussenegger/nvim-dap
[nvim-dap-ui]: https://github.com/rcarriga/nvim-dap-ui
[nvim-dap-virtual-text]: https://github.com/theHamsta/nvim-dap-virtual-text
[telescope-dap]: https://github.com/nvim-telescope/telescope-dap.nvim

#### Editing and Git

- [diffview] - Diff and file history views
- [fugitive] - Git wrapper
- [git-worktree] - Switch between git worktrees
- [gitsigns] - Git changes in the sign column
- [hex] - Hex editing
- [mini.nvim] - Commenting, icons and help docs (mini.comment, mini.icons, mini.doc)
- [neogit] - Git interface
- [undotree] - Undo history visualizer
- [vim-dadbod] - Database client, with
  [vim-dadbod-ui] and
  [vim-dadbod-completion]

[diffview]: https://github.com/sindrets/diffview.nvim
[fugitive]: https://github.com/tpope/vim-fugitive
[git-worktree]: https://github.com/polarmutex/git-worktree.nvim
[gitsigns]: https://github.com/lewis6991/gitsigns.nvim
[hex]: https://github.com/RaafatTurki/hex.nvim
[mini.nvim]: https://github.com/nvim-mini/mini.nvim
[neogit]: https://github.com/NeogitOrg/neogit
[undotree]: https://github.com/mbbill/undotree
[vim-dadbod]: https://github.com/tpope/vim-dadbod
[vim-dadbod-ui]: https://github.com/kristijanhusak/vim-dadbod-ui
[vim-dadbod-completion]: https://github.com/kristijanhusak/vim-dadbod-completion

#### Folding

- [nvim-ufo] - Better folds

[nvim-ufo]: https://github.com/kevinhwang91/nvim-ufo

#### LSP, Linting and Formatting

- [conform] - Formatters
- [nvim-lint] - Linters
- [nvim-lspconfig] - Language server configurations
- [trouble] - Diagnostics list

[conform]: https://github.com/stevearc/conform.nvim
[nvim-lint]: https://codeberg.org/mfussenegger/nvim-lint
[nvim-lspconfig]: https://github.com/neovim/nvim-lspconfig
[trouble]: https://github.com/folke/trouble.nvim

#### Navigation and Keymaps

- [flash] - Jump anywhere with a few keys
- [harpoon] - Fast file/buffer switching
- [nvim-tree] - File explorer sidebar
- [oil] - File explorer that edits like a buffer
- [persistence] - Session saving and restoring
- [which-key] - Shows available keymaps

[flash]: https://github.com/folke/flash.nvim
[harpoon]: https://github.com/ThePrimeagen/harpoon
[nvim-tree]: https://github.com/nvim-tree/nvim-tree.lua
[oil]: https://github.com/stevearc/oil.nvim
[persistence]: https://github.com/folke/persistence.nvim
[which-key]: https://github.com/folke/which-key.nvim

#### Search

- [telescope] - Fuzzy finder, with these extensions:
  - [file-browser]
  - [fzf-native]
  - [live-grep-args]
  - [telescope-cc] - Conventional commits
  - [telescope-repo]
  - [ui-select]
  - [undo]
  - [zoxide]
- [neoclip] - Clipboard history
- [todo-comments] - Highlight and search TODO comments

[telescope]: https://github.com/nvim-telescope/telescope.nvim
[file-browser]: https://github.com/nvim-telescope/telescope-file-browser.nvim
[fzf-native]: https://github.com/nvim-telescope/telescope-fzf-native.nvim
[live-grep-args]: https://github.com/nvim-telescope/telescope-live-grep-args.nvim
[telescope-cc]: https://github.com/olacin/telescope-cc.nvim
[telescope-repo]: https://github.com/cljoly/telescope-repo.nvim
[ui-select]: https://github.com/nvim-telescope/telescope-ui-select.nvim
[undo]: https://github.com/debugloop/telescope-undo.nvim
[zoxide]: https://github.com/jvgrootveld/telescope-zoxide
[neoclip]: https://github.com/AckslD/nvim-neoclip.lua
[todo-comments]: https://github.com/folke/todo-comments.nvim

#### Styling

- [Tokyo Night] - Colorscheme
- [lualine] - Statusline
- [noice] - Messages, cmdline and popupmenu UI
- [nvim-notify] - Notification manager
- [nvim-web-devicons] - File icons
- [rainbow-delimiters] - Color matching brackets
- [snacks] - Dashboard, indent guides, dimming, zen mode and keymaps
- [twilight] - Dim inactive code

[Tokyo Night]: https://github.com/folke/tokyonight.nvim
[lualine]: https://github.com/nvim-lualine/lualine.nvim
[noice]: https://github.com/folke/noice.nvim
[nvim-notify]: https://github.com/rcarriga/nvim-notify
[nvim-web-devicons]: https://github.com/nvim-tree/nvim-web-devicons
[rainbow-delimiters]: https://gitlab.com/HiPhish/rainbow-delimiters.nvim
[snacks]: https://github.com/folke/snacks.nvim
[twilight]: https://github.com/folke/twilight.nvim

#### Treesitter

- [nvim-treesitter] - Parsing system interface
- [nvim-treesitter-context] - Keep the current function's header in view
- [nvim-treesitter-textobjects] - Syntax aware text-objects
- [ninjection] - Edit injected languages with Treesitter and LSP support

[nvim-treesitter]: https://github.com/nvim-treesitter/nvim-treesitter
[nvim-treesitter-context]: https://github.com/nvim-treesitter/nvim-treesitter-context
[nvim-treesitter-textobjects]: https://github.com/nvim-treesitter/nvim-treesitter-textobjects
[ninjection]: https://github.com/pete3n/ninjection.nvim

#### Language-specific

- [csvview] - Aligned column view (CSV)
- [lazydev] - Neovim Lua API completion (Lua)
- [nvim-dap-go] - Go debugging configuration (Go)
- [nvim-dap-python] - Python debugging configuration (Python)
- [nix-prefetch.nvim] - Compute and update Nix hashes in the editor (Nix, beta)
- [one-small-step-for-vimkind] - Debug adapter for Lua running inside Neovim (Lua)
- [render-markdown] - Rendered Markdown in the buffer (Markdown)
- [rustaceanvim] - Rust tooling and rust-analyzer management (Rust)
- [typescript-tools] - TypeScript language server in Lua (Web)

[csvview]: https://github.com/hat0uma/csvview.nvim
[lazydev]: https://github.com/folke/lazydev.nvim
[nvim-dap-go]: https://github.com/leoluz/nvim-dap-go
[nvim-dap-python]: https://codeberg.org/mfussenegger/nvim-dap-python
[nix-prefetch.nvim]: https://github.com/pete3n/nix-prefetch.nvim
[one-small-step-for-vimkind]: https://github.com/jbyuki/one-small-step-for-vimkind
[render-markdown]: https://github.com/MeanderingProgrammer/render-markdown.nvim
[rustaceanvim]: https://github.com/mrcjkb/rustaceanvim
[typescript-tools]: https://github.com/pmizio/typescript-tools.nvim

### Language Tools

Each language's tools are installed only when that language is enabled, and
its debugger only when its debugging is enabled.

#### Assembly

- [asm-lsp] - Language server
- [asmfmt] - Go assembly formatter
- [nasmfmt] - NASM formatter
- [GDB] - Debugger (Linux)
- [rr] - Record and replay debugging (Linux)
- [LLDB] - Debugger (macOS)

[asm-lsp]: https://github.com/bergercookie/asm-lsp
[asmfmt]: https://github.com/klauspost/asmfmt
[nasmfmt]: https://github.com/yamnikov-oleg/nasmfmt
[GDB]: https://www.gnu.org/software/gdb/
[rr]: https://rr-project.org/
[LLDB]: https://lldb.llvm.org/

#### Bash

- [bash-language-server] - Language server
- [ShellCheck] - Linter
- [shfmt] - Formatter
- [bashdb] - Debugger
- [vscode-bash-debug] - Debug adapter for bashdb

[bash-language-server]: https://github.com/bash-lsp/bash-language-server
[ShellCheck]: https://www.shellcheck.net/
[shfmt]: https://github.com/mvdan/sh
[bashdb]: https://bashdb.sourceforge.net/
[vscode-bash-debug]: https://github.com/rogalmic/vscode-bash-debug

#### C / C++

- [clangd] - Language server
- [clang-tidy] - Linter
- [Artistic Style] - Formatter
- [GDB], [rr] and [LLDB] - Debuggers (see Assembly)

[clangd]: https://clangd.llvm.org/
[clang-tidy]: https://clang.llvm.org/extra/clang-tidy/
[Artistic Style]: https://astyle.sourceforge.net/

#### CMake

- [cmake-language-server] - Language server
- [cmakelang] - cmake-format and cmake-lint

[cmake-language-server]: https://github.com/regen100/cmake-language-server
[cmakelang]: https://github.com/cheshirekow/cmake_format

#### Go

- [Go] - Compiler and toolchain
- [gopls] - Language server
- [golangci-lint] - Linter
- [goimports] - Import formatter
- [gofumpt] - Formatter
- [golines] - Line length formatter
- [Delve] - Debugger

[Go]: https://go.dev/
[gopls]: https://github.com/golang/tools/tree/master/gopls
[golangci-lint]: https://golangci-lint.run/
[goimports]: https://pkg.go.dev/golang.org/x/tools/cmd/goimports
[gofumpt]: https://github.com/mvdan/gofumpt
[golines]: https://github.com/golangci/golines
[Delve]: https://github.com/go-delve/delve

#### JSON

- [vscode-langservers-extracted] - JSON language server (CSS and ESLint for Web)
- [Prettier] - Formatter (also Markdown, YAML and Web)

[vscode-langservers-extracted]: https://github.com/hrsh7th/vscode-langservers-extracted
[Prettier]: https://prettier.io/

#### Lua

- [lua-language-server] - Language server
- [luacheck] - Linter
- [StyLua] - Formatter

[lua-language-server]: https://github.com/luals/lua-language-server
[luacheck]: https://github.com/lunarmodules/luacheck
[StyLua]: https://github.com/johnnymorganz/stylua

#### Make

- [autotools-language-server] - Language server
- [checkmake] - Linter
- [mbake] - Formatter

[autotools-language-server]: https://github.com/Freed-Wu/autotools-language-server
[checkmake]: https://github.com/checkmake/checkmake
[mbake]: https://github.com/EbodShojaei/bake

#### Markdown

- [Marksman] - Language server
- [markdownlint-cli] - Linter
- [pylatexenc] - LaTeX rendering for render-markdown

[Marksman]: https://github.com/artempyanykh/marksman
[markdownlint-cli]: https://github.com/igorshubovych/markdownlint-cli
[pylatexenc]: https://pylatexenc.readthedocs.io

#### Nix

- [nixd] - Language server
- [nixfmt] - Formatter
- [nixpkgs-fmt] - Formatter
- [jq] - JSON processor used by nix-prefetch.nvim

[nixd]: https://github.com/nix-community/nixd
[nixfmt]: https://github.com/NixOS/nixfmt
[nixpkgs-fmt]: https://nix-community.github.io/nixpkgs-fmt
[jq]: https://jqlang.github.io/jq/

#### Odin

- [Odin] - Compiler
- [ols] - Language server and odinfmt formatter
- [LLDB] - Debugger

[Odin]: https://odin-lang.org/
[ols]: https://github.com/DanielGavin/ols

#### Python

- [Ruff] - Language server, linter and formatter
- [debugpy] - Debugger

[Ruff]: https://github.com/astral-sh/ruff
[debugpy]: https://github.com/microsoft/debugpy

#### Rust

- [Rust] - Compiler and Cargo
- [rust-analyzer] - Language server
- [Clippy] - Linter
- [rustfmt] - Formatter
- [CodeLLDB] - Debug adapter

[Rust]: https://www.rust-lang.org/
[rust-analyzer]: https://rust-analyzer.github.io
[Clippy]: https://rust-lang.github.io/rust-clippy/
[rustfmt]: https://github.com/rust-lang/rustfmt
[CodeLLDB]: https://github.com/vadimcn/vscode-lldb

#### TOML

- [Tombi] - Language server, linter and formatter

[Tombi]: https://github.com/tombi-toml/tombi

#### Web

- [TypeScript] - Used by typescript-tools
- [SuperHTML] - HTML language server
- [vscode-langservers-extracted] - CSS and ESLint language servers
- [prettierd] - Prettier, kept running for faster formatting

[TypeScript]: https://www.typescriptlang.org/
[SuperHTML]: https://github.com/kristoff-it/superhtml
[prettierd]: https://github.com/fsouza/prettierd

#### XML

- [libxml2] - xmllint, the linter and formatter

[libxml2]: https://gitlab.gnome.org/GNOME/libxml2

#### YAML

- [yaml-language-server] - Language server
- [yamllint] - Linter

[yaml-language-server]: https://github.com/redhat-developer/yaml-language-server
[yamllint]: https://github.com/adrienverge/yamllint

#### Zig

- [Zig] - Compiler
- [ZLS] - Language server and formatter
- [zlint] - Linter
- [LLDB] - Debugger

[Zig]: https://ziglang.org/
[ZLS]: https://github.com/zigtools/zls
[zlint]: https://github.com/DonIsaac/zlint

### Command-line Tools
Used by the plugins above, and always installed.

- [ripgrep] - Text search for Telescope
- [fd] - File search for Telescope and nvim-tree
- [fzf] - Fuzzy matching
- [zoxide] - Frequent directories for telescope-zoxide
- [Git] - For the Git plugins
- [xxd] - Hex dumps for hex.nvim (from Vim)
- [tree-sitter CLI] - Grammar tooling

[ripgrep]: https://github.com/BurntSushi/ripgrep
[fd]: https://github.com/sharkdp/fd
[fzf]: https://github.com/junegunn/fzf
[Git]: https://git-scm.com/
[xxd]: https://www.vim.org/
[tree-sitter CLI]: https://github.com/tree-sitter/tree-sitter

## Resources
Much of the configuration for this flake was gleaned from numerous instructional
videos and howto guides for Neovim including:

- Keymaps and Harpoon configuration from [ThePrimeagen's video](https://www.youtube.com/watch?v=w7i4amO_zaE)
- LSP setup guide with [TJ DeVries and Bashbunni](https://youtu.be/puWgHa7k3SY?list=PL3PYGQRVAjrMxP5HK45CTnR7Yv-QYR1Qp)
- Linting and Formatting from [Josean Martinez](https://youtu.be/ybUE4D80XSk)
- Telescope and Treesitter setup again [with TJ DeVries](https://youtu.be/stqUbv-5u2s)
- In-depth [Treesitter configuration with Josean Martinez](https://www.youtube.com/watch?v=CEMPq_r8UYQ&list=LL&index=1&t=40s)
- Completions with nvim-cmp [from TJ again](https://youtu.be/_DnmphIwnjo)
- Debugging with DAP with [TJ and Bashbunni](https://youtu.be/0moS8UHupGc)

## Thanks
Big shout out to the Nix and Neovim community for all the awesome plugins, documentation,
videos, and support. There are too many people to thank, but for this project in
particular, I'd like to thank [@vimjoyer](https://github.com/vimjoyer) for piquing
my interest in Nixvim with [his video](https://youtu.be/b641h63lqy0) and [@GaetanLepage](https://github.com/GaetanLepage)
for maintaining the Nixvim project.
