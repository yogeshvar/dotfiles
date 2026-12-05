#!/usr/bin/env bash
# macos/defaults.sh — keyboard-first, low-animation macOS settings.
# Safe to re-run. Some changes need a log out / reboot to fully apply.
set -u

say() { printf '\033[1;35m==>\033[0m %s\n' "$*"; }
w()   { defaults write "$@" || printf '  (skipped: defaults write %s)\n' "$*"; }

say "Keyboard: fast repeat, no accent popup, Tab through every control"
w -g KeyRepeat -int 2                 # fastest the UI allows is 2 (30ms)
w -g InitialKeyRepeat -int 15         # delay before repeat starts (225ms)
w -g ApplePressAndHoldEnabled -bool false   # hold j in nvim = repeat, not é-picker
w -g AppleKeyboardUIMode -int 2       # Tab moves focus to every button in dialogs
w -g NSAutomaticSpellingCorrectionEnabled -bool false
w -g NSAutomaticCapitalizationEnabled -bool false
w -g NSAutomaticPeriodSubstitutionEnabled -bool false
w -g NSAutomaticQuoteSubstitutionEnabled -bool false
w -g NSAutomaticDashSubstitutionEnabled -bool false
w -g NSAutomaticInlinePredictionEnabled -bool false

say "Speed: kill window/menu animations"
w -g NSAutomaticWindowAnimationsEnabled -bool false
w -g NSWindowResizeTime -float 0.001
w -g NSScrollAnimationEnabled -bool false
w -g QLPanelAnimationDuration -float 0
w -g NSWindowShouldDragOnGesture -bool true   # ctrl+cmd + drag moves any window
# macOS 27 stores this as an integer on com.apple.Accessibility (0 = off).
w com.apple.Accessibility ReduceMotionEnabled -int 1

say "Menu bar: auto-hide the native one (sketchybar replaces it)"
w -g _HIHideMenuBar -bool true

say "Dock: hidden, instant, no recents, don't reorder Spaces"
w com.apple.dock autohide -bool true
w com.apple.dock autohide-delay -float 0
w com.apple.dock autohide-time-modifier -float 0
w com.apple.dock show-recents -bool false
w com.apple.dock mru-spaces -bool false
w com.apple.dock launchanim -bool false
w com.apple.dock expose-animation-duration -float 0.1
w com.apple.dock expose-group-apps -bool true        # AeroSpace: Mission Control groups by app
w com.apple.dock mineffect -string scale
w com.apple.spaces spans-displays -bool false        # AeroSpace: "Displays have separate Spaces" on

say "Desktop: hide icons so the wallpaper stays clear"
w com.apple.finder CreateDesktop -bool false

say "Finder: show everything, list view, path bar, no .DS_Store on shares"
w com.apple.finder AppleShowAllFiles -bool true
w -g AppleShowAllExtensions -bool true
w com.apple.finder ShowPathbar -bool true
w com.apple.finder ShowStatusBar -bool true
w com.apple.finder FXPreferredViewStyle -string Nlsv
w com.apple.finder FXDefaultSearchScope -string SCcf   # search current folder
w com.apple.finder FXEnableExtensionChangeWarning -bool false
w com.apple.finder _FXSortFoldersFirst -bool true
w com.apple.finder DisableAllAnimations -bool true
w com.apple.desktopservices DSDontWriteNetworkStores -bool true
w com.apple.desktopservices DSDontWriteUSBStores -bool true

say "Screenshots: ~/Pictures/Screenshots, png, no shadow"
mkdir -p "$HOME/Pictures/Screenshots"
w com.apple.screencapture location -string "$HOME/Pictures/Screenshots"
w com.apple.screencapture type -string png
w com.apple.screencapture disable-shadow -bool true

say "Free cmd+space for Raycast (disable Spotlight's shortcut)"
w com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 64 \
  "<dict><key>enabled</key><false/><key>value</key><dict><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>1048576</integer></array><key>type</key><string>standard</string></dict></dict>"
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u 2>/dev/null || true

say "Caps Lock -> Control (now, and at every login)"
here="$(cd "$(dirname "$0")" && pwd)"
plist="$HOME/Library/LaunchAgents/com.user.capslock-to-control.plist"
mkdir -p "$HOME/Library/LaunchAgents"
cp "$here/com.user.capslock-to-control.plist" "$plist"
launchctl bootout "gui/$(id -u)" "$plist" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$plist"

say "Restarting Dock, Finder, SystemUIServer"
killall Dock Finder SystemUIServer 2>/dev/null || true

# Purple accent + highlight to match the Dracula rice (apps pick it up when restarted)
defaults write -g AppleAccentColor -int 5
defaults write -g AppleHighlightColor -string "0.968627 0.831373 1.000000 Purple"

# Dracula mouse pointer: purple outline, dark fill (applies after logging out and in).
# defaults can't write numbers inside a dict, so round-trip the domain through Python.
tmp=$(mktemp) && defaults export com.apple.universalaccess "$tmp" && /usr/bin/python3 - "$tmp" <<'PY' && defaults import com.apple.universalaccess "$tmp"; rm -f "$tmp"
import plistlib, sys
p = sys.argv[1]; d = plistlib.load(open(p, "rb"))
d["cursorIsCustomized"] = True
d["cursorOutline"] = {"red": 0.741, "green": 0.576, "blue": 0.976, "alpha": 1.0}
d["cursorFill"] = {"red": 0.157, "green": 0.165, "blue": 0.212, "alpha": 1.0}
plistlib.dump(d, open(p, "wb"))
PY

cat <<'MSG'

Done. Still manual:
  • Log out and back in for key-repeat, the pointer, and Reduce Motion to take full effect.
  • Reduce Motion is com.apple.Accessibility ReduceMotionEnabled (1 = on).
  • Desktop icons are hidden. Show them again with: defaults write com.apple.finder CreateDesktop -bool true && killall Finder
  • Battery-life power profile (pmset): sudo ~/dotfiles/bin/mac-power apply
MSG
