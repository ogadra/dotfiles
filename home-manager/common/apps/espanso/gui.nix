{
  locks = [ "nixpkgs" ];
  files = [ ];
  targets = {
    x86_64-linux = {
      bin = "espanso";
      args = [ "daemon" ];
      failPattern = null;
      package = { pkgs, ... }: pkgs.espanso;
    };
    aarch64-darwin.version = "2.4.1";
  };
}
