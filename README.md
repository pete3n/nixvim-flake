# Nixvim Dev-shell Environment

This is a Nix flake configuration for Neovim built with the [Nixvim project](https://github.com/nix-community/nixvim)
It is fully configured with LSPs, linters, formatters, debuggers, styling, and
popular navigation plugins. It supports a number of language which can be or
enabled or disabled along with their components (see [Choosing languages](#choosing-languages)).

## Status: Refactoring for language specific modules

Status of the latest CI run on `main`. **Checks** confirm every configuration
builds and starts cleanly; **Functional** tests confirm each language's
server, formatter, linter, grammar and debugger function on sample files.

| | x86_64-linux | aarch64-linux | aarch64-darwin |
| --- | :-: | :-: | :-: |
| **Checks** | [![checks x86_64-linux](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/checks-x86_64-linux.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/checks.yml) | [![checks aarch64-linux](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/checks-aarch64-linux.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/checks.yml) | [![checks aarch64-darwin](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/checks-aarch64-darwin.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/checks.yml) |
| **Functional** | [![functional x86_64-linux](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/functional-x86_64-linux.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/functional.yml) | [![functional aarch64-linux](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/functional-aarch64-linux.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/functional.yml) | [![functional aarch64-darwin](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/pete3n/nixvim-flake/badges/functional-aarch64-darwin.json)](https://github.com/pete3n/nixvim-flake/actions/workflows/functional.yml) |

## Setup

This flake can be built with the Nix package manager or with a NixOS system
configured with flake support. [Follow these instructions](https://nixos.org/download#download-nix)
to download and install the Nix package manager for your system.

Once you have the package manager installed, enable flak support by adding
the following line to ~/.config/nix/nix.conf or /etc/nix/nix.conf:

```
experimental-features = nix-command flakes
```

You will need to restart your shell or terminal session for the setting to take effect.

### Dev-shell

To use Neovim from the dev-shell, clone this repo with:

```
git clone https://github.com/pete3n/nixvim-flake.git
```

cd to the repo and enter the dev-shell environment with:

```
nix develop
```

or run it directly from Github with:

```
nix develop github:pete3n/nixvim-flake
```

You can create a persistent profile link for the development environment with:

```
nix develop --profile ./nixvim
```

"nixvim" is an arbitrary name. Use whatever name you like. This will create a
symlink to the Nix store environment derivation. You can re-open the profile with:

```
nix develop ./nixvim
```

Include as a flake input with:
```
  inputs = {
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nixvim = {
      url = "github:pete3n/nixvim-flake?ref=main";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
```

## Styling

- Theme is [Tokyo Night](https://github.com/folke/tokyonight.nvim) with
  [noice](https://github.com/folke/noice.nvim) UI from [@folke](https://github.com/folke)
- [lualine](https://github.com/nvim-lualine/lualine.nvim) with onedark theme

![NixVim Demo](nixvim.gif)

## Language Support

Each language is switched on or off as a whole: its language server, formatter,
linter, debugger and Treesitter grammars come and go together. Lua, Nix and
Bash are on by default (Neovim is configured in Lua, Nixvim in Nix, and nearly
every project has shell scripts); everything else is opt-in, which keeps the
default closure small.

---

| Language                     | Option                      | Default | LSP | Lint | Format | Debug |
| ---------------------------- | --------------------------- | :-----: | :-: | :--: | :----: | :---: |
| Assembly (x86-64, AArch64)   | `language_support.asm`      |   off   |  ✅ |  —   |   ✅   |   ✅  |
| Bash / sh                    | `language_support.bash`     | **on**  |  ✅ |  ✅  |   ✅   |   ✅  |
| C / C++                      | `language_support.c`        |   off   |  ✅ |  ✅  |   ✅   |   ✅  |
| CMake                        | `language_support.cmake`    |   off   |  ✅ |  —   |   ✅   |   —   |
| CSV, TSV, PSV                | `language_support.csv`      |   off   | N/A | N/A  |  N/A   |  N/A  |
| Go                           | `language_support.go`       |   off   |  ✅ |  ✅  |   ✅   |   ✅  |
| JSON                         | `language_support.json`     |   off   |  ✅ |  ✅  |   ✅   |  N/A  |
| Lua                          | `language_support.lua`      | **on**  |  ✅ |  ✅  |   ✅   |   ✅  |
| Make                         | `language_support.make`     |   off   |  ✅ |  ✅  |   ✅   |   —   |
| Markdown                     | `language_support.markdown` |   off   |  ✅ |  ✅  |   ✅   |  N/A  |
| Nix                          | `language_support.nix`      | **on**  |  ✅ |  ✅  |   ✅   |   —   |
| Python                       | `language_support.python`   |   off   |  ✅ |  ✅  |   ✅   |   ✅  |
| Rust                         | `language_support.rust`     |   off   |  ✅ |  ✅  |   ✅   |   ✅  |
| TOML                         | `language_support.toml`     |   off   |  ✅ |  ✅  |   ✅   |  N/A  |
| Web (JS, TS, JSX, HTML, CSS) | `language_support.web`      |   off   |  ✅ |  ✅  |   ✅   |   —   |
| XML                          | `language_support.xml`      |   off   |  —  |  ✅  |   ✅   |  N/A  |
| YAML                         | `language_support.yaml`     |   off   |  ✅ |  ✅  |   ✅   |  N/A  |
| Zig                          | `language_support.zig`      |   off   |  ✅ |  ✅  |   ✅   |   ✅  |

---

✅ supported · — not supported yet · N/A does not apply

Debugging for Python uses the project's own Python (from its venv or
devShell) to run the program being debugged.

Debugging for Lua is for Lua running inside Neovim, such as your config or a
plugin, through [osv](https://github.com/jbyuki/one-small-step-for-vimkind).
In the Neovim that runs the code, start the debug server with `<leader>dns`.
In a second Neovim, set breakpoints and start the "Attach to running Neovim"
configuration (`<F5>`). Then make the first Neovim run the code.

### Platform differences

| | x86_64-linux | aarch64-linux | aarch64-darwin |
| --- | :-: | :-: | :-: |
| `default` and `full` packages | ✅ | ✅ | ✅ |
| Docker image (`dockerImage`) | ✅ | ✅ | — |
| C / C++ and Assembly debugger | gdb (rr installed too) | gdb (rr installed too) | lldb |
| Bash, Go, Python, Rust and Zig debuggers | ✅ | ✅ | ✅ |
| Debuggers tested in CI | all | all | Bash and Python\* |

\*macOS lets a debugger take control of a program only after a user
approves it, which can't happen inside a Nix build. CI skips the debuggers
for compiled languages (Assembly, C / C++, Go, Rust and Zig) on macOS. They are
installed and configured, but not tested.

### Choosing languages

The flake provides two ready-made packages:

- `packages.<system>.default`: Lua, Nix and Bash
- `packages.<system>.full`: every language, every debugger and every
  Treesitter grammar (this is also what the Docker image ships)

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
  every language's `debug.enable`. Set it to `false` to drop all debuggers;
  a language's own `debug.enable` still wins, so you can turn debugging back
  on for just one. With no debuggers enabled, the DAP plugins are excluded.
- `language_support.allGrammars` (default `false`) installs every Treesitter
  grammar instead of just the base set plus the enabled languages' grammars.
- `language_support.nix.nixd.nixosConfiguration` and
  `language_support.nix.nixd.homeConfiguration` name the flake outputs nixd
  should read NixOS / home-manager options from, e.g. `"my-laptop"` and
  `"me@my-laptop"`.

To bring the whole configuration into your own nixvim, home-manager or NixOS
setup, import `nixvimModules.default`. The flake's package overlays are not
applied for you in that case.

## Plugins

- [blink.cmp](https://github.com/Saghen/blink.cmp) - Code completion
- [conform](https://github.com/stevearc/conform.nvim) - Formatter plugin
- [fugitive](https://github.com/tpope/vim-fugitive) - Git wrapper
- [gitsigns](https://github.com/lewis6991/gitsigns.nvim) - Git integration for buffers
- [harpoon](https://github.com/ThePrimeagen/harpoon) - Fast file/buffer switching
- [lualine](https://github.com/nvim-lualine/lualine.nvim) - Statusline
- [luasnip](https://github.com/L3MON4D3/LuaSnip) - Snippet engine
- [noice](https://github.com/folke/noice.nvim) - Experimental messaging, cmdline, and popupmenu UI
- [nvim-dap-go](https://github.com/leoluz/nvim-dap-go) - go configuration extension for DAP (Go)
- [nvim-dap-python](https://github.com/mfussenegger/nvim-dap-python) - python configuration extension for DAP (Python)
- [nvim-dap-ui](https://github.com/rcarriga/nvim-dap-ui) - nvim-dap UI
- [nvim-dap-virtual-text](https://github.com/theHamsta/nvim-dap-virtual-text) - debugger virtual text
- [nvim-dap](https://github.com/mfussenegger/nvim-dap) - Debug adapter protocol client
- [nvim-lint](https://github.com/mfussenegger/nvim-lint) - Async linter plugin
- [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig) - Language Server Protocol config tool
- [nvim-notify](https://github.com/rcarriga/nvim-notify) - Notification manager
- [nvim-tree](https://github.com/nvim-tree/nvim-tree.lua) - File explorer sidebar
- [nvim-ufo](https://github.com/kevinhwang91/nvim-ufo) - Ultra Fold in Neovim
- [oil](https://github.com/stevearc/oil.nvim) - File explorer
- [one-small-step-for-vimkind](https://github.com/jbyuki/one-small-step-for-vimkind) - Debug adapter for Lua running inside Neovim (Lua)
- [telescope](https://github.com/nvim-telescope/telescope.nvim) - Fuzzyfinder
- [treesitter-textobjects](https://github.com/nvim-treesitter/nvim-treesitter-textobjects) - Syntax aware text-objects
- [treesitter](https://github.com/nvim-treesitter/nvim-treesitter?tab=readme-ov-file) - Parsing system interface
- [rustaceanvim](https://github.com/mrcjkb/rustaceanvim) - Rust tooling and rust-analyzer management (Rust)
- [typescript-tools-nvim](https://github.com/pmizio/typescript-tools.nvim) - lua Typescript LS replacement (Web)
- [undotree](https://github.com/mbbill/undotree) - Undo history visualizer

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
