let
  version = "1.9.1";
in
{
  locks = [ ];
  files = [ ];
  targets.aarch64-darwin = {
    inherit version;
    app = "Shottr.app";
    args = [ ];
    failPattern = null;
    format = "dmg";
    url = "https://shottr.cc/dl/Shottr-${version}.dmg";
    sha256 = "0bfd797dbcfec52a5e122b50062ad6b954847fe3b53d676c05ac4361f50ce5b3";
  };
}
