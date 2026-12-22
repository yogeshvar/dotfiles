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

1. The owner runs the restore in a real terminal. Several items need a person: Homebrew and the power profile ask for the Mac password, the SF fonts and Claude marketplaces may prompt, and `secrets` runs `gh auth login` and `lockshelf join` (the owner types the Lockshelf recovery passphrase from their password manager). From your shell they fail, and everything after Homebrew gets blocked. So open Terminal.app for the owner (kitty is not installed yet):

   ```sh
   osascript -e 'tell application "Terminal" to do script "cd ~/dotfiles && ./restore -y"' -e 'tell application "Terminal" to activate'
   ```

   Tell the owner what it will ask for, then wait until they say it finished. It installs Homebrew, apps, stow links, macOS defaults, Claude marketplaces only, secrets from Lockshelf, the `~/Work` files from iCloud, the repos, agent-hub, and the Obsidian vault, in dependency order.

2. Read the result: `./restore --list` and the end of `~/restore.log`. For each item that failed or was blocked:
   - If it does not need a person, read its `cmd` in `restore.catalog.json`, run it yourself, and report the result.
   - If it needs a password, a login, or a passphrase, open it for the owner in kitty (or Terminal.app) and wait:

     ```sh
     open -na kitty --args /bin/zsh -lc 'cd ~/dotfiles && ./restore -y; echo; echo "[done - press enter]"; read'
     ```

3. Check the pieces that depend on others, and run them yourself if they are missing:
   - Secrets: use `~/dotfiles/bin/mac-recover` in Terminal. Never run bare `lockshelf restore` or apply legacy Claude settings. Run `mac-secrets recover-work` after cloning.
   - Loose `~/Work` files: `~/dotfiles/bin/mac-backup pull` (iCloud Drive must be signed in and synced).
   - Repos: `~/dotfiles/bin/mac-repos --clone`, then `mac-backup pull` again so files inside repos land.
   - agent-hub: use the catalog command. Its upstream installer registers Claude MCP.
   - Obsidian vault: catalog item `vault` (clone, then `git-crypt unlock` with `~/.config/vault/git-crypt.key`; never print the key).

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
3. Review changes and publish only with owner authorization. Verify all branches and the Work root separately.
4. Wait until the desktop widget, or `mac-status --text`, says safe to reset.
