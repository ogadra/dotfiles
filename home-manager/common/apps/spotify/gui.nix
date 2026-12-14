{
  locks = [ "nixpkgs" ];
  files = [ ];
  targets.x86_64-linux = {
    bin = "spotify";
    args = [
      "--no-sandbox"
      "--disable-gpu"
      "--disable-dev-shm-usage"
    ];
    failPattern = null;
    package = { pkgs, ... }: pkgs.spotify;
  };
}
