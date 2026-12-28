{ lib, pkgs, ... }:
let
  commonConfigs = [
    ../../common/cli/direnv
    ../../common/cli/fish
    ../../common/cli/git
    ../../common/cli/gh
  ];
in
{
  home.stateVersion = "25.11";
  imports = commonConfigs;

  programs.git.signing.key = lib.mkForce "~/.ssh/id_ecdsa.pub";

  home.packages = with pkgs; [
    curl
    htop
    rsync
    tmux
    vim
    wget
  ];
}
