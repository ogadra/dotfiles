{ ... }:
{
  programs.fish.interactiveShellInit = builtins.readFile ./theme.fish;
}
