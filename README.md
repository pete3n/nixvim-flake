# Nixvim Dev-shell Environment

This is a Nix flake that provides outputs for a fully configured Neovim built with
the [Nixvim project](https://github.com/nix-community/nixvim).

My desire was to use my own opinionated defaults to provide a "batteries included"
project for anyone wanting to get started with Nix and Neovim.

This flake provides a package, dockerImage, and development shell with Neovim
fully configured with LSPs, linters, formatters, debuggers, styling, and
popular navigation plugins. It supports a number of languages which can be
enabled or disabled individually (see [Choosing languages](#choosing-languages)).

## Status: Current tracking nixpkgs unstable/v27.05

Status of the latest CI run on `main`:<br>
**Checks** confirm every configuration builds and starts cleanly<br>
**Functional** tests confirm each language's server, formatter, linter, grammar
and debugger function on sample files.

|                |                                                                                                             x86_64-linux                                                                                                             |                                                                                                             aarch64-linux                                                                                                              |                                                                                                              aarch64-darwin                                                                                                              |
| -------------- | :----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------: | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------: | :--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------: |
| **Checks**     |       [![checks x86_64-linux](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/checks-x86_64-linux.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/checks.yml)       |       [![checks aarch64-linux](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/checks-aarch64-linux.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/checks.yml)       |       [![checks aarch64-darwin](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/checks-aarch64-darwin.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/checks.yml)       |
| **Functional** | [![functional x86_64-linux](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/functional-x86_64-linux.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/functional.yml) | [![functional aarch64-linux](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/functional-aarch64-linux.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/functional.yml) | [![functional aarch64-darwin](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/functional-aarch64-darwin.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/functional.yml) |

## Setup

This flake can be built with the Nix package manager or with a NixOS system
configured with flake support. [Follow these instructions](https://nixos.org/download#download-nix)
to download and install the Nix package manager for your system.

Once you have the package manager installed, enable flake support by adding
the following line to ~/.config/nix/nix.conf or /etc/nix/nix.conf:

```
experimental-features = nix-command flakes
```

You will need to restart your shell or terminal session for the setting to take effect.

### Dev-shell

To use Neovim from the dev-shell, clone this repo with:

```sh
git clone https://github.com/pete3n/nixvim-flake.git
```

cd to the repo and enter the dev-shell environment with:

```sh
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

Include as a flake input with:

```nix
{
  inputs = {
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nixvim = {
      url = "github:pete3n/nixvim-flake?ref=main";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

  outputs = { self, nixvim }: {
    # Use in your outputs
  };
}
```

Or from flakehub with Determinate Nix:

[![FlakeHub](https://img.shields.io/endpoint?url=https://flakehub.com/f/pete3n/nixvim-flake/badge)](https://flakehub.com/flake/pete3n/nixvim-flake)

```nix
{
  inputs = {
    nixpkgs-unstable.url = "https://flakehub.com/f/NixOS/nixpkgs/0.1";
    nixvim = {
      url = "https://flakehub.com/f/pete3n/nixvim-flake/0.1.0";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs = { self, nixvim }: {
    # Use in your outputs
  };
}
```

## Styling

- Theme is [Tokyo Night](https://github.com/folke/tokyonight.nvim) with
  [noice](https://github.com/folke/noice.nvim) UI from [@folke](https://github.com/folke)
- [lualine](https://github.com/nvim-lualine/lualine.nvim) with onedark theme

![NixVim Demo](nixvim.gif)

## Language Support

Enabling a language enables its language server, formatter, linter, debugger and
Treesitter grammars.

This table shows the current support and default configuration for languages:

---

| Language                     | Option                      | Default | LSP | Lint | Format | Debug |
| ---------------------------- | --------------------------- | :-----: | :-: | :--: | :----: | :---: |
| Assembly (GAS, NASM, Go)     | `language_support.asm`      |         | ✅  |  ✅  |   ✅   |  ✅   |
| Bash / sh                    | `language_support.bash`     | **on**  | ✅  |  ✅  |   ✅   |  ✅   |
| C / C++                      | `language_support.c`        |         | ✅  |  ✅  |   ✅   |  ✅   |
| CMake                        | `language_support.cmake`    |         | ✅  |  —   |   ✅   |   —   |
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

✅ supported<br>
— not yet supported<br>
N/A does not apply<br>
<br>
Notes: Debugging for Python uses the project's own Python (from its venv or
devShell) to run the program being debugged.

Assembly: asm-lsp uses the instruction set of the machine Neovim runs on
(x86-64 or ARM64) and assumes the GNU assembler. Its diagnostics come from
running your project's `gcc` or `clang` on the file; this configuration ships
no assembler. Go assembly is formatted with asmfmt and NASM with nasmfmt;
GNU assembler files are left as written. To work with another instruction set
or assembler, add a `.asm-lsp.toml` to the project root, for example:

```toml
[default_config]
assembler = "nasm"           # gas, nasm, masm, fasm, go, ca65, avr, mars
instruction_set = "x86-64"   # x86, x86-64, arm, arm64, riscv, mips, z80, 6502, ...
```

See the [asm-lsp README](https://github.com/bergercookie/asm-lsp) for the
diagnostics options, such as running `nasm` instead of `gcc`.

The Assembly debugger only runs programs built for the machine's own CPU.

Debugging for Lua is for Lua running inside Neovim, such as your config or a
plugin, through [osv](https://github.com/jbyuki/one-small-step-for-vimkind).
In the Neovim that runs the code, start the debug server with `<leader>dns`.
In a second Neovim instance, set breakpoints and start the "Attach to running Neovim"
configuration (`<F5>`). Then make the first Neovim instance run the code.

### Platform differences

|                                                |      x86_64-linux      |     aarch64-linux      |  aarch64-darwin   |
| ---------------------------------------------- | :--------------------: | :--------------------: | :---------------: |
| `default` and `full` packages                  |           ✅           |           ✅           |        ✅         |
| Docker image (`dockerImage`)                   |           ✅           |           ✅           |         —         |
| C / C++ and Assembly debugger                  | gdb (rr installed too) | gdb (rr installed too) |       lldb        |
| Bash, Go, Odin, Python, Rust and Zig debuggers |           ✅           |           ✅           |        ✅         |
| Debuggers tested in CI                         |          all           |          all           | Bash and Python\* |

\*macOS lets a debugger take control of a program only after a user
approves it, which can't happen inside a Nix build. CI skips the debuggers
for compiled languages (Assembly, C / C++, Go, Odin, Rust and Zig) on macOS. They are
installed and configured, but not tested by CI.

### Choosing languages

The flake provides two pre-configured packages:

- `packages.<system>.default`: Bash, CSV, JSON, Lua, Markdown, Nix, Python,
  TOML, XML and YAML
- `packages.<system>.full`: every language, every debugger and every
  Treesitter grammar (this is the default for the Docker image)

To customize your language support, extend the default package:

```nix
nixvim-flake.packages.${system}.default.extend {
  language_support = {
    go.enable = true;
    rust.enable = true;
    python = {
      enable = true;
      debug.enable = false; # Python without its debugger
    };
  };
}
```

Other switches:

- `language_support.debug.enable` (default `true`) sets the default for
  every language's `debug.enable`. Set it to `false` to disable debuggers by default;
  With it set to false, each language must individually set `debug.enable`, to
  override it. With no debuggers enabled, the DAP plugins are excluded.
- `language_support.allGrammars` (default `false`) installs every Treesitter
  grammar instead of just the base set plus the enabled languages' grammars.
- `language_support.nix.nixd.nixosConfiguration` and
  `language_support.nix.nixd.homeConfiguration` configure NixOS / home-manager
  options nixd should read from, e.g. `"my-laptop"` and `"me@my-laptop"`.

To provide the whole configuration for your own nixvim, home-manager or NixOS
config, import `nixvimModules.default`. The flake's package overlays will not be
applied.

## Plugins

Plugins marked with a Language are installed only when that language is enabled.
The debugging plugins are installed only the language has its debugger enabled.

### Completion

- [blink.cmp](https://github.com/saghen/blink.cmp) - Code completion
- [friendly-snippets](https://github.com/rafamadriz/friendly-snippets) - Snippet collection
- [lspkind](https://github.com/onsails/lspkind.nvim) - Icons in the completion menu
- [LuaSnip](https://github.com/L3MON4D3/LuaSnip) - Snippet engine
- [nvim-autopairs](https://github.com/windwp/nvim-autopairs) - Close brackets and quotes automatically

### Debugging

- [nvim-dap](https://codeberg.org/mfussenegger/nvim-dap) - Debug Adapter Protocol client
- [nvim-dap-ui](https://github.com/rcarriga/nvim-dap-ui) - Debugger UI
- [nvim-dap-virtual-text](https://github.com/theHamsta/nvim-dap-virtual-text) - Variable values as virtual text
- [telescope-dap](https://github.com/nvim-telescope/telescope-dap.nvim) - Telescope pickers for breakpoints, frames and variables

### Editing and Git

- [diffview](https://github.com/sindrets/diffview.nvim) - Diff and file history views
- [fugitive](https://github.com/tpope/vim-fugitive) - Git wrapper
- [git-worktree](https://github.com/polarmutex/git-worktree.nvim) - Switch between git worktrees
- [gitsigns](https://github.com/lewis6991/gitsigns.nvim) - Git changes in the sign column
- [hex](https://github.com/RaafatTurki/hex.nvim) - Hex editing
- [mini.nvim](https://github.com/nvim-mini/mini.nvim) - Commenting, icons and help docs (mini.comment, mini.icons, mini.doc)
- [neogit](https://github.com/NeogitOrg/neogit) - Git interface
- [undotree](https://github.com/mbbill/undotree) - Undo history visualizer
- [vim-dadbod](https://github.com/tpope/vim-dadbod) - Database client, with
  [vim-dadbod-ui](https://github.com/kristijanhusak/vim-dadbod-ui) and
  [vim-dadbod-completion](https://github.com/kristijanhusak/vim-dadbod-completion)

### Folding

- [nvim-ufo](https://github.com/kevinhwang91/nvim-ufo) - Better folds

### LSP, Linting and Formatting

- [conform](https://github.com/stevearc/conform.nvim) - Formatters
- [nvim-lint](https://codeberg.org/mfussenegger/nvim-lint) - Linters
- [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig) - Language server configurations
- [trouble](https://github.com/folke/trouble.nvim) - Diagnostics list

### Navigation and Keymaps

- [flash](https://github.com/folke/flash.nvim) - Jump anywhere with a few keys
- [harpoon](https://github.com/ThePrimeagen/harpoon) - Fast file/buffer switching
- [nvim-tree](https://github.com/nvim-tree/nvim-tree.lua) - File explorer sidebar
- [oil](https://github.com/stevearc/oil.nvim) - File explorer that edits like a buffer
- [persistence](https://github.com/folke/persistence.nvim) - Session saving and restoring
- [which-key](https://github.com/folke/which-key.nvim) - Shows available keymaps

### Search

- [telescope](https://github.com/nvim-telescope/telescope.nvim) - Fuzzy finder, with these extensions:
  - [file-browser](https://github.com/nvim-telescope/telescope-file-browser.nvim)
  - [fzf-native](https://github.com/nvim-telescope/telescope-fzf-native.nvim)
  - [live-grep-args](https://github.com/nvim-telescope/telescope-live-grep-args.nvim)
  - [telescope-cc](https://github.com/olacin/telescope-cc.nvim) - Conventional commits
  - [telescope-repo](https://github.com/cljoly/telescope-repo.nvim)
  - [ui-select](https://github.com/nvim-telescope/telescope-ui-select.nvim)
  - [undo](https://github.com/debugloop/telescope-undo.nvim)
  - [zoxide](https://github.com/jvgrootveld/telescope-zoxide)
- [neoclip](https://github.com/AckslD/nvim-neoclip.lua) - Clipboard history
- [todo-comments](https://github.com/folke/todo-comments.nvim) - Highlight and search TODO comments

### Styling

- [Tokyo Night](https://github.com/folke/tokyonight.nvim) - Colorscheme
- [lualine](https://github.com/nvim-lualine/lualine.nvim) - Statusline
- [noice](https://github.com/folke/noice.nvim) - Messages, cmdline and popupmenu UI
- [nvim-notify](https://github.com/rcarriga/nvim-notify) - Notification manager
- [nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons) - File icons
- [rainbow-delimiters](https://gitlab.com/HiPhish/rainbow-delimiters.nvim) - Color matching brackets
- [snacks](https://github.com/folke/snacks.nvim) - Dashboard, indent guides, dimming, zen mode and keymaps
- [twilight](https://github.com/folke/twilight.nvim) - Dim inactive code

### Treesitter

- [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) - Parsing system interface
- [nvim-treesitter-context](https://github.com/nvim-treesitter/nvim-treesitter-context) - Keep the current function's header in view
- [nvim-treesitter-textobjects](https://github.com/nvim-treesitter/nvim-treesitter-textobjects) - Syntax aware text-objects
- [ninjection](https://github.com/pete3n/ninjection.nvim) - Edit injected languages with Treesitter and LSP support

### Language-specific

- [csvview](https://github.com/hat0uma/csvview.nvim) - Aligned column view (CSV)
- [lazydev](https://github.com/folke/lazydev.nvim) - Neovim Lua API completion (Lua)
- [nvim-dap-go](https://github.com/leoluz/nvim-dap-go) - Go debugging configuration (Go)
- [nvim-dap-python](https://codeberg.org/mfussenegger/nvim-dap-python) - Python debugging configuration (Python)
- [one-small-step-for-vimkind](https://github.com/jbyuki/one-small-step-for-vimkind) - Debug adapter for Lua running inside Neovim (Lua)
- [render-markdown](https://github.com/MeanderingProgrammer/render-markdown.nvim) - Rendered Markdown in the buffer (Markdown)
- [rustaceanvim](https://github.com/mrcjkb/rustaceanvim) - Rust tooling and rust-analyzer management (Rust)
- [typescript-tools](https://github.com/pmizio/typescript-tools.nvim) - TypeScript language server in Lua (Web)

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
