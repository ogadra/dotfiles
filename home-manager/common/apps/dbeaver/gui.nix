let
  version = "26.3.0";
in
{
  locks = [ ];
  files = [ ];
  targets.aarch64-darwin = {
    inherit version;
    app = "DBeaver.app";
    args = [ ];
    failPattern = null;
    format = "dmg";
    url = "https://dbeaver.io/files/${version}/dbeaver-ce-${version}-macos-aarch64.dmg";
    sha256 = "039e17ab96283211c8a649da4612036f305fe51978c84e4f7bf171cc95ec7eda";
  };
}
