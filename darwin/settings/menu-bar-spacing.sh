launchctl asuser "$(id -u -- @user@)" sudo --user=@user@ -- /usr/bin/defaults -currentHost write -globalDomain NSStatusItemSpacing -int 4
launchctl asuser "$(id -u -- @user@)" sudo --user=@user@ -- /usr/bin/defaults -currentHost write -globalDomain NSStatusItemSelectionPadding -int 4
