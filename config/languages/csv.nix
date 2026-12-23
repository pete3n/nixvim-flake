# CSV, and its tab- and pipe-separated cousins (TSV, PSV)
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.language_support.csv;
  langLib = import ./lib.nix { inherit lib pkgs; };
in
{
  options.language_support.csv = langLib.mkLanguageOptions {
    inherit config;
    name = "CSV";
    defaultEnable = true;
  };

  # CSV has no useful LSP, formatter or linter. What helps is seeing the
  # columns line up: csvview draws them aligned on screen without changing
  # the file. Turn it on in a buffer with :CsvViewToggle.
  config = lib.mkIf cfg.enable {
    plugins.csvview.enable = true;

    language_support.grammars = with langLib.grammars; [
      csv
      tsv
      psv
    ];
  };
}
