let
  version = "1.25.0";
in
{
  locks = [ ];
  files = [ ];
  targets.aarch64-darwin = {
    inherit version;
    app = "Rancher Desktop.app";
    args = [ ];
    failPattern = null;
    format = "dmg";
    url = "https://github.com/rancher-sandbox/rancher-desktop/releases/download/v${version}/Rancher.Desktop-${version}.aarch64.dmg";
    sha256 = "17b93863838fc3860d4adb0fa58a76a283011c3ea8743205b306e23f5282c671";
  };
}
