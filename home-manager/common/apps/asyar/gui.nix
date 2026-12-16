let
  asyar = { pkgs, ... }: pkgs.callPackage ./package.nix { };
in
{
  locks = [ "nixpkgs" ];
  files = [
    "home-manager/common/apps/asyar/manifest.json"
    "home-manager/common/apps/asyar/package.nix"
  ];
  targets = {
    x86_64-linux = {
      bin = "asyar";
      args = [ ];
      failPattern = null;
      package = asyar;
    };
    aarch64-darwin = {
      app = "asyar.app";
      args = [ ];
      failPattern = null;
      package = asyar;
    };
  };
}
