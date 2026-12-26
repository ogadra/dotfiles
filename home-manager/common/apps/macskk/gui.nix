let
  version = "2.23.2";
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
    sha256 = "1a5273e7b8cf51e465dc0ff8df8dd6ed77487d6eef74ea3264b931d49b4f6eb7";
  };
}
