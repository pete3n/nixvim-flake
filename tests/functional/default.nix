# Functional Tests: one derivation per Language, built from its Language Spec
# (tests/functional/languages/<name>/spec.nix) and run by ./runner.lua.
#
# Each test builds Neovim with only that Language enabled, copies the
# Language's fixture files into a writable directory, and runs the shared
# runner headless against them.
{
  pkgs,
  lib,
  bare,
  languageNames,
}:
let
  # A Language without a Spec fails evaluation, so adding a Language can't
  # quietly skip its tests.
  specFor =
    name:
    let
      path = ./languages + "/${name}/spec.nix";
    in
    if builtins.pathExists path then
      import path
    else
      throw "Language '${name}' has no Language Spec at tests/functional/languages/${name}/spec.nix";

  mkTest =
    name:
    let
      spec = specFor name;
      nvim = bare.extend { language_support.${name}.enable = true; };

      # testInputs names tools the test needs that the configuration expects
      # the user's own system to provide (e.g. `nix` for the nix linter).
      # A dotted name reaches inside a package set, e.g. "stdenv.cc" for the
      # platform's usual C compiler.
      testInputs = map (input: lib.getAttrFromPath (lib.splitString "." input) pkgs) (
        spec.testInputs or [ ]
      );

      # macOS lets a debugger take control of a program only after someone
      # approves it interactively, which can't happen inside a Nix build:
      # lldb answers "non-interactive debug session, cannot get permission to
      # debug processes". So debuggers for compiled code (specs that set
      # debug.native) are skipped there. The Python and Bash debuggers run
      # the program themselves, need no such permission, and still run on
      # macOS.
      skipDebug = (spec.debug.native or false) && pkgs.stdenv.hostPlatform.isDarwin;

      # Assembly only builds for the CPU it was written for, so a debug
      # section can keep settings for each CPU under perCpu. Use this
      # machine's, and fail evaluation if a spec has none for it.
      cpu = pkgs.stdenv.hostPlatform.parsed.cpu.name;
      debugForCpu =
        debug:
        if !(debug ? perCpu) then
          debug
        else if debug.perCpu ? ${cpu} then
          removeAttrs (debug // debug.perCpu.${cpu}) [ "perCpu" ]
        else
          throw "The ${name} Language Spec has no debug.perCpu.${cpu} settings";

      specForRunner =
        if skipDebug then
          spec // { debug.skipped = "macOS does not allow debugging compiled programs inside a Nix build"; }
        else if spec ? debug then
          spec // { debug = debugForCpu spec.debug; }
        else
          spec;
      specJson = pkgs.writeText "${name}-spec.json" (
        builtins.toJSON (removeAttrs specForRunner [ "testInputs" ])
      );
    in
    pkgs.runCommand "functional-test-${name}"
      {
        nativeBuildInputs = [
          nvim
          pkgs.coreutils
        ]
        ++ testInputs;
        fixtures = ./languages + "/${name}";
      }
      ''
        # Language tools expect a writable home and caches; the build
        # sandbox has neither, so point everything at the build directory.
        export HOME="$TMPDIR/home"
        export XDG_CONFIG_HOME="$HOME/.config"
        export XDG_CACHE_HOME="$HOME/.cache"
        export XDG_DATA_HOME="$HOME/.local/share"
        export XDG_STATE_HOME="$HOME/.local/state"
        export GOCACHE="$XDG_CACHE_HOME/go-build"
        export GOPATH="$HOME/go"
        export GOTOOLCHAIN=local
        export CARGO_HOME="$HOME/.cargo"
        export ZIG_GLOBAL_CACHE_DIR="$XDG_CACHE_HOME/zig"
        export NIX_STATE_DIR="$TMPDIR/nix-state"
        mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME" "$XDG_STATE_HOME"

        # The first Nix command to run in an empty NIX_STATE_DIR creates the
        # store database. Opening each .nix fixture starts a nix-instantiate
        # lint run, and when several of them find the database missing at
        # once they all wait on each other's lock forever. Create it now,
        # before Neovim starts, so the lint runs only ever read it.
        if command -v nix-instantiate >/dev/null; then
          nix-instantiate --parse --expr 1 >/dev/null
        fi

        cp -r "$fixtures" work
        chmod -R u+w work
        cd work

        export NIXVIM_TEST_SPEC=${specJson}
        # A hard upper bound so a stuck language server fails the test
        # instead of hanging CI.
        export NIXVIM_TEST_RUNNER=${./runner.lua}
        timeout 900 nvim --headless -c "luafile ${./guard.lua}"

        touch "$out"
      '';

  tests = lib.genAttrs languageNames mkTest;
in
tests
// {
  # Everything at once: `nix build .#functionalTests.<system>.all --keep-going`
  all = pkgs.linkFarm "functional-tests-all" (
    lib.mapAttrsToList (name: test: {
      inherit name;
      path = test;
    }) tests
  );
}
