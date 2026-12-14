/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 0
/usr/bin/pmset sleepnow
/bin/sleep 5
/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 1
