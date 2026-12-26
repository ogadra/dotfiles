let
  version = "11.12.0";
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
    sha256 = "9df3000ad4e423267c3207f7cee51f4d09b13626d11231ae9578dcb609def26e";
  };
}
