let
  version = "11.13.0";
in
{
  locks = [ ];
  files = [ ];
  targets.aarch64-darwin = {
    inherit version;
    app = "AltTab.app";
    args = [ ];
    failPattern = null;
    format = "zip";
    url = "https://github.com/lwouis/alt-tab-macos/releases/download/v${version}/AltTab-${version}.zip";
    sha256 = "d15759e22c164b17b0831157093d5d93838c61d23290fb2f21ddca239e225790";
  };
}
