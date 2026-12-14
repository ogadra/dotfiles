let
  version = "2.23.1";
in
{
  locks = [ ];
  files = [ ];
  targets.aarch64-darwin = {
    inherit version;
    app = "macSKK.app";
    args = [ ];
    failPattern = null;
    format = "pkg";
    url = "https://github.com/mtgto/macSKK/releases/download/${version}/macSKK-${version}.dmg";
    sha256 = "f94ddd4d8d267bee35f7da98407b42430b7382633c51be79a299e931a45a8ade";
  };
}
