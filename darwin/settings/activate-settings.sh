launchctl asuser "$(id -u -- @user@)" sudo --user=@user@ -- /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
