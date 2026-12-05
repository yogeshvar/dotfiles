#!/usr/bin/env bash
#
# launchd/install.sh — background jobs for the Obsidian second brain. Safe to re-run.
#
#   com.user.vault-daily   21:00, at login, and an hourly "is it due?" check
#                          chats + money + sync once a day; catches up after sleep or shutdown
#   com.user.vault-sync    every hour      commit + push the vault (Finance/ encrypted)
#
#   launchd/install.sh            install / update both
#   launchd/install.sh remove     unload and delete them
# Logs: ~/.cache/<job>/log

set -euo pipefail
AGENTS="$HOME/Library/LaunchAgents"
BIN="$HOME/dotfiles/bin"
JOBS=(vault-daily vault-sync)
OLD=(chat-notes finance-notes brain-daily)   # earlier job names; unloaded and removed on install
PATHS="/opt/homebrew/bin:$HOME/.local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

unload() { launchctl bootout "gui/$(id -u)" "$AGENTS/com.user.$1.plist" 2>/dev/null || true; }

if [[ "${1:-}" == "remove" ]]; then
  for j in "${JOBS[@]}"; do unload "$j"; rm -f "$AGENTS/com.user.$j.plist"; echo "removed com.user.$j"; done
  exit 0
fi

mkdir -p "$AGENTS"
for j in "${OLD[@]}"; do unload "$j"; rm -f "$AGENTS/com.user.$j.plist"; done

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

# The vault is in ~/Documents, which macOS only lets some programs read from the background.
# bash and git started by launchd are refused ("Operation not permitted"); started from
# Homebrew's python they're allowed, so both jobs run as python (or python's children).
PY=/opt/homebrew/bin/python3

# 21:00 daily (launchd runs it at wake if the Mac slept through 21:00), at login (in case
# it was off), and hourly; vault-daily itself decides whether a run is due.
write_plist vault-daily "<string>$PY</string><string>$BIN/vault-daily</string>" \
  "  <key>StartCalendarInterval</key><dict><key>Hour</key><integer>21</integer><key>Minute</key><integer>0</integer></dict>
  <key>StartInterval</key><integer>3600</integer>
  <key>RunAtLoad</key><true/>"

write_plist vault-sync "<string>$PY</string><string>-c</string><string>import subprocess, sys; sys.exit(subprocess.call(['$BIN/vault-sync']))</string>" \
  "  <key>StartInterval</key><integer>3600</integer>"

for j in "${JOBS[@]}"; do
  plutil -lint -s "$AGENTS/com.user.$j.plist"
  unload "$j"
  launchctl bootstrap "gui/$(id -u)" "$AGENTS/com.user.$j.plist"
  echo "loaded com.user.$j"
done
