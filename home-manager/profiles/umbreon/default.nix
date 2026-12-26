{ pkgs, ... }:
let
  commonConfigs = [
    ../../common/cli/direnv
    ../../common/cli/git
    ../../common/cli/gh
    ../../common/cli/gnumake
    ../../common/cli/jq
    ../../common/cli/nano
    ../../common/cli/tree
    ../../common/cli/unzip
  ];
in
{
  home.stateVersion = "25.11";
  imports = commonConfigs;

  home.packages = with pkgs; [
    curl
    htop
    rsync
    tmux
    vim
    wget
  ];
}
