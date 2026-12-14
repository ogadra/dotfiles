let
  passwordGui = { pkgs, ... }: pkgs._1password-gui;
in
{
  locks = [ "nixpkgs" ];
  files = [ ];
  targets = {
    x86_64-linux.package = passwordGui;
    aarch64-darwin = {
      app = "1Password.app";
      args = [ ];
      failPattern = null;
      package = passwordGui;
    };
  };
}
