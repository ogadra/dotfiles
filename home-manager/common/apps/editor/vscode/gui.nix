let
  vscode = { pkgs, ... }: pkgs.vscode;
in
{
  locks = [ "nixpkgs" ];
  files = [ ];
  targets = {
    x86_64-linux = {
      bin = "code";
      args = [
        "--no-sandbox"
        "--disable-gpu"
        "--disable-dev-shm-usage"
        "--wait"
      ];
      failPattern = null;
      package = vscode;
    };
    aarch64-darwin.package = vscode;
  };
}
