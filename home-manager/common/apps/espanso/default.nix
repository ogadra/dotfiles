{
  config,
  lib,
  pkgs,
  ...
}:
let
  gui = import ./gui.nix;
  version = gui.targets.aarch64-darwin.version;
  dmgUrl = "https://github.com/espanso/espanso/releases/download/v${version}/Espanso-Mac-Universal.dmg";
  dmgSha256 = "e6aee2d9446d7625e57dafc6613add21fc7c9f709ba42f08b5ada844c6f7110a";

  yaml = pkgs.formats.yaml { };

  # Disable the search bar popup so its shortcut stays free for the app launcher; accepts a key combo like "ALT+SPACE" or "off"
  configs.default.search_shortcut = "off";

  matches.base.matches = [
    {
      trigger = ";c";
      replace = "continue";
    }
    {
      trigger = ";d";
      replace = "<details>\n</details>";
    }
    {
      trigger = ":+1:";
      replace = "👍";
    }
    {
      trigger = ":-1:";
      replace = "👎";
    }
    {
      trigger = ":bangbang:";
      replace = "‼️";
    }
    {
      trigger = ":birthday:";
      replace = "🎂";
    }
    {
      trigger = ":boom:";
      replace = "💥";
    }
    {
      trigger = ":bow:";
      replace = "🙇";
    }
    {
      trigger = ":car:";
      replace = "🚗";
    }
    {
      trigger = ":confetti_ball:";
      replace = "🎊";
    }
    {
      trigger = ":cry:";
      replace = "😢";
    }
    {
      trigger = ":dotted_line_face:";
      replace = "🫥";
    }
    {
      trigger = ":eye:";
      replace = "👁️";
    }
    {
      trigger = ":eyes:";
      replace = "👀";
    }
    {
      trigger = ":fire:";
      replace = "🔥";
    }
    {
      trigger = ":first:";
      replace = "このわたしがッ！最初のコミットを手にしたぞッ！";
    }
    {
      trigger = ":interrobang:";
      replace = "⁉️";
    }
    {
      trigger = ":memo:";
      replace = "📝";
    }
    {
      trigger = ":muscle:";
      replace = "💪";
    }
    {
      trigger = ":ng:";
      replace = "🆖";
    }
    {
      trigger = ":o:";
      replace = "⭕";
    }
    {
      trigger = ":ok:";
      replace = "🆗";
    }
    {
      trigger = ":pie:";
      replace = "🥧";
    }
    {
      trigger = ":pray:";
      replace = "🙏";
    }
    {
      trigger = ":smile:";
      replace = "😄";
    }
    {
      trigger = ":sob:";
      replace = "😭";
    }
    {
      trigger = ":sweat:";
      replace = "😓";
    }
    {
      trigger = ":sweat_smile:";
      replace = "😅";
    }
    {
      trigger = ":tada:";
      replace = "🎉";
    }
    {
      trigger = ":thinking_face:";
      replace = "🤔";
    }
    {
      trigger = ":up:";
      replace = "🆙";
    }
    {
      trigger = ":x:";
      replace = "❌";
    }
    {
      trigger = "cosnt";
      replace = "const";
    }
  ];
in
lib.mkMerge [
  (lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    services.espanso = {
      enable = true;
      package = gui.targets.x86_64-linux.package { inherit pkgs; };

      # KDE Plasma 6 hosts run Wayland only, so skip building the X11 variant
      x11Support = false;

      inherit configs matches;
    };
  })
  (lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux) {
    xdg.configFile =
      lib.mapAttrs' (name: value: {
        name = "espanso/config/${name}.yml";
        value.source = yaml.generate "${name}.yml" value;
      }) configs
      // lib.mapAttrs' (name: value: {
        name = "espanso/match/${name}.yml";
        value.source = yaml.generate "${name}.yml" value;
      }) matches;

    home.activation.installEspanso = lib.hm.dag.entryAfter [ "writeBoundary" ] (
      builtins.replaceStrings [ "@stateHome@" "@version@" "@dmgUrl@" "@dmgSha256@" ] (map
        (import ../../../../lib/coerce-string.nix)
        [
          (config.xdg.stateHome)
          (version)
          (dmgUrl)
          (dmgSha256)
        ]
      ) (builtins.readFile ./installEspanso.sh)
    );

    home.activation.registerEspanso = lib.hm.dag.entryAfter [ "installEspanso" ] (
      builtins.readFile ./registerEspanso.sh
    );
  })
]
