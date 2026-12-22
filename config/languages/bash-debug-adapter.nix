# The DAP adapter from the VS Code "Bash Debug" extension (rogalmic.bash-debug).
# It drives bashdb for any DAP client, not just VS Code. nixpkgs doesn't package
# it.
{
  lib,
  vscode-utils,
  writeShellScriptBin,
  nodejs,
}:
let
  extension = vscode-utils.extensionFromVscodeMarketplace {
    publisher = "rogalmic";
    name = "bash-debug";
    version = "0.3.9";
    hash = "sha256-f8FUZCvz/PonqQP9RCNbyQLZPnN5Oce0Eezm/hD19Fg=";
  };
in
writeShellScriptBin "bash-debug-adapter" ''
  exec ${lib.getExe nodejs} \
    ${extension}/share/vscode/extensions/${extension.vscodeExtUniqueId}/out/bashDebug.js "$@"
''
