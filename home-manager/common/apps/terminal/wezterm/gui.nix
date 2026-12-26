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
        "--config"
        "enable_wayland=false"
        "--config"
        "front_end=\"Software\""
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
      args = [
        "--config"
        "front_end=\"WebGpu\""
        "start"
        "--always-new-process"
        "--"
        "/bin/sleep"
        "3600"
      ];
      failPattern = null;
      package = wezterm;
    };
  };
}
