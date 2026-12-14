{ pkgs, lib, ... }:
{
  # Linux Firefox binds Ctrl+J to key_search2 (focus search). An empty entry clears it so SKK's C-j can switch to hiragana. Ctrl+L stays the address bar shortcut.
  home.activation.clearFirefoxCtrlJSearch = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        profile=$(${pkgs.python3}/bin/python3 -c '
    import configparser, os, sys
    ini = os.path.expanduser("~/.mozilla/firefox/profiles.ini")
    parser = configparser.RawConfigParser()
    parser.read(ini)
    for section in parser.sections():
        if not parser.has_option(section, "Default") or parser.get(section, "Default") != "1":
            continue
        path = parser.get(section, "Path")
        if parser.get(section, "IsRelative") == "1":
            path = os.path.join(os.path.expanduser("~/.mozilla/firefox"), path)
        print(path)
        sys.exit(0)
    sys.exit("firefox profiles.ini has no default profile")
    ')
        keys="$profile/customKeys.json"
        mkdir -p "$profile"
        if [ ! -f "$keys" ]; then
          printf '%s\n' '{}' > "$keys"
        fi
        tmp=$(mktemp)
        ${pkgs.jq}/bin/jq '.key_search2 = {}' "$keys" > "$tmp"
        mv "$tmp" "$keys"
  '';
}
