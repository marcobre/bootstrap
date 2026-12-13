#!/bin/bash
# shellcheck disable=SC1091

#==================================
# Source utilities
#==================================
. "$HOME/.dotfiles/scripts/utils/utils.sh"
. "$HOME/.dotfiles/scripts/utils/utils_macos.sh"

#==================================
# Print Section Title
#==================================
print_section "Applying MacOS Defaults"

#==================================
# Pre-Warm
#==================================
# Close any open System Preferences panes, to prevent them from overriding
osascript -e 'tell application "System Preferences" to quit'

# Become root
sudo -v

# Keep-alive: update existing `sudo` time stamp until `.macos` has finished
while true; do
  sudo -n true
  sleep 60
  kill -0 "$$" || exit
done 2>/dev/null &

#==================================
# Dock
#==================================
print_title "Dock Settings"

ask_for_confirmation "'Would you like to add Dock shortcuts?"
printf "\n"

if answer_is_yes; then
  print_success "Adding shortcuts to dock"
#  defaults delete com.apple.dock persistent-apps &> /dev/null
  dockutil --add "/Applications/Brave Browser.app" &>/dev/null
  dockutil --add "/Applications/WhatsApp.app" &>/dev/null
  dockutil --add "/Applications/Telegram Desktop.app" &>/dev/null
  dockutil --add "/Applications/Discord.app" &>/dev/null
  dockutil --add "/Applications/Slack.app" &>/dev/null
  dockutil --add "/Applications/Ghostty.app" &>/dev/null
  dockutil --add "/Applications/Visual Studio Code.app" &>/dev/null
  dockutil --add "/Applications/Spotify.app" &>/dev/null
fi

execute "defaults write com.apple.dock orientation left" "Set dock position"
execute "defaults write com.apple.dock show-recents -bool FALSE" "Hide recents on dock"
execute "defaults write com.apple.dock minimize-to-application -bool FALSE" "Disable minimize"

#==================================
# General UI / UX
#==================================
print_title "UI / UX Settings"
# echo -e 'Write Your Computer and Host Name'
# read compname

# Set computer name (as done via System Preferences → Sharing)
# sudo scutil --set ComputerName $compname
# sudo scutil --set HostName $compname
# sudo scutil --set LocalHostName $compname
# sudo defaults write /Library/Preferences/SystemConfiguration/com.apple.smb.server NetBIOSName -string $compname

# set the wallpaper
execute "osascript -e 'tell application \"System Events\" to tell every desktop to set picture to \"$HOME/.dotfiles/assets/wallpaper/greenhouse.png\"'" "Set wallpaper"

# Disable the sound effects on boot
execute "sudo nvram SystemAudioVolume=' '" "Disable sound on boot"

# Set sidebar icon size to medium
execute "defaults write NSGlobalDomain NSTableViewDefaultSizeMode -int 2" "Set sidebar icon size"

# Always show scrollbars
# Possible values: `WhenScrolling`, `Automatic` and `Always`
execute "defaults write NSGlobalDomain AppleShowScrollBars -string 'WhenScrolling'" "Set scrollbar display"

## Font Smoothing
execute "defaults write -g CGFontRenderingFontSmoothingDisabled -bool NO" "Set CG font smoothing"
execute "defaults -currentHost write -globalDomain AppleFontSmoothing -int 2" "Set Apple font smoothing"

#==================================
# Finder
#==================================
print_title "Finder Settings"

# Show path bar
execute "defaults write com.apple.finder ShowPathbar -bool true" "Show path bar"

# Keep folders on top when sorting by name
execute "defaults write com.apple.finder _FXSortFoldersFirst -bool true" "Keep folders on top"

# When performing a search, search the current folder by default
execute "defaults write com.apple.finder FXDefaultSearchScope -string 'SCcf'" "Search current folder by default"

# Disable the warning when changing a file extension
execute "defaults write com.apple.finder FXEnableExtensionChangeWarning -bool false" "Disable file extension change warning"

# Avoid creating .DS_Store files on network or USB volumes
execute "defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true" "Prevent creaing .DS_Store on network"
execute "defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true" "Prevent creaing .DS_Store on USB"

# Show hidden files by default
execute "defaults write com.apple.finder AppleShowAllFiles -bool true" "Always show hidden files"

# Save screenshots to the desktop
execute "defaults write com.apple.screencapture location -string '$HOME/Desktop'" "Save screenshots to Desktop"

# Save screenshots in PNG format (other options: BMP, GIF, JPG, PDF, TIFF)
execute "defaults write com.apple.screencapture type -string 'png'" "Save screenshots as PNG"

# Reserve Cmd+Shift+digits for AeroSpace. Keep only selection to file (Ctrl+Cmd+P).
setup_screenshot_shortcuts() {
  local disabled='<dict><key>enabled</key><false/></dict>'
  local activate=/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings

  # macOS 27 also registers Cmd+Shift+6 and Cmd+Option+Shift+4.
  local -a extra=()
  if (( $(sw_vers -productVersion | cut -d. -f1) >= 27 )); then
    extra=(261 "$disabled" 262 "$disabled")
  fi

  # Full screen (28/29), selection (30/31), Touch Bar (181/182), toolbar (184/185).
  # Parameters: ASCII p, virtual key P, Control | Command. Merge only these IDs.
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add \
    28 "$disabled" 29 "$disabled" 31 "$disabled" \
    181 "$disabled" 182 "$disabled" 184 "$disabled" 185 "$disabled" "${extra[@]}" \
    30 '<dict><key>enabled</key><true/><key>value</key><dict>
        <key>type</key><string>standard</string><key>parameters</key><array>
        <integer>112</integer><integer>35</integer><integer>1310720</integer>
        </array></dict></dict>' || return 1

  if [[ -x "$activate" ]]; then
    "$activate" -u
  fi
}
execute "setup_screenshot_shortcuts" "Capture selection with Ctrl+Cmd+P; free Cmd+Shift+digits for AeroSpace"

#==================================
# Security
#==================================
print_title "Security Settings"

# Enable Firewall
execute "sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate on" "Enable Firewall"

#==================================
# Kill Apps
#==================================
for app in "Activity Monitor" \
  "Address Book" \
  "Calendar" \
  "cfprefsd" \
  "Contacts" \
  "Dock" \
  "Finder" \
  "Mail" \
  "Messages" \
  "Photos" \
  "Safari" \
  "Spectacle" \
  "SystemUIServer"; do
  killall "${app}" &>/dev/null
done
print_result $? "Killing Apps"

