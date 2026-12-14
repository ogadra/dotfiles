set -eu
kwriteconfig6 --file kwinrc --group Wayland --key InputMethod "@inputMethodDesktop@"
busctl --user emit /kwinrc org.kde.kconfig.notify ConfigChanged "@dbusArgs@"
