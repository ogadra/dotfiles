{
  locks = [ "nixpkgs-discord" ];
  files = [ ];
  targets = {
    x86_64-linux = {
      bin = "discord";
      args = [
        "--no-sandbox"
        "--disable-gpu"
        "--disable-dev-shm-usage"
      ];
      failPattern = "fatal: Error:";
      package =
        { inputs, ... }:
        (import inputs.nixpkgs-discord {
          system = "x86_64-linux";
          config.allowUnfree = true;
        }).discord;
    };
    aarch64-darwin.version = "0.0.424";
  };
}
