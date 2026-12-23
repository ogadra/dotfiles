let
  version = "0.0.424";
in
{
  locks = [ "nixpkgs-discord" ];
  files = [ ];
  targets = {
    x86_64-linux = {
      bin = "discord";
      args = [
        "--no-sandbox"
        "--disable-setuid-sandbox"
        "--ozone-platform-hint=x11"
        "--ozone-platform=x11"
        "--disable-gpu"
        "--disable-gpu-sandbox"
        "--use-angle=swiftshader"
        "--enable-unsafe-swiftshader"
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
    aarch64-darwin = {
      inherit version;
      app = "Discord.app";
      args = [ ];
      failPattern = null;
      format = "dmg";
      url = "https://stable.dl2.discordapp.net/distro/app/stable/osx/universal/${version}/Discord.dmg";
      sha256 = "38617824808249eecce6377d6e467936bf695f62662dbcf372e95c930a7b7e4d";
    };
  };
}
