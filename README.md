# dotfiles

Keyboard-first, terminal-centric macOS: **kitty** (terminal) + **tmux** (sessions) + **AeroSpace** (tiling windows) + **Raycast** (launcher), with sketchybar, borders, nvim (LazyVim) and a set of terminal apps for git, files, mail, music and calendar.

## Minimal reset without Lockshelf

For project environment files and a clean Claude Code setup, use the standalone tools below. The full restore further down also recovers other accounts and application data.

1. Install Python 3 and age. In a private folder outside the repository, run `~/dotfiles/bin/work-env backup work-env.age`. Enter a strong, unique passphrase in Terminal. Save it separately where it will survive the reset.
2. Copy the encrypted archive, `bin/work-env` and `bin/claude-plugins` to approved off-device storage. From that copy, run `./work-env verify work-env.age` on the original Mac. Confirm verification succeeds before erasing. Keep employer files within approved storage.
3. On the new Mac, install Python 3 and age, clone the projects first, then run `./work-env restore work-env.age` from the copied folder. This restores active environment files under `~/Work`, skipping examples and templates. It refuses to overwrite differing files.
4. Install Claude Code and run `./claude-plugins`. This only registers the three marketplaces. Skip the full restore for this setup.

This path leaves out SSH keys, signing identities, vault keys, other credentials, Git history and local code changes. Keep independent backups of anything else you need.

## Fresh Mac

**Before you erase the old Mac,** the desktop widget must say **✓ safe to reset** (or run `mac-status --text`). Also verify remote copies, recovery access, ignored files and cloud uploads independently. The local checks cover the following.
- dotfiles and every personal repo in `~/Work/repos.yaml` are committed and pushed;
- every secret is saved in Lockshelf (`mac-secrets store`, or the widget's Save button);
- the Obsidian vault is synced;
- `mac-backup push` has copied only `~/Work/repos.yaml` to iCloud Drive → Mac Backup. Finance and Unpublished Videos are preserved separately in that folder and managed manually.

On the new Mac:

```sh
xcode-select --install          # gives you git + python3
git clone https://github.com/yogeshvar/dotfiles ~/dotfiles
cd ~/dotfiles && ./restore
```

The items in **Restore my stuff** run in this order:
1. **Secrets from Lockshelf** run through `mac-recover`. Sign in and enter the recovery passphrase in Terminal. Avoid a bare `lockshelf restore` because it would also restore historical Claude state.
2. **Repository list from iCloud** uses `mac-backup pull` to restore only `~/Work/repos.yaml`. Existing local changes are preserved.
3. **Clone my repos:** `mac-repos --clone`. Employer changes are excluded from reset blockers. Employer repos are never cloned; use `sit-clone`. After cloning, `mac-secrets recover-work` restores private Work files.
4. **Obsidian vault:** clone it, then run `git-crypt unlock`.

If an item says *blocked*, run `./restore` again after the one it needs. The checklist ends with the manual steps: permissions, logins, and the App Store apps.

### Or let an agent do it

```sh
xcode-select --install
git clone https://github.com/yogeshvar/dotfiles ~/dotfiles
curl -fsSL https://claude.ai/install.sh | bash
cd ~/dotfiles && claude
```

Paste this prompt:

```
Restore this Mac by following AGENTS.md in this repo. Do every step you can yourself. When a step needs my password, passphrase or a login, open a terminal window for it and wait for me. Never print secret contents. At the end, give me the verification results and the list of manual steps left for me.
```

The agent stops and asks before anything that needs the Lockshelf recovery passphrase, a login, or would overwrite files.

`./restore` is a terminal checklist (stdlib Python only). Tick what you want, and it installs one item at a time with a live log. Flags: `--dry-run` (full UI, nothing installed), `--list`, `-y`. What it offers lives in `restore.catalog.json`; `python3 -m unittest discover -s tests` checks it against the `Brewfile`. Existing config files are moved to `~/.dotfiles-backup/` before linking. Atuin history is local only and comes back empty.

macOS settings (key repeat, no animations, Dock, Finder, Caps Lock → Control, cmd+space freed for Raycast) live in `macos/defaults.sh` — safe to re-run.

## Omarchy PC

The same keys, theme and terminal tools on a PC running [Omarchy](https://omarchy.org) 4 or later. Clone the repo to `~/dotfiles`, then:

```sh
omarchy/setup --dry-run   # print what would change
omarchy/setup             # --apps also installs Telegram, Discord, Steam and the rest
omarchy/setup --undo      # put the previous configs, theme and terminal back
```

Files it replaces are moved to `~/.local/state/dotfiles-omarchy/backup`. It is safe to run again.

| Modifier | On the PC |
|---|---|
| `alt` | Windows and workspaces, with AeroSpace's keys (`omarchy/home/.config/hypr/mac.lua`) |
| `super` | `cmd`. While kitty has focus, its shortcuts win over Omarchy's. `super+1-9` and `super+return` keep Omarchy's meaning |
| `ctrl+a` | tmux |

- Caps Lock is Control, as on the Mac. This replaces Omarchy's `shift+caps` compose key.
- `alt+s` (AeroSpace's accordion) stacks windows full size; `alt+b` goes back to tiles.
- zsh runs inside kitty only. The login shell stays bash, which Omarchy expects.
- Shared configs (tmux, nvim, starship, mpv and others) are links to the Mac's files. `omarchy/home` holds only what has to differ on Linux.
- The top bar is Omarchy's own, dressed like sketchybar: kanji workspaces with app icons, the focused app, a pink `RESIZE` pill, and Omarchy's widgets on floating islands (`omarchy/bar-layout.json`, `omarchy/home/.config/omarchy/bar/modules`). Your settings in `~/.config/omarchy/shell.json` other than the bar stay as they are.
- Inter replaces SF Pro, which Apple licenses for its own platforms only. The terminal font is the same JetBrains Mono.
- Not carried over: Hammerspoon, Raycast, Übersicht, the launchd jobs, and AI agent settings.

## Scripts

Run `bins` to list every script in `bin/` with one line each (`bins vault`, `bins mac` for one group). Names start with their area: `vault-*` second brain, `mac-*` this Mac (status, backup, secrets, repos, power), `sit-*` employer repos, `grok-*`/`agent-*` AI agents. Helpers that keybindings call live in `bin/_internal/`.

## Claude Code

Fresh installs register only mod-claude, hyperframes and lemolab. Run `claude-plugins --check` to check them. The legacy Claude package stays inactive. Project instructions remain with their repositories. Obsidian summaries stay in the vault.

Codex gets a writable copy of `ai/codex.toml` on first use. External agent import is off. Existing configs are preserved. Only the OpenCode service configuration is in the backup list. Other OpenCode preferences and .netrc are optional and skipped.

**Work account:** `claude-sit` runs the same Claude Code on the work login. Sign in once with `claude-sit auth login` (use a private browser window). Its login, settings, history and memory live in `~/.claude-sit`, which starts blank and is not in these dotfiles or in `mac-secrets` backups. Plain `claude` stays on the personal account.

## Secrets (Lockshelf)

[Lockshelf](https://github.com/yogeshvar/lockshelf) is the one place for secrets. It keeps them encrypted on this machine and syncs them through a private GitHub repo. `sec` is an alias for `lockshelf`.

- **What counts as a secret:** `mac-secrets paths`. That's the ITEMS list in `bin/mac-secrets`, plus every `.env` under ~/Work.
- **First machine:** `sec init`, then `mac-secrets store`, which also saves the OpenRouter key from Keychain. Keep the recovery passphrase in a password manager.
- **Day to day:** the widget's Secrets section shows anything not saved or changed since it was saved. **Save** stores it, with no Touch ID needed.
- **After a reset:** the *Secrets from Lockshelf* restore item.

## Layout

[GNU stow](https://www.gnu.org/software/stow/) packages: each top-level folder mirrors `$HOME` and is symlinked into it (`cd ~/dotfiles && stow kitty` links `kitty/.config/kitty` → `~/.config/kitty`). Edit files in either place — they're the same file. `macos/`, `bin/`, `tests/` are not stow packages.

## Keys

Four layers, each with its own modifier, so they never collide:

| Layer | Modifier | What it drives |
|---|---|---|
| AeroSpace | `alt` | windows & workspaces, everywhere |
| kitty | `cmd` | tabs, splits, hints, scrollback |
| tmux | `ctrl-a` (prefix) | sessions, panes, popups — `prefix ?` shows the cheat sheet |
| Raycast | `cmd+space` | launch apps, clipboard history (`cmd+shift+v`) |

**`ctrl+alt+/`** shows your keys on a picture of the keyboard (1–7 switch tools). **Press `8` for "Built"**: a short card of what you actually use (second brain, this Mac, AI agents, watching, work, look), set in `CARDS` in `bin/_internal/keys-gen`. A script that is removed drops off; a new one shows in the footer until you add it. Stays open until `esc`. Everything else: `bins`.

**AeroSpace** (`aerospace/.config/aerospace/aerospace.toml`)

| Key | Action |
|---|---|
| `alt h/j/k/l` | focus window left/down/up/right |
| `alt shift h/j/k/l` | move window |
| `alt ctrl h/j/k/l` · `alt -/=` | resize |
| `alt shift r` then `h/j/k/l` … `esc` | resize mode (tap repeatedly, `e` balances) |
| `alt w` · `alt o` | focus or open the browser (qutebrowser) · Obsidian |
| `alt 1–9` | go to workspace |
| `alt shift 1–9` (or `alt ctrl 1–5`) | send window to workspace and follow |
| `alt tab` · `alt ←/→` | previous workspace · cycle workspaces |
| `alt enter` | new kitty window |
| ``alt ` `` | drop-down kitty (quick-access terminal) |
| `alt f` · `alt shift space` | float toggle · fullscreen |
| `alt r` (`alt /`) · `alt s` (`alt ,`) · `alt b` · `alt e` | rotate split · stack (accordion) · tiles · balance |
| `alt shift q` | close window |
| `alt shift b` | hide/show sketchybar |
| `alt shift ;` then `esc`/`r`/`f`/`b` | service mode: reload config / reset layout / float / balance |

Apps land on fixed workspaces: browsers (Chromium, Chrome, Safari, qutebrowser) → 2, Telegram/Discord/Teams → 3, mpv/IINA → 4 (floating), Obsidian → 5, Steam/Moonlight → 6. Small utility windows (Passwords, Activity Monitor, Calculator, Hammerspoon console, macOS PiP…) float. The mouse follows keyboard focus.

**kitty**: `cmd t/w` tab, `cmd 1–9` go to tab, `cmd enter`/`cmd d` split, `cmd shift e` open a URL by keyboard (hints), `cmd shift p/l/w` copy a path/line/word from the screen, `cmd f` fuzzy-search scrollback, `cmd shift o` last command's output, `cmd ,` edit config, `cmd r` reload. Left Option is Alt; right Option still types special characters.

**tmux** (prefix `ctrl-a`): `|`/`-` split, `ctrl h/j/k/l` move between panes **and nvim splits** (no prefix), `g` lazygit, `y` yazi, `t` scratch shell, `b` btop, `f` switch session, `v` copy mode (vi keys, `y` copies to clipboard). Sessions auto-save and restore after reboot. A new kitty window reopens the session you used last (tmux keeps its name in `~/.cache/tmux/last`); if that one is already open elsewhere, it takes the next most recent free session (`bin/_internal/kitty-tmux`).

**Shell** (zsh, vi mode): `ctrl-r` history search (atuin), `ctrl-t` find file, `alt-c` cd into folder, `ctrl-space` accept suggestion, `Esc v` edit the command in nvim. `cd foo` jumps to any folder you've visited (zoxide). `t` pick/create a tmux session, `y` file manager, `lg` lazygit, `v` nvim, `agenda` calendar, `mail` aerc, `music` spotify_player, `wttr` weather, `help <cmd>` tldr.

**Browser (qutebrowser)**: launch "qutebrowser" from Raycast. Vim keys: `o`/`O` open or search (`yt lofi`, `gh foo`, `tw tarik`), `f` click by hint, `J`/`K` tabs, `H`/`L` back/forward, `i` type into the page, `,m` play the page in mpv, `,p` play it in the overlay, `,c` Twitch chat. Full cheat sheet at the top of `qutebrowser/.qutebrowser/config.py`. Installed with `uv` because the Homebrew cask is disabled.

**Twitch**: `ctrl+alt+t` opens a picker (Hammerspoon) with your favourites and who's live; type any channel name. `⏎` mpv (ad-free) · `⇧⏎` overlay · `⌘⏎` IINA · `⌥⏎` mpv + chat. In a terminal: `tw` (fzf picker), `tw tarik`, `tw -p tarik` (overlay), `tw add <name>`, `tw edit`. Favourites live in `tw/.config/tw/channels`.

**YouTube**: `ctrl+alt+y` opens a picker on **your own Home feed** (your account's recommendations, with thumbnails). Rows at the bottom switch to Subscriptions, Watch later, Liked and History; typing searches; a pasted link plays. `⏎` overlay · `⇧⏎` mpv (ad-free). In a terminal: `yt` (picker), `yt home` / `yt subs` / `yt later` (fzf), `yt <link>`, `yt lofi beats` (search), `yt -m <link>` (mpv). Start times (`t=1m30s`) and playlists carry over. Your login comes from Safari: run `yt cookies` once in kitty, and give Hammerspoon Full Disk Access so it can refresh it by itself. It's kept in `~/.cache/yt/cookies.txt` (private, not in git).

The **overlay** is a see-through picture-in-picture player that floats above everything, on every workspace (`hammerspoon/.hammerspoon/pip.lua`; Twitch plays in `pip.html`, YouTube in `pip-youtube.html`). Übersicht can't do this: its widgets sit on the desktop, under every window. Drag Twitch anywhere, YouTube by its top edge (the rest is YouTube's own player: seek bar, captions, quality). Both play the site's own stream, so ads show there; mpv skips them.

| Key | Overlay |
|---|---|
| `ctrl+alt+p` | expand ↔ shrink back to its corner |
| `ctrl+alt+[` · `]` | less · more opaque (30–100%) |
| `ctrl+alt+o` | next corner |
| `ctrl+alt+m` · `ctrl+alt+x` | mute · close |
| `ctrl+alt+space` · `,` · `.` | YouTube: play/pause · back 10s · forward 10s |
| `ctrl+alt+return` | Twitch swap: overlay → full mpv, or what mpv is playing → overlay |

## Rice

One palette everywhere: **Dracula** (kitty, tmux, nvim, bat, delta, btop, starship, yazi, qutebrowser, sketchybar, Hammerspoon, borders), plus a Japanese touch.

- **Top bar** (sketchybar): transparent "floating islands" — Apple menu, workspaces (kanji 一 … 九, focused one in purple), current app, and one pill per widget. Right side is kept minimal (AdGuard, Wi-Fi icon, volume, battery, clock; no CPU or network speed). Labels and the date are in English.
- **Mode pill**: a pink `RESIZE` (or purple `SERVICE`) pill appears next to the app name while AeroSpace is in that mode, with the keys to use.
- **Now playing**: a pill with artist · title while Apple Music is playing (`bin/_internal/now-playing`); click for ⏮ ⏯ ⏭. The first time, macOS asks to let sketchybar control Music — click OK.
- **AdGuard**: AdGuard's icon with a dot — green when blocking, red when paused, grey when AdGuard is closed. Checked every 10s (60s on battery) with a live DNS lookup of an ad domain (the real effect, not just the app's switch); click opens AdGuard.
- **Windows**: 10px gaps so the wallpaper frames everything; 3px purple→pink gradient border on the focused window (JankyBorders).
- **tmux**: minimal bar — session name, windows numbered in kanji, 待 while the `ctrl-a` prefix waits, 拡 when a pane is zoomed.
- **Wallpaper**: Mt Fuji with a synthwave sun, in four versions that follow the clock: dawn 静かな朝 (05–08), day 静かな昼 (08–17), dusk 静かな夕 (17–20), night 静かな夜 (20–05). `wallpaper/make-wallpaper.py --time all` draws them into `~/Pictures/wallpapers/fuji-<time>.png`; Hammerspoon (`wallpaper.lua`) checks on the hour, at wake and when a screen is plugged in, and only swaps when the version changes. A still picture costs next to no battery (live/video wallpapers are the ones that drain it). Try one from the Hammerspoon console: `wallpaper.apply("dawn")`; `wallpaper.apply()` goes back.
- **macOS**: purple accent and highlight colour, and a Dracula mouse pointer (purple outline) — `macos/defaults.sh`.
- **kitty tabs**: kanji numbers and rounded tabs, like tmux.
- **nvim**: Fuji + 静かな夜 start screen (alpha-nvim) with f/r/g/e/c/q shortcuts.
- **fastfetch**: Dracula system card with a Fuji logo cropped from the wallpaper.
- **Animations**: the workspace highlight eases between kanji; the mode and now-playing pills slide in and out.

**Desktop widgets** (Übersicht, `ubersicht/` stow package): bottom-left `mac-status` (safe to reset, vault sync graph, secrets, restore), bottom-right `agent-status` (plan usage with reset times for Claude personal and work, Grok, and Codex).

For the calendar widget, put the exact calendar name on one line in `~/.config/cal-events/calendar`. This private preference stays on the Mac. Grant Calendar access to Übersicht.

## Battery

`mac-power` wraps macOS's own `pmset`:

- `mac-power` — charge, health (max capacity · cycles), low power mode, the sleep settings, and anything keeping the Mac awake
- `mac-power hogs` — top 10 apps by energy impact right now
- `mac-power drain` — battery lost during each recent sleep (under 1%/hour is normal)
- `sudo mac-power apply` — battery-life profile: low power mode and no Power Nap on battery, sleep after 5 min idle; on the charger everything stays normal. TCP keep-alive stays on so Find My works.
- `sudo mac-power low on|off` · `mac-power awake 90` (stay awake 90 min)

The battery pill turns yellow while low power mode is on; click it for time left, health and the top energy app.

Automatic, on battery (`hammerspoon/.hammerspoon/power.lua`, `sketchybar/.../helpers/power.lua`):

- **Twitch goes light**: `tw` picks 480p and mpv's lighter `battery` profile (`mpv.conf`); the overlay uses 480p. `-q` or `TW_QUALITY` still win.
- **Bar polls less**: AdGuard every 60s instead of 10s, now playing every 20s instead of 5s.
- **Energy hog alert**: an app above 50% CPU for 3 minutes gets a notification with a Quit button (at most once per 30 min per app). Set Hammerspoon's notifications to *Alerts* if you want the button to stay on screen.
- **Sleep / lock**: closing the lid, sleeping or locking the screen stops any Twitch stream (overlay, mpv, streamlink). Sleep also turns Bluetooth off if nothing is connected, and back on at wake (needs `blueutil` and Bluetooth access for Hammerspoon).

## Second brain (Obsidian)

The vault (`~/Documents/Obsidian Vault`, kept in a private GitHub repo) fills itself. Start at `Home.md`.

- **Daily run** (`bin/vault-daily`, 21:00): chats, then money, then git. If the Mac was asleep or off at 21:00, it runs at wake or login and catches up on everything since the last successful run; each step keeps its own stamp, so a failed step is retried on the next hourly check. You get one notification with the result. `vault-daily --status` shows the last runs.
- **Team memory** (`bin/ai-sync`): links the shared `team-memory` skill for Codex and Grok. Open `AI/Team.md` for checkpoints and recent chats. Ask for a handoff before switching agents. Codex notes use completed interactive turns from local rollouts and are excluded from public comic themes.
- **Chats** (`bin/vault-chats`): Claude Code, Codex and Grok chats become notes in `Chats/YYYY/MM/` (chats still active within the last hour wait for the next day), with a summary, what got done, decisions and open threads. Each day's daily note (`Daily/`) lists that day's chats; each project gets a note in `Projects/` with a table of its chats. Scripted `claude -p` runs, scheduled tasks and Grok's research sub-agents are skipped. Secrets, emails and phone numbers are masked before anything is sent to the summarizer (Claude Haiku via `claude -p`: no tools, no MCP, no saved session). Chats in client folders get a high-level, client-safe summary. `vault-chats --dry-run` shows what's next.
- **Money** (`bin/vault-money`): reads your finance repo's data (built from bank statements by its `tools/build.sh`) and writes `Finance/`: Dashboard, Budget, a note per month, Net worth with history, and Subscriptions with the next expected charge. You get a notification 3 days before a renewal, and for any renewal that happened while the Mac was off. Add cash with `spend 12.50 food lunch`; it goes to `Finance/Ledger.md`.
- **Git** (`bin/vault-sync`, after the daily run and every hour): commit, pull --rebase, push. `Finance/` is encrypted with git-crypt, so GitHub only holds encrypted bytes. It refuses to sync if git-crypt isn't set up, and on a conflict it notifies you instead of forcing. Key: `~/.config/vault/git-crypt.key`; keep a copy in your password manager. On a new Mac: clone, then `git-crypt unlock <key>`.
- **`vault`**: the status at a glance: next run, last push, anything unpushed, and a timeline of daily runs (●), pushed commits (↑) and local-only commits (○), with which folders changed. `vault log 14`, `vault run` (daily run now), `vault sync`, `vault open`.
- **Daily comic** (`bin/vault-comic`): every evening after the 21:00 chats step, Claude writes a 3-panel strip for my GitHub profile about that day, from my AI-tool usage (Claude Code sessions, prompts, tokens, late nights, % of the weekly limit; Grok; opencode) and a few vague themes from the day's non-client chat notes, and Gemini draws it through OpenRouter. A privacy gate keeps secrets, client names, money, personal topics and `BLOCK_WORDS` out; only the strip and a usage line are pushed to the profile repo (`PROFILE_REPO`). Quiet days get no strip; after days off only the latest day is drawn. `vault-comic facts [day]` shows what it's allowed to know, `preview` / `redo` / `revert` for a bad day. The OpenRouter key lives in the Keychain (service `openrouter-api-key`) or `$OPENROUTER_API_KEY`.
- **buildme** (`bin/buildme`): spends idle Claude and Grok allowance on a product prototype. Both Groks research ideas, Claude picks one, the Groks build rival versions, Claude chooses, and the other Grok tests it. Builds land in `~/Builds`; nothing is published until `buildme ship`. `buildme status | open | stop | resume`, and `buildme --dry-run` runs it all with fake agents. Needs agent-hub with `hub run --extra-arg`.
- **Private settings**: client folders (`CLIENT_DIRS`, `CLIENT_LABEL`) the finance repo (`FINANCE_DIR`) and the profile repo clone (`PROFILE_REPO`, plus optional `BLOCK_WORDS`) live in `~/.config/second-brain/config`, which is not in this repo. Work-repo shortcuts (`WORK_DIR`, per-repo aliases for `sit-dev`) go in `~/.zshrc.local`.
- **Jobs**: `launchd/install.sh` (re)installs `com.user.vault-daily` and `com.user.vault-sync` (`launchd/install.sh remove` to stop). Both start through Homebrew's Python, because macOS blocks bash and git from reading `~/Documents` in the background. Logs are in `~/.cache/<job>/log`.

## Why AeroSpace, not yabai

On macOS 27 (Golden Gate) stock yabai can't create spaces, and the full feature set needs SIP partly disabled. AeroSpace keeps its own virtual workspaces, needs no SIP changes and only Accessibility permission. The old yabai/skhd configs are in git history (before branch `feat/keyboard-first`) if you ever want them back.
