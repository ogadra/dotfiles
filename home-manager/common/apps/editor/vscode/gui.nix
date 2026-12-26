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
    aarch64-darwin = {
      app = "Visual Studio Code.app";
      args = [ ];
      failPattern = null;
      package = vscode;
    };
  };
}
