# Restore this Mac

You are an AI coding agent (Claude Code, Grok, or another) on a freshly reset Mac. The owner started you with a prompt like "Restore this Mac by following AGENTS.md".

## Starting state

- Xcode Command Line Tools are installed.
- This repo is cloned at `~/dotfiles`.
- You are running in `~/dotfiles`.

Read `README.md` and `restore.catalog.json` first.

## Hard rules

1. Never print, cat, or paste secret contents. That includes Lockshelf values, `.env` files, `~/.ssh`, `~/.aws`, `auth.json`, and tokens. Check a file by checksum or by whether it exists.
2. A command that asks for a passphrase or a login cannot run from your shell or from the `!` prefix. This includes `gh auth login`, `lockshelf join`, and anything that needs a TTY. Open a real terminal for the owner and wait until they say it is done:

   ```sh
   open -na kitty --args /bin/zsh -lc '<cmd>; echo; echo "[done - press enter]"; read'
   ```

   If kitty is not installed yet, tell the owner to run the same command in Terminal.app.
3. Never run `lockshelf restore --force`, `rm -rf` on home folders, or `git push --force`. Never erase anything without asking.
4. Never clone employer repos (SIT / Bitbucket). `sit-clone` is for the owner.
5. If a step fails twice, stop. Report the exact error. Do not loop.

## Steps

Do these in order.

1. See the current state, then install everything that does not need a person:

   ```sh
   ./restore --list
   ./restore -y
   ```

   `./restore -y` installs Homebrew, apps, stow links, macOS defaults, and Claude settings. Report items that are blocked, and report interactive items. Leave those for a later step. If `./restore -y` starts a passphrase or login prompt, stop that command and continue below.

2. Secrets. The owner does the login in kitty. You do the restore.

   Open this for the owner (Terminal.app if kitty is missing) and wait until they say it is done. They type the Lockshelf recovery passphrase from their password manager when asked:

   ```sh
   open -na kitty --args /bin/zsh -lc 'gh auth login; gh auth setup-git; lockshelf join "$(gh api user -q .login)/lockshelf-store"; echo; echo "[done - press enter]"; read'
   ```

   Then run `lockshelf restore` with no `--force`. Put the OpenRouter key back in Keychain the way catalog item `secrets` (group **Restore my stuff**) does. Read its `cmd` and run that part: the `lockshelf get OPENROUTER_API_KEY` value stays inside `security add-generic-password` (service `openrouter-api-key`). Also run the `chmod 700 ~/.ssh` and `chmod 600 ~/.ssh/id_*` lines from that same `cmd`. Or run `./restore` for the `secrets` item once `gh` and `lockshelf join` are done.

3. Bring back the loose `~/Work` files. iCloud Drive must be signed in and synced.

   ```sh
   ~/dotfiles/bin/mac-backup pull
   ```

4. Clone personal repos, then pull again so files that live inside a repo can land.

   ```sh
   ~/dotfiles/bin/mac-repos --clone
   ~/dotfiles/bin/mac-backup pull
   ```

5. agent-hub. Catalog item `agent-hub` (group **Restore my stuff**) requires the repos and secrets items. It runs `~/Work/Projects/agent-hub/install.sh`, then `hub doctor`:

   ```sh
   cd ~/Work/Projects/agent-hub && ./install.sh && ~/.local/bin/hub doctor
   ```

6. Obsidian vault. Run catalog item `vault` (group **Restore my stuff**). It clones `<gh-user>/obsidian-vault` to `~/Documents/Obsidian Vault`, then runs `git-crypt unlock` with `~/.config/vault/git-crypt.key`. Do not print the key.

7. Run `./restore -y` once more so anything that was blocked can install. Report interactive items again and leave them.

## Verify

Report each line as pass or fail.

1. `~/dotfiles/bin/mac-status --text`
2. Every path from `~/dotfiles/bin/mac-secrets paths` exists on disk. Count how many are missing. Ignore empty files. Ignore `.aws/login/cache`. Report path names only.
3. `lockshelf ls` works. It prints names.
4. `hub doctor` passes.
5. `ls -la "$HOME/Library/Application Support/Übersicht/widgets"` shows `agent-status`, `mac-status`, and `calendar` links, and each link resolves.
6. `gh auth status` shows a logged-in user.
7. `ssh -T git@github.com` greets the user. GitHub exits 1 on a good greeting. A greeting is a pass.

## Finish

Print a checklist of the `manual` entries in `restore.catalog.json` that are still left for the owner. Always include:

- Permissions: AeroSpace, kitty, and Raycast Accessibility; Übersicht Documents and Calendars; Hammerspoon Bluetooth.
- Logins: Claude, Spotify, Discord, Telegram, Teams, vercel.
- App Store apps.

Add anything in the steps above that failed, with the exact error.

## Before a reset (old Mac)

On the machine you are about to erase:

1. `mac-secrets store`
2. `mac-backup push`
3. Push dotfiles and every personal repo.
4. Wait until the desktop widget, or `mac-status --text`, says safe to reset.
