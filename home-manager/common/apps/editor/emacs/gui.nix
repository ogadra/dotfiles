{
  locks = [ "nixpkgs" ];
  files = [ ];
  targets = {
    x86_64-linux = {
      bin = "emacs";
      args = [ ];
      failPattern = null;
      package = { pkgs, ... }: pkgs.emacs-pgtk;
    };
    aarch64-darwin.package = { pkgs, ... }: pkgs.emacs-macport;
  };
}
