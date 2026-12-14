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
      ];
      failPattern = null;
      package = wezterm;
    };
    aarch64-darwin.package = wezterm;
  };
}
