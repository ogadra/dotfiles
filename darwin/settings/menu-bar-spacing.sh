launchctl asuser "$(id -u -- @user@)" sudo --user=@user@ -- /usr/bin/defaults -currentHost write -globalDomain NSStatusItemSpacing -int 6
launchctl asuser "$(id -u -- @user@)" sudo --user=@user@ -- /usr/bin/defaults -currentHost write -globalDomain NSStatusItemSelectionPadding -int 6
