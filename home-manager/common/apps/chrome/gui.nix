let
  chrome = { pkgs, ... }: pkgs.google-chrome;
in
{
  locks = [ "nixpkgs" ];
  files = [ ];
  targets = {
    x86_64-linux = {
      bin = "google-chrome-stable";
      args = [
        "--no-sandbox"
        "--disable-gpu"
        "--disable-dev-shm-usage"
      ];
      failPattern = null;
      package = chrome;
    };
    aarch64-darwin.package = chrome;
  };
}
