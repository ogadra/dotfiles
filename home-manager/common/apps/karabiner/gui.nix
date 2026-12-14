let
  version = "17.0.0";
in
{
  locks = [ ];
  files = [ ];
  targets.aarch64-darwin = {
    inherit version;
    app = "Karabiner-Elements.app";
    args = [ ];
    failPattern = null;
    format = "pkg";
    url = "https://github.com/pqrs-org/Karabiner-Elements/releases/download/v${version}/Karabiner-Elements-${version}.dmg";
    sha256 = "97730c7d4dc831cf2fb5b5ee534ed19f885b205bf8470bf6b201f932046a53aa";
  };
}
