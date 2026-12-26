let
  version = "26.3.1";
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
    sha256 = "e05a8c547893919976edf3b0db167d7d977befbf9af9a352cdb24ba4721e5552";
  };
}
