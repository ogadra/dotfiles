let
  version = "4.4.1";
  build = "20261204.4";
in
{
  locks = [ ];
  files = [ ];
  targets.aarch64-darwin = {
    inherit version;
    app = "Mos.app";
    args = [ ];
    failPattern = null;
    format = "zip";
    url = "https://github.com/Caldis/Mos/releases/download/${version}/Mos.Versions.${version}-${build}.zip";
    sha256 = "afe26832ecc154bf85d7c44e112f6c2baf3d6a42adcea9fed3e2603b0caf6c35";
  };
}
