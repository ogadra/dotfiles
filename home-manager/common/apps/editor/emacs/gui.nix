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
    aarch64-darwin = {
      app = "Emacs.app";
      args = [ ];
      failPattern = null;
      package = { pkgs, ... }: pkgs.emacs-macport;
    };
  };
}
