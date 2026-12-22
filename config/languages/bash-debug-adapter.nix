# The DAP adapter from the VS Code "Bash Debug" extension (rogalmic.bash-debug).
# It drives bashdb for any DAP client, not just VS Code. nixpkgs doesn't package
# it.
{
  lib,
  vscode-utils,
  writeShellScriptBin,
  nodejs-slim,
}:
let
  extension = vscode-utils.extensionFromVscodeMarketplace {
    publisher = "rogalmic";
    name = "bash-debug";
    version = "0.3.9";
    hash = "sha256-f8FUZCvz/PonqQP9RCNbyQLZPnN5Oce0Eezm/hD19Fg=";
  };
in
# The plain node runtime is enough: the adapter never runs npm. It is also
# the node bash-language-server uses, so the two share one copy.
writeShellScriptBin "bash-debug-adapter" ''
  exec ${lib.getExe nodejs-slim} \
    ${extension}/share/vscode/extensions/${extension.vscodeExtUniqueId}/out/bashDebug.js "$@"
''
