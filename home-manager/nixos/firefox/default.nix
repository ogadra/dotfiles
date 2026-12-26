{
  config,
  pkgs,
  lib,
  ...
}:
let
  firefoxDir = "${config.xdg.configHome}/mozilla/firefox";
  clearCtrlJ = "${pkgs.python3}/bin/python3 ${./clear_ctrl_j.py} ${lib.escapeShellArg firefoxDir}";
in
{
  xdg.configFile."mozilla/firefox/profiles.ini".source = ./profiles.ini;

  home.activation.clearFirefoxCtrlJSearch = lib.hm.dag.entryAfter [ "linkGeneration" ] clearCtrlJ;
}
