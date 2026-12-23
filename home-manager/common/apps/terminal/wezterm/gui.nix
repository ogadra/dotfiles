let
  wezterm = { pkgs, ... }: pkgs.wezterm;
in
{
  locks = [ "nixpkgs" ];
  files = [ ];
  targets = {
    x86_64-linux = {
      bin = "wezterm";
      args = [
        "start"
        "--always-new-process"
        "--"
        "/bin/sleep"
        "3600"
      ];
      failPattern = null;
      package = wezterm;
    };
    aarch64-darwin = {
      app = "WezTerm.app";
      args = [ ];
      failPattern = null;
      package = wezterm;
    };
  };
}
