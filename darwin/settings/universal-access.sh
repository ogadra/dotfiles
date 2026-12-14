defaults -currentHost write com.apple.universalaccess reduceMotion -bool true

defaults -currentHost write com.apple.universalaccess reduceTransparency -bool true

# Turns Tahoe's Liquid Glass effect all the way off; takes a reboot
defaults write -g com.apple.SwiftUI.DisableSolarium -bool true
