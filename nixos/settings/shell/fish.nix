{ ... }:
{
  programs.fish.enable = true;

  programs.fish.interactiveShellInit = builtins.readFile ./interactiveShellInit.fish;
}
