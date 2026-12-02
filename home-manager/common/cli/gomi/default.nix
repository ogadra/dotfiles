{
  config,
  pkgs,
  ...
}:
let
  # `-G` colorizes on BSD and macOS but drops the group column on GNU and Linux
  directoryCommand =
    if pkgs.stdenv.hostPlatform.isLinux then
      "ls -F -1 -A --color=always"
    else
      "ls -GF -1 -A --color=always";
in
{
  home.packages = [ pkgs.gomi ];

  xdg.configFile."gomi/config.yaml".source = pkgs.replaceVars ./config.yaml {
    inherit (config.home) homeDirectory;
    inherit directoryCommand;
  };
}
