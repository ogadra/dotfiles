let
  version = "11.11.0";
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
    sha256 = "deebb047acfdddba0a7c2e4e395a2436ef7025ef1ef32bee0307103099844b0d";
  };
}
