{ pkgs, lib, ... }:
let
  clearCtrlJ = "${pkgs.python3}/bin/python3 ${./clear-ctrl-j.py}";
in
{
  home.activation.clearFirefoxCtrlJSearch = lib.hm.dag.entryAfter [ "writeBoundary" ] clearCtrlJ;
}
