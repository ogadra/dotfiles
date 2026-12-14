{ pkgs, lib, ... }:
let
  clearCtrlJ = "${pkgs.python3}/bin/python3 ${./clear_ctrl_j.py}";
in
{
  home.activation.clearFirefoxCtrlJSearch = lib.hm.dag.entryAfter [ "writeBoundary" ] clearCtrlJ;
}
