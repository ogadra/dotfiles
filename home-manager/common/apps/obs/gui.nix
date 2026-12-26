{
  locks = [ "nixpkgs" ];
  files = [ ];
  targets.x86_64-linux = {
    bin = "obs";
    args = [ ];
    failPattern = null;
    package = { pkgs, ... }: pkgs.obs-studio;
  };
}
