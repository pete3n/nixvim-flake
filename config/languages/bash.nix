# Bash and POSIX shell (on by default)
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.bash;
  langLib = import ./lib.nix { inherit lib pkgs; };

  bashDebugAdapter = pkgs.callPackage ./bash-debug-adapter.nix { };

  # bashdb without Python.
  bashdb = pkgs.bashdb.overrideAttrs (oldAttrs: {
    buildInputs = lib.filter (input: !(lib.hasPrefix "python3" input.name)) oldAttrs.buildInputs;
  });

  # Adapter configuration for nvim-dap.
  launchScript = {
    name = "Launch file";
    type = "bashdb";
    request = "launch";
    program = "\${file}";
    cwd = "\${workspaceFolder}";
    # Workaround for (nvim-dap issues #1447 and #1506).
    args.__raw = "{}";
    argsString = "";
    # The adapter also crashes without `env`.
    env.__raw = "vim.empty_dict()";
    pathBashdb = lib.getExe bashdb;
    pathBashdbLib = "${bashdb}/share/bashdb";
    pathBash = lib.getExe pkgs.bashInteractive;
    # The adapter talks to bashdb through named pipes (mkfifo, cat) and
    # stops it with pkill when the session ends. macOS has pkill built in;
    # nixpkgs' procps for macOS does not include it.
    pathCat = lib.getExe' pkgs.coreutils "cat";
    pathMkfifo = lib.getExe' pkgs.coreutils "mkfifo";
    pathPkill =
      if pkgs.stdenv.hostPlatform.isDarwin then "/usr/bin/pkill" else lib.getExe' pkgs.procps "pkill";
    # Run the script in a Neovim terminal, so input can be entered into a script.
    terminalKind = "integrated";
  };
in
{
  options.language_support.bash = langLib.mkLanguageOptions {
    inherit config;
    name = "Bash";
    defaultEnable = true;
    hasDebug = true;
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        extraPackages = with pkgs; [
          bash-language-server
          shellcheck
        ];

        lsp.servers.bashls.enable = true;

        plugins.conform-nvim.settings = {
          formatters_by_ft = {
            sh = [ "shfmt" ];
            bash = [ "shfmt" ];
          };
          formatters.shfmt.command = lib.getExe pkgs.shfmt;
        };

        plugins.lint.lintersByFt = {
          sh = [ "shellcheck" ];
          bash = [ "shellcheck" ];
        };

        language_support.grammars = [ langLib.grammars.bash ];
      }

      # bashdb is the debugger; the "Bash Debug" adapter (see
      # bash-debug-adapter.nix) communicates through nvim-dap for bashdb.
      (lib.mkIf cfg.debug.enable {
        language_support.activeDebuggers = [ "bash" ];

        extraPackages = [ bashdb ];

        plugins.dap = {
          adapters.executables.bashdb.command = lib.getExe bashDebugAdapter;
          configurations = {
            sh = [ launchScript ];
            bash = [ launchScript ];
          };
        };
      })
    ]
  );
}
