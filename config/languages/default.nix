# Language Modules: one file per Language holding all of its tooling.
# See adrs/0001-language-modules-own-their-toolchain.md for why.
{
  imports = [ ./options.nix ] ++ map (name: ./. + "/${name}.nix") (import ./list.nix);
}
