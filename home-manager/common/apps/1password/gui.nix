let
  passwordGui = { pkgs, ... }: pkgs._1password-gui;
in
{
  locks = [ "nixpkgs" ];
  files = [ ];
  targets = {
    x86_64-linux.package = passwordGui;
    aarch64-darwin.package = passwordGui;
  };
}
