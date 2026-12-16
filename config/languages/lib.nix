# Helpers shared by Language Modules. This is plain Nix, not a module.
{ lib, pkgs }:
let
  inherit (lib) mkOption types;
in
{
  /*
    Build the standard options for one Language:
      enable        - turn the whole Language on or off
      debug.enable  - only for Languages that have a Debugger. Defaults to the
                      global language_support.debug.enable, so the global
                      switch sets the default and a per-Language value wins.
  */
  mkLanguageOptions =
    {
      config,
      name,
      defaultEnable ? false,
      hasDebug ? false,
    }:
    {
      enable = mkOption {
        type = types.bool;
        default = defaultEnable;
        example = !defaultEnable;
        description = "Whether to enable ${name} language support (LSP, formatter, linter and grammars).";
      };
    }
    // lib.optionalAttrs hasDebug {
      debug.enable = mkOption {
        type = types.bool;
        default = config.language_support.debug.enable;
        defaultText = lib.literalExpression "config.language_support.debug.enable";
        description = "Whether to enable ${name} debugging. Only applies when ${name} support is enabled.";
      };
    };

  # Treesitter grammars, looked up by name, e.g. `grammars.rust`.
  grammars = pkgs.vimPlugins.nvim-treesitter.builtGrammars;

  /*
    Formatter definitions used by more than one Language. Several Language
    Modules declare these; the values must be identical so the module system
    can merge them, which is why they live here and not in each file.
  */
  prettierFormatters = {
    prettier.command = lib.getExe pkgs.prettier;
    prettierd.command = lib.getExe pkgs.prettierd;
  };

  /*
    DAP adapters used by more than one Language. List-valued fields (like
    `args`) are concatenated when several modules define them, so each
    adapter is a single command string with its arguments baked in.
  */
  dapAdapters = {
    gdb.command = toString (
      pkgs.writeShellScript "gdb-dap" ''
        exec ${lib.getExe pkgs.gdb} -i dap "$@"
      ''
    );
    lldb.command = lib.getExe' pkgs.lldb "lldb-dap";
  };

  # A DAP launch configuration that asks for the program to run.
  mkLaunchConfiguration =
    { adapter, prompt }:
    {
      name = "Launch";
      type = adapter;
      request = "launch";
      program.__raw = ''
        function()
        	return vim.fn.input("${prompt}", vim.fn.getcwd() .. "/", "file")
        end
      '';
      cwd = "\${workspaceFolder}";
      stopOnEntry = false;
    };
}
