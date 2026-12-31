let
  version = "2.23.3";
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
    sha256 = "0b40e47237b0413e874a80efbf34a4ed82d1a1ca6768d968f7bec1d693ee40a8";
  };
}
