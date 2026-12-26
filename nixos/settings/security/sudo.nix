{ ... }:
{
  # Asks for the root password rather than the user's on sudo
  security.sudo.extraConfig = builtins.readFile ./sudo-extra.conf;
}
