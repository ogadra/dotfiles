set -eu
kwriteconfig6 --file kwinrc --group Wayland --key InputMethod "@0@"
busctl --user emit /kwinrc org.kde.kconfig.notify ConfigChanged "@1@"
