# qutebrowser on Omarchy: the Mac's config, then the paths that differ on Linux.
import os

config.source(os.path.expanduser("~/dotfiles/qutebrowser/.qutebrowser/config.py"))

PLAY = 'case "$1" in *twitch.tv/*) exec ~/dotfiles/bin/tw "$1";; *) exec mpv --force-window=immediate "$1";; esac'
for keys, target in ((",m", "{url}"), (",p", "{url}")):
    config.bind(keys, f"spawn --detach bash -c '{PLAY}' _ {target}")
config.bind(",M", f"hint links spawn --detach bash -c '{PLAY}' _ {{hint-url}}")
config.set("editor.command", ["kitty", "-e", "nvim", "{file}"])
