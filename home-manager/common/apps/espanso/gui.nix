let
  version = "2.4.1";
in
{
  locks = [ "nixpkgs" ];
  files = [ ];
  targets = {
    x86_64-linux = {
      bin = "espanso";
      args = [ "daemon" ];
      failPattern = null;
      package = { pkgs, ... }: pkgs.espanso;
    };
    aarch64-darwin = {
      inherit version;
      app = "Espanso.app";
      args = [ ];
      failPattern = null;
      format = "dmg";
      url = "https://github.com/espanso/espanso/releases/download/v${version}/Espanso-Mac-Universal.dmg";
      sha256 = "e6aee2d9446d7625e57dafc6613add21fc7c9f709ba42f08b5ada844c6f7110a";
    };
  };
}
