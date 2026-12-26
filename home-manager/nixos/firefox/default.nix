{
  config,
  pkgs,
  lib,
  ...
}:
let
  # Firefox 147+ reads profiles from this directory. Path=default is shared by every host and holds no per-machine profile data.
  firefoxDir = "${config.xdg.configHome}/mozilla/firefox";
  clearCtrlJ = "${pkgs.python3}/bin/python3 ${./clear_ctrl_j.py} ${lib.escapeShellArg firefoxDir}";
in
{
  xdg.configFile."mozilla/firefox/profiles.ini".source = ./profiles.ini;

  home.activation.clearFirefoxCtrlJSearch = lib.hm.dag.entryAfter [ "linkGeneration" ] clearCtrlJ;
}
