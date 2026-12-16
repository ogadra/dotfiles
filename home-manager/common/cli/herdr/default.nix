{
  pkgs,
  lib,
  config,
  profile,
  ...
}:
let
  nerv = import ../../theme/nerv.nix;

  herdrBin = "${config.programs.herdr.package}/bin/herdr";

  # /proc/stat counts since boot, so CPU is the busy share of a one-second delta; awk is a parameter because the remote host has no Nix store path
  linuxLoad =
    awk:
    (builtins.replaceStrings [ "@awk@" ] (map (import ../../../../lib/coerce-string.nix) [
      (awk)
    ]) (builtins.readFile ./linuxLoad.sh));

  # ps reports decayed per-process averages, so summing them avoids top's multi-second sampling; memory_pressure's free share matches Activity Monitor's pressure gauge
  darwinLoad = builtins.readFile ./darwinLoad.sh;

  # Fed to the remote sh over stdin, so it picks the body by the remote's own OS
  remoteLoad = pkgs.replaceVars ./remote-load.sh {
    inherit darwinLoad;
    linuxLoad = linuxLoad "awk";
  };

  # Rebuilds the active pane's ssh invocation without its remote command; `dest` prints the destination, `exec CMD` runs CMD there
  sshRun = pkgs.writeShellScript "herdr-ssh-run" (
    builtins.replaceStrings [ "@readArgv@" "@openssh@" ] (map (import ../../../../lib/coerce-string.nix)
      [
        (
          if pkgs.stdenv.hostPlatform.isLinux then
            ''mapfile -d "" -t argv </proc/"$pid"/cmdline''
          else
            # macOS has no /proc; ps joins argv with spaces, so arguments that contain spaces split apart
            ''read -r -a argv <<<"$(/bin/ps -p "$pid" -o args=)"''
        )
        (pkgs.openssh)
      ]
    ) (builtins.readFile ./herdr-ssh-run.sh)
  );

  # Herdr strips escape sequences from command entries, so emit plain text; storage reads the home volume because the macOS root is the sealed system snapshot
  loadSegment = pkgs.writeShellScript "herdr-load-segment" (
    builtins.replaceStrings [ "@sshRun@" "@remoteLoad@" "@osLoad@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (sshRun)
        (remoteLoad)
        (if pkgs.stdenv.hostPlatform.isLinux then linuxLoad "${pkgs.gawk}/bin/awk" else darwinLoad)
      ]
    ) (builtins.readFile ./herdr-load-segment.sh)
  );

  # Prints nothing outside ssh, so herdr drops the segment along with its separator
  sshModeSegment = pkgs.writeShellScript "herdr-ssh-mode-segment" (
    builtins.readFile ./herdr-ssh-mode-segment.sh
  );

  # The remote's own name when it answers, else the destination the pane's ssh was given
  hostSegment = pkgs.writeShellScript "herdr-host-segment" (
    builtins.replaceStrings [ "@sshRun@" "@profile@" ] (map (import ../../../../lib/coerce-string.nix) [
      (sshRun)
      (lib.escapeShellArg profile)
    ]) (builtins.readFile ./herdr-host-segment.sh)
  );

  # Publish the session name as a wezterm user var so its keybinds can drive this window's session; OSC 1337 takes a base64 value
  sessionExec = pkgs.writeShellScript "herdr-session-exec" (
    builtins.replaceStrings [ "@coreutils@" "@herdrBin@" ] (map
      (import ../../../../lib/coerce-string.nix)
      [
        (pkgs.coreutils)
        (herdrBin)
      ]
    ) (builtins.readFile ./herdr-session-exec.sh)
  );

  # Herdr's players take no volume flag, so the gain is baked into the file; 0.267 is a linear amplitude factor, about -11.5dB
  quietSound =
    src:
    pkgs.runCommand "quiet-${baseNameOf src}" { nativeBuildInputs = [ pkgs.ffmpeg-headless ]; } (
      builtins.replaceStrings [ "@src@" ] (map (import ../../../../lib/coerce-string.nix) [
        (src)
      ]) (builtins.readFile ./quiet-sound.sh)
    );

in
{
  programs.herdr = {
    enable = true;
    # Patches the nixpkgs build instead of fetching our own release, so nixpkgs bumps carry the patches without a release workflow
    package = pkgs.herdr.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [
        ./patches/sidebar-tabs.patch
        ./patches/copy-mode-emacs.patch
        ./patches/shell-tab-activity.patch
        ./patches/single-client-sound.patch
        ./patches/prompt-input.patch
      ];
      doCheck = true;
      cargoTestFlags = [ "--bins" ];
      checkFlags = [
        "client::shell::tests::sidebar_tabs::"
        "server::git_path::"
        "server::prompt_input::"
        "server::shell_activity::"
      ];
    });
    settings = {
      onboarding = false;

      terminal = {
        # New panes, tabs, and workspaces inherit the source pane's directory
        new_cwd = "follow";
      };

      keys = {
        prefix = "ctrl+q";

        # close_tab takes prefix+w, so the picker shifts one slot
        close_tab = [
          "prefix+w"
          "prefix+shift+x"
        ];
        workspace_picker = "prefix+shift+w";
        rename_tab = "f2";
        rename_workspace = "shift+f2";
        # wezterm reports these chords in kitty form, since a legacy Alt+Tab arrives as an ESC that herdr may read as its own key
        next_workspace = "alt+tab";
        previous_workspace = "alt+shift+tab";
        # Needs patches/sidebar-tabs.patch, upstream accepts only 1..9; one keyboard row per list, and the sidebar shows each key under its row's status icon
        switch_workspace = map (key: "alt+${key}") (lib.stringToCharacters "qwertyuiop");
        switch_tab = map (key: "alt+${key}") (lib.stringToCharacters "asdfghjkl");
        focus_agent = map (key: "alt+${key}") (lib.stringToCharacters "zxcvbnm");

        # prefix+% is what wezterm's split key sends
        split_vertical = [
          "prefix+%"
          "prefix+v"
        ];
        split_horizontal = [
          ''prefix+"''
          "prefix+minus"
        ];
        detach = [
          "prefix+d"
          "prefix+q"
        ];
      };

      ui = {
        copy_on_select = true;
        mouse_scroll_lines = 2;
        # wezterm's new-tab key expects a tab to appear without a name prompt
        prompt_new_tab_name = false;
        # Lists tabs vertically in the sidebar; needs patches/sidebar-tabs.patch, upstream accepts only top and bottom
        tab_bar_position = "sidebar";

        # Needs patches/sidebar-tabs.patch; agent rows take the color of their space
        sidebar.spaces.colors = nerv.spaceTints;
        # Two rows like the patched tab list: the tab's name, then the pane's repo-relative path that the patch reports as $path
        sidebar.agents.rows = [
          [
            "state_icon"
            "tab"
          ]
          [ "$path" ]
        ];

        tab_bar_right = [
          # Separators land only between segments, so literals at both ends close the strip
          {
            type = "text";
            text = " ";
          }
          {
            type = "command";
            command = "${sshModeSegment}";
            # 1 is the shortest interval herdr accepts, in whole seconds
            interval_seconds = 1;
            timeout_seconds = 1;
          }
          {
            type = "command";
            command = "${loadSegment}";
            # Linux samples /proc/stat for a second, so the next poll starts as soon as one finishes
            interval_seconds = 1;
            # A first ssh connection can take up to its 3-second ConnectTimeout on top of the sample
            timeout_seconds = 4;
          }
          {
            type = "command";
            command = "${hostSegment}";
            interval_seconds = 1;
            # Leaves room for the 3-second ConnectTimeout before falling back to the destination name
            timeout_seconds = 4;
          }
          {
            type = "datetime";
            format = "%m.%d %a %H:%M:%S";
          }
          {
            type = "text";
            text = " ";
          }
        ];
        # A slanted line: herdr draws the separator in one color, so a filled glyph reads as a wedge
        tab_bar_right_separator = "  ";

        # Herdr plays these for every detected agent in place of per-agent hooks; mp3 only, and absolute store paths skip config-relative resolution
        sound = {
          # Finished turns; herdr skips it when the agent's tab is active and the terminal has focus
          done_path = "${quietSound ../../sounds/stop.mp3}";
          # Permission prompts and other blocked-on-input states
          request_path = "${quietSound ../../sounds/notification.mp3}";
        };
      };

      theme = {
        # Fall back to the wezterm palette for tokens that are not overridden
        name = "terminal";
        custom = {
          # Focused pane border and focused tab background; wezterm's ANSI yellow is the NERV orange and follows its palette swap
          accent = "yellow";
          # Unfocused pane border, and sidebar rows herdr does not have focus on
          overlay0 = nerv.unfocused.orange;
          panel_bg = nerv.focused.deepBlack;
          sidebar_bg = nerv.focused.deepBlack;
          active_row_bg = nerv.focused.black;
          selection_bg = nerv.focused.dimOrange;
          surface0 = nerv.focused.black;
          surface1 = nerv.focused.dimOrange;
          surface_dim = nerv.focused.deepBlack;
          # Paints the tab bar's right-hand status text, and inactive tab labels with it
          overlay1 = nerv.focused.orange;
          text = nerv.focused.orange;
          subtext0 = nerv.focused.dimOrange;
          mauve = nerv.focused.purple;
          green = nerv.focused.green;
          # NERV has no distinct yellow; wezterm maps yellow onto orange too
          yellow = nerv.focused.orange;
          peach = nerv.focused.orange;
          red = nerv.focused.red;
          blue = nerv.focused.blue;
          teal = nerv.focused.teal;
        };
      };

      advanced = {
        # Herdr caps scrollback by bytes, not lines; this is roughly 50000 lines
        scrollback_limit_bytes = 50000000;
      };
    };
  };

  programs.fish.interactiveShellInit =
    builtins.replaceStrings [ "@herdr-name-tab@" "@sessionExec@" ]
      (map (import ../../../../lib/coerce-string.nix) [
        (../../modules/llm-agent/scripts/herdr-name-tab.sh)
        (sessionExec)
      ])
      (builtins.readFile ./interactiveShellInit.fish);
}
