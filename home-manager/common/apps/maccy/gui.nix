let
  version = "2.8.0";
in
{
  locks = [ ];
  files = [ ];
  targets.aarch64-darwin = {
    inherit version;
    app = "Maccy.app";
    args = [ ];
    failPattern = null;
    format = "zip";
    url = "https://github.com/p0deje/Maccy/releases/download/${version}/Maccy.app.zip";
    sha256 = "e684e1ce0c60d7cffd3a2b182dc37bd7e88c29967a64a431a2c71be65b1d27e0";
  };
}
