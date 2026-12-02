#!/usr/bin/env bash
#
# launchd/install.sh — background jobs for the Obsidian second brain. Safe to re-run.
#
#   com.user.chat-notes     every 30 min   summarize finished Claude/Grok chats into the vault
#   com.user.vault-sync     every 15 min   commit + push the vault (Finance/ encrypted)
#   com.user.finance-notes  08:00 daily, and when a statement lands
#                                          rebuild the finance data, then the Finance notes
#
#   launchd/install.sh            install / update all three
#   launchd/install.sh remove     unload and delete them
# Logs: ~/.cache/<job>/log

set -euo pipefail
AGENTS="$HOME/Library/LaunchAgents"
BIN="$HOME/dotfiles/bin"
FIN="$HOME/Work/Personal/finance"
JOBS=(chat-notes vault-sync finance-notes)
PATHS="/opt/homebrew/bin:$HOME/.local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

unload() { launchctl bootout "gui/$(id -u)" "$AGENTS/com.user.$1.plist" 2>/dev/null || true; }

if [[ "${1:-}" == "remove" ]]; then
  for j in "${JOBS[@]}"; do unload "$j"; rm -f "$AGENTS/com.user.$j.plist"; echo "removed com.user.$j"; done
  exit 0
fi

mkdir -p "$AGENTS"

# write_plist <job> <program-arguments xml> <schedule xml>
write_plist() {
  mkdir -p "$HOME/.cache/$1"
  cat > "$AGENTS/com.user.$1.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.user.$1</string>
  <key>ProgramArguments</key>
  <array>$2</array>
$3
  <key>EnvironmentVariables</key>
  <dict><key>PATH</key><string>$PATHS</string></dict>
  <key>ProcessType</key><string>Background</string>
  <key>LowPriorityIO</key><true/>
  <key>Nice</key><integer>10</integer>
  <key>StandardOutPath</key><string>$HOME/.cache/$1/log</string>
  <key>StandardErrorPath</key><string>$HOME/.cache/$1/log</string>
</dict>
</plist>
EOF
}

write_plist chat-notes "<string>$BIN/chat-notes</string>" \
  "  <key>StartInterval</key><integer>1800</integer>"

# The vault is in ~/Documents, which macOS only lets some programs read from the background.
# bash and git started by launchd are refused ("Operation not permitted"); started from
# Homebrew's python they're allowed, so vault-sync runs as python's child.
write_plist vault-sync "<string>/opt/homebrew/bin/python3</string><string>-c</string><string>import subprocess, sys; sys.exit(subprocess.call(['$BIN/vault-sync']))</string>" \
  "  <key>StartInterval</key><integer>900</integer>"

watch=""
if [[ -d "$FIN/statements" ]]; then
  watch="<string>$FIN/statements</string>"
  for d in "$FIN"/statements/*/; do watch+="<string>${d%/}</string>"; done
fi
write_plist finance-notes \
  "<string>/bin/zsh</string><string>-c</string><string>'$FIN/tools/build.sh' &gt;/dev/null &amp;&amp; '$BIN/finance-notes' --remind</string>" \
  "  <key>StartCalendarInterval</key><dict><key>Hour</key><integer>8</integer><key>Minute</key><integer>0</integer></dict>
  <key>WatchPaths</key><array>$watch</array>
  <key>ThrottleInterval</key><integer>120</integer>"

for j in "${JOBS[@]}"; do
  plutil -lint -s "$AGENTS/com.user.$j.plist"
  unload "$j"
  launchctl bootstrap "gui/$(id -u)" "$AGENTS/com.user.$j.plist"
  echo "loaded com.user.$j"
done
