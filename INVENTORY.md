# Machine inventory

This file is not a source of truth. It used to be a snapshot (last one: 2026-10-17) and went stale.

What a new Mac installs is `restore.catalog.json`. See it with:

```sh
./restore --list
```

What Homebrew would install from the committed list:

```sh
brew bundle dump --file=-   # what is on this Mac right now
# compare with Brewfile
```

Secrets, the second-brain config, the git-crypt key, and qutebrowser bookmarks are not in this repo. Back them up with `secrets-icloud backup` before a reset.
