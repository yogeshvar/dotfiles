.pragma library

// Window class -> glyph in sketchybar-app-font. The first match wins.
var ICONS = [
  [/^kitty/i, "kitty"],
  [/qutebrowser/i, "qute_browser"],
  [/brave/i, "brave_browser"],
  [/firefox/i, "firefox"],
  [/zen/i, "zen_browser"],
  [/chrom/i, "google_chrome"],
  [/telegram/i, "telegram"],
  [/discord|vesktop/i, "discord"],
  [/teams/i, "microsoft_teams"],
  [/slack/i, "slack"],
  [/signal/i, "signal"],
  [/zoom/i, "zoom"],
  [/spotify/i, "spotify"],
  [/obsidian/i, "obsidian"],
  [/obsproject/i, "obsstudio"],
  [/mpv/i, "mpv"],
  [/vlc/i, "vlc"],
  [/claude/i, "claude"],
  [/zed/i, "zed"],
  [/cursor/i, "cursor"],
  [/^code|vscod/i, "code"],
  [/godot/i, "godot"],
  [/blender/i, "blender"],
  [/1password/i, "one_password"],
  [/nautilus|thunar|dolphin/i, "finder"],
  [/settings|control/i, "gear"],
  [/foot|alacritty|ghostty|omarchy|^TUI/i, "terminal"]
]

function glyph(windowClass) {
  for (var i = 0; i < ICONS.length; i++) {
    if (ICONS[i][0].test(windowClass)) return ":" + ICONS[i][1] + ":"
  }
  return ":default:"
}
