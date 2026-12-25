{
  config,
  lib,
  pkgs,
  ...
}:
let
  darwin = (import ./gui.nix).targets.aarch64-darwin;
  version = darwin.version;
  dmgUrl = darwin.url;
  dmgSha256 = darwin.sha256;
  emacsLikeExcludedApps = [
    "^com\\.microsoft\\.VSCode$"
    "^com\\.github\\.wez\\.wezterm$"
  ];

  unlessEmacsLike = {
    type = "frontmost_application_unless";
    bundle_identifiers = emacsLikeExcludedApps;
  };

  sleepNow = pkgs.writeShellScript "karabiner-sleep-now" (builtins.readFile ./karabiner-sleep-now.sh);

  lockScreen = pkgs.runCommandCC "karabiner-lock-screen" { } (
    builtins.replaceStrings [ "@lock-screen@" ] (map (import ../../../../lib/coerce-string.nix) [
      (./lock-screen.c)
    ]) (builtins.readFile ./lockScreen.sh)
  );

  mkEmacsLike = from: to: {
    type = "basic";
    conditions = [ unlessEmacsLike ];
    from = from;
    to = [ to ];
  };

  karabinerConfig = {
    global = {
      check_for_updates_on_startup = false;
      unsafe_ui = true;
    };
    profiles = [
      {
        name = "Default profile";
        selected = true;
        parameters = {
          delay_milliseconds_before_open_device = 0;
        };
        virtual_hid_keyboard = {
          country_code = 0;
          keyboard_type_v2 = "ansi";
        };

        simple_modifications = [
          {
            from.key_code = "keypad_enter";
            to = [ { key_code = "return_or_enter"; } ];
          }
        ];

        devices = [
          # Apple Internal Keyboard
          {
            identifiers = {
              is_keyboard = true;
              product_id = 638;
              vendor_id = 1452;
            };
            simple_modifications = [
              {
                from.key_code = "caps_lock";
                to = [ { key_code = "left_control"; } ];
              }
              {
                from.key_code = "left_control";
                to = [ { key_code = "caps_lock"; } ];
              }
              {
                from.key_code = "left_command";
                to = [ { key_code = "left_option"; } ];
              }
              {
                from.key_code = "left_option";
                to = [ { key_code = "left_command"; } ];
              }
            ];
          }
          # REALFORCE (Topre): swap command <-> option
          {
            identifiers = {
              is_keyboard = true;
              product_id = 327;
              vendor_id = 2131;
            };
            simple_modifications = [
              {
                from.key_code = "left_command";
                to = [ { key_code = "left_option"; } ];
              }
              {
                from.key_code = "left_option";
                to = [ { key_code = "left_command"; } ];
              }
              {
                from.key_code = "right_command";
                to = [ { key_code = "right_option"; } ];
              }
              {
                from.key_code = "right_option";
                to = [ { key_code = "right_command"; } ];
              }
            ];
          }
          # Default (all other keyboards): swap caps_lock <-> left_control
          {
            identifiers.is_keyboard = true;
            simple_modifications = [
              {
                from.key_code = "caps_lock";
                to = [ { key_code = "left_control"; } ];
              }
              {
                from.key_code = "left_control";
                to = [ { key_code = "caps_lock"; } ];
              }
            ];
          }
        ];

        complex_modifications.rules = [
          {
            description = "Lock the screen with Control+F10";
            manipulators = [
              {
                type = "basic";
                from = {
                  key_code = "f10";
                  modifiers = {
                    mandatory = [ "control" ];
                    optional = [ "caps_lock" ];
                  };
                };
                to = [ { shell_command = "${lockScreen}"; } ];
              }
            ];
          }
          {
            description = "Sleep with Control+F11";
            manipulators = [
              {
                type = "basic";
                from = {
                  key_code = "f11";
                  modifiers = {
                    mandatory = [ "control" ];
                    optional = [ "caps_lock" ];
                  };
                };
                to = [ { shell_command = "${sleepNow}"; } ];
              }
            ];
          }
          {
            description = "Show Asyar clipboard history with Option+Command+V";
            manipulators = [
              {
                type = "basic";
                from = {
                  key_code = "v";
                  modifiers = {
                    mandatory = [
                      "option"
                      "command"
                    ];
                    optional = [ "caps_lock" ];
                  };
                };
                to = [
                  {
                    shell_command = "/usr/bin/open \"asyar://extensions/clipboard-history/show-clipboard\"";
                  }
                ];
              }
            ];
          }
          {
            description = "New Rule for HHKB";
            manipulators = [
              {
                type = "basic";
                from = {
                  key_code = "1";
                  modifiers = {
                    mandatory = [ "right_option" ];
                    optional = [ "caps_lock" ];
                  };
                };
                to = [ { key_code = "f1"; } ];
              }
              {
                type = "basic";
                from = {
                  key_code = "2";
                  modifiers = {
                    mandatory = [ "right_option" ];
                    optional = [ "caps_lock" ];
                  };
                };
                to = [ { key_code = "f2"; } ];
              }
              {
                type = "basic";
                from = {
                  key_code = "3";
                  modifiers = {
                    mandatory = [ "right_option" ];
                    optional = [ "caps_lock" ];
                  };
                };
                to = [ { key_code = "f3"; } ];
              }
              {
                type = "basic";
                from = {
                  key_code = "4";
                  modifiers = {
                    mandatory = [ "right_option" ];
                    optional = [ "caps_lock" ];
                  };
                };
                to = [ { key_code = "f4"; } ];
              }
              {
                type = "basic";
                from = {
                  key_code = "5";
                  modifiers = {
                    mandatory = [ "right_option" ];
                    optional = [ "caps_lock" ];
                  };
                };
                to = [ { key_code = "f5"; } ];
              }
              {
                type = "basic";
                from = {
                  key_code = "tab";
                  modifiers = {
                    mandatory = [ "right_option" ];
                    optional = [ "caps_lock" ];
                  };
                };
                to = [ { key_code = "caps_lock"; } ];
              }
            ];
          }
          {
            description = "Emacs Like key bindings";
            manipulators = [
              (mkEmacsLike {
                key_code = "d";
                modifiers = {
                  mandatory = [ "control" ];
                  optional = [
                    "caps_lock"
                    "option"
                  ];
                };
              } { key_code = "delete_forward"; })
              (mkEmacsLike {
                key_code = "h";
                modifiers = {
                  mandatory = [ "control" ];
                  optional = [
                    "caps_lock"
                    "option"
                  ];
                };
              } { key_code = "delete_or_backspace"; })
              (mkEmacsLike {
                key_code = "m";
                modifiers = {
                  mandatory = [ "control" ];
                  optional = [
                    "caps_lock"
                    "shift"
                    "option"
                  ];
                };
              } { key_code = "return_or_enter"; })
              (mkEmacsLike {
                key_code = "b";
                modifiers = {
                  mandatory = [ "control" ];
                  optional = [
                    "caps_lock"
                    "shift"
                    "option"
                  ];
                };
              } { key_code = "left_arrow"; })
              (mkEmacsLike {
                key_code = "f";
                modifiers.mandatory = [ "control" ];
              } { key_code = "right_arrow"; })
              (mkEmacsLike {
                key_code = "n";
                modifiers = {
                  mandatory = [ "control" ];
                  optional = [
                    "caps_lock"
                    "shift"
                    "option"
                  ];
                };
              } { key_code = "down_arrow"; })
              (mkEmacsLike {
                key_code = "p";
                modifiers = {
                  mandatory = [ "control" ];
                  optional = [
                    "caps_lock"
                    "shift"
                    "option"
                  ];
                };
              } { key_code = "up_arrow"; })
              (mkEmacsLike {
                key_code = "v";
                modifiers = {
                  mandatory = [ "control" ];
                  optional = [
                    "caps_lock"
                    "shift"
                  ];
                };
              } { key_code = "page_down"; })
            ];
          }
        ];
      }
    ];
  };
in
{
  home.file.".config/karabiner/karabiner.json" = {
    text = builtins.toJSON karabinerConfig;
  };

  home.activation.installKarabinerElements = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    builtins.replaceStrings [ "@stateHome@" "@version@" "@dmgUrl@" "@dmgSha256@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (config.xdg.stateHome)
        (version)
        (dmgUrl)
        (dmgSha256)
      ]
    ) (builtins.readFile ./installKarabinerElements.sh)
  );
}
