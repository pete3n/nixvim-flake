# Options that apply to all Languages. Each Language declares its own
# options in its own file (see ./lib.nix mkLanguageOptions).
{ lib, ... }:
let
  inherit (lib) mkOption types;
in
{
  options.language_support = {
    debug.enable = mkOption {
      type = types.bool;
      default = true;
      description = ''
        Default for every Language's debug.enable. Setting a Language's
        debug.enable directly overrides this.
      '';
    };

    allGrammars = mkOption {
      type = types.bool;
      default = false;
      description = ''
        Install every Treesitter grammar instead of only the Base Grammar Set
        plus the grammars of enabled Languages.
      '';
    };

    # Filled in by Language Modules, read by Shared Configuration. Users
    # should not set these.
    activeDebuggers = mkOption {
      type = types.listOf types.str;
      default = [ ];
      internal = true;
      description = "Names of Languages whose debugging is currently enabled.";
    };

    grammars = mkOption {
      type = types.listOf types.package;
      default = [ ];
      internal = true;
      description = "Treesitter grammars contributed by enabled Languages.";
    };
  };
}
