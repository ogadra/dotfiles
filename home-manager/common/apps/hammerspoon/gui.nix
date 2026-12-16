let
  version = "1.1.1";
  zipUrl = "https://github.com/Hammerspoon/hammerspoon/releases/download/${version}/Hammerspoon-${version}.zip";
  zipSha256 = "11bb1c90faf5427f37c7bd4fe7eab9774ae43e1d5cb020c5b3088dac32849efa";
in
{
  locks = [ "nixpkgs" ];
  files = [
    "home-manager/common/apps/hammerspoon/package.nix"
    "home-manager/common/apps/hammerspoon/installPhase.sh"
  ];
  targets.aarch64-darwin = {
    app = "Hammerspoon.app";
    args = [ ];
    failPattern = null;
    package = { pkgs, ... }: pkgs.callPackage ./package.nix { inherit version zipUrl zipSha256; };
  };
}
