# qutebrowser — keyboard-only browser. Config is code; :config-source (or ,r) reloads it.
# Cheat sheet (normal mode):
#   o / O        open URL or search (current tab / new tab)    "yt lofi", "gh foo", "tw tarik"
#   f / F        click a link by its hint letters (here / new tab)
#   j k  d u     scroll · half page    gg G  top/bottom    H L  back/forward
#   J K          next/prev tab   x  close tab   X  undo close   T  tab list
#   /            find on page (n / N)      yy  copy URL      p / P  open clipboard URL
#   i            insert mode (type into the page), Esc to leave   gi  focus first input
#   ,m           play this page in mpv (Twitch goes through `tw`)   ,M  hint a link → mpv
#   ,c           Twitch chat pop-out for this channel               ,r  reload config
#   ,p           this page in the see-through PiP overlay (YouTube or Twitch)
#   ,d           toggle dark mode for this site
config.load_autoconfig(False)

import os
HOME = os.path.expanduser("~")
TW = f"{HOME}/dotfiles/bin/tw"
PLAY = (f'case "$1" in *twitch.tv/*) exec "{TW}" "$1";; '
        f'*) exec /opt/homebrew/bin/mpv --force-window=immediate "$1";; esac')
YT = f"{HOME}/dotfiles/bin/yt"
PIP = (f'case "$1" in *twitch.tv/*) exec "{TW}" -p "$1";; '
       f'*) exec "{YT}" "$1";; esac')

# ─── look & feel ──────────────────────────────────────────────────────────────
config.set("window.title_format", "{current_title}{perc}")
config.set("tabs.show", "multiple")
config.set("tabs.position", "top")
config.set("tabs.last_close", "default-page")
config.set("statusbar.show", "always")
config.set("scrolling.bar", "never")
config.set("scrolling.smooth", True)
config.set("completion.height", "30%")
config.set("completion.shrink", True)
config.set("fonts.default_size", "13pt")
config.set("hints.chars", "asdfghjkl")          # home-row hints
config.set("colors.webpage.preferred_color_scheme", "dark")
config.set("colors.webpage.bg", "#000000")
config.set("colors.webpage.darkmode.enabled", True)
config.set("colors.webpage.darkmode.policy.images", "never")

# ─── behaviour ────────────────────────────────────────────────────────────────
config.set("auto_save.session", True)
config.set("session.lazy_restore", True)
config.set("url.default_page", "https://www.google.com")
config.set("url.start_pages", ["https://www.google.com"])
config.set("url.searchengines", {
    "DEFAULT": "https://www.google.com/search?hl=en&q={}",
    "g":  "https://www.google.com/search?hl=en&q={}",
    "ddg": "https://duckduckgo.com/?q={}",
    "yt": "https://www.youtube.com/results?search_query={}",
    "tw": "https://www.twitch.tv/{}",
    "gh": "https://github.com/search?q={}",
    "r":  "https://www.reddit.com/search/?q={}",
    "w":  "https://en.wikipedia.org/wiki/Special:Search?search={}",
    "aws": "https://docs.aws.amazon.com/search/doc-search.html?searchQuery={}",
})
config.set("input.insert_mode.auto_load", True)  # focus lands in a text box → type straight away
config.set("downloads.location.directory", f"{HOME}/Downloads")
config.set("downloads.location.prompt", False)
config.set("downloads.remove_finished", 5000)

# ─── privacy / ads ────────────────────────────────────────────────────────────
config.set("content.blocking.enabled", True)
config.set("content.blocking.method", "both")    # Brave's adblock engine + hosts lists
config.set("content.blocking.adblock.lists", [
    "https://easylist.to/easylist/easylist.txt",
    "https://easylist.to/easylist/easyprivacy.txt",
    "https://secure.fanboy.co.nz/fanboy-annoyance.txt",
    "https://raw.githubusercontent.com/uBlockOrigin/uAssets/master/filters/filters.txt",
])
config.set("content.cookies.accept", "no-3rdparty")
config.set("content.notifications.enabled", False)
config.set("content.autoplay", False)
config.set("content.pdfjs", True)
config.set("content.javascript.can_open_tabs_automatically", False)
config.set("content.javascript.clipboard", "access-paste")
# Google sign-in refuses embedded Chromium; pretend to be Firefox there.
config.set("content.headers.user_agent",
           "Mozilla/5.0 ({os_info}; rv:136.0) Gecko/20100101 Firefox/136.0",
           "https://accounts.google.com/*")
# Sites that need 3rd-party cookies to log in
for site in ["https://*.twitch.tv/*", "https://*.google.com/*", "https://*.youtube.com/*"]:
    config.set("content.cookies.accept", "all", site)
    config.set("content.autoplay", True, site)

# ─── keys ─────────────────────────────────────────────────────────────────────
config.bind("J", "tab-next")
config.bind("K", "tab-prev")
config.bind("<Ctrl-d>", "scroll-page 0 0.5")
config.bind("<Ctrl-u>", "scroll-page 0 -0.5")
config.bind("T", "cmd-set-text -s :tab-select")
config.bind(",m", f"spawn --detach bash -c '{PLAY}' _ {{url}}")
config.bind(",M", f"hint links spawn --detach bash -c '{PLAY}' _ {{hint-url}}")
config.bind(",p", f"spawn --detach bash -c '{PIP}' _ {{url}}")
config.bind(",c", "open -w https://www.twitch.tv/popout{url:path}/chat?darkpopout")
config.bind(",d", "config-cycle -p -u *://{url:host}/* colors.webpage.darkmode.enabled false true ;; reload")
config.bind(",r", "config-source")
config.bind(",a", "adblock-update")
# mac muscle memory still works
config.bind("<Meta-t>", "cmd-set-text -s :open -t")
config.bind("<Meta-l>", "cmd-set-text :open {url:pretty}")
config.bind("<Meta-w>", "tab-close")
config.bind("<Meta-Shift-t>", "undo")
config.bind("<Meta-r>", "reload")
config.bind("<Meta-f>", "cmd-set-text /")
for i in range(1, 10):
    config.bind(f"<Meta-{i}>", f"tab-focus {i}")
# Esc out of insert mode in text boxes; ctrl+e edits a text box in nvim inside kitty
config.set("editor.command", ["/Applications/kitty.app/Contents/MacOS/kitty", "-e", "/opt/homebrew/bin/nvim", "{file}"])
config.bind("<Ctrl-e>", "edit-text", mode="insert")

# ─── Dracula theme (same palette as kitty, tmux, nvim, sketchybar) ────────────
d = {
    "bg": "#282a36", "bg_alt": "#21222c", "line": "#44475a", "fg": "#f8f8f2",
    "comment": "#6272a4", "cyan": "#8be9fd", "green": "#50fa7b", "orange": "#ffb86c",
    "pink": "#ff79c6", "purple": "#bd93f9", "red": "#ff5555", "yellow": "#f1fa8c",
}
c.colors.completion.fg = d["fg"]
c.colors.completion.odd.bg = d["bg_alt"]
c.colors.completion.even.bg = d["bg"]
c.colors.completion.category.fg = d["purple"]
c.colors.completion.category.bg = d["bg_alt"]
c.colors.completion.category.border.top = d["bg_alt"]
c.colors.completion.category.border.bottom = d["bg_alt"]
c.colors.completion.item.selected.fg = d["fg"]
c.colors.completion.item.selected.bg = d["line"]
c.colors.completion.item.selected.border.top = d["line"]
c.colors.completion.item.selected.border.bottom = d["line"]
c.colors.completion.item.selected.match.fg = d["orange"]
c.colors.completion.match.fg = d["pink"]
c.colors.completion.scrollbar.fg = d["fg"]
c.colors.completion.scrollbar.bg = d["bg"]
c.colors.statusbar.normal.bg = d["bg"]
c.colors.statusbar.normal.fg = d["fg"]
c.colors.statusbar.insert.bg = d["green"]
c.colors.statusbar.insert.fg = d["bg"]
c.colors.statusbar.passthrough.bg = d["orange"]
c.colors.statusbar.passthrough.fg = d["bg"]
c.colors.statusbar.command.bg = d["bg"]
c.colors.statusbar.command.fg = d["pink"]
c.colors.statusbar.caret.bg = d["purple"]
c.colors.statusbar.caret.fg = d["bg"]
c.colors.statusbar.caret.selection.bg = d["purple"]
c.colors.statusbar.caret.selection.fg = d["bg"]
c.colors.statusbar.progress.bg = d["purple"]
c.colors.statusbar.url.fg = d["cyan"]
c.colors.statusbar.url.success.http.fg = d["fg"]
c.colors.statusbar.url.success.https.fg = d["green"]
c.colors.statusbar.url.error.fg = d["red"]
c.colors.statusbar.url.warn.fg = d["yellow"]
c.colors.statusbar.url.hover.fg = d["cyan"]
c.colors.tabs.bar.bg = d["bg_alt"]
c.colors.tabs.odd.bg = d["bg_alt"]
c.colors.tabs.even.bg = d["bg_alt"]
c.colors.tabs.odd.fg = d["comment"]
c.colors.tabs.even.fg = d["comment"]
c.colors.tabs.selected.odd.bg = d["bg"]
c.colors.tabs.selected.even.bg = d["bg"]
c.colors.tabs.selected.odd.fg = d["fg"]
c.colors.tabs.selected.even.fg = d["fg"]
c.colors.tabs.indicator.start = d["purple"]
c.colors.tabs.indicator.stop = d["green"]
c.colors.tabs.indicator.error = d["red"]
c.colors.hints.bg = d["purple"]
c.colors.hints.fg = d["bg"]
c.colors.hints.match.fg = d["pink"]
c.hints.border = "1px solid " + d["bg"]
c.colors.keyhint.bg = d["bg"]
c.colors.keyhint.fg = d["fg"]
c.colors.keyhint.suffix.fg = d["purple"]
c.colors.messages.error.bg = d["red"]
c.colors.messages.error.fg = d["bg"]
c.colors.messages.error.border = d["red"]
c.colors.messages.warning.bg = d["orange"]
c.colors.messages.warning.fg = d["bg"]
c.colors.messages.warning.border = d["orange"]
c.colors.messages.info.bg = d["bg"]
c.colors.messages.info.fg = d["fg"]
c.colors.messages.info.border = d["bg"]
c.colors.prompts.bg = d["bg"]
c.colors.prompts.fg = d["fg"]
c.colors.prompts.border = "1px solid " + d["purple"]
c.colors.prompts.selected.bg = d["line"]
c.colors.downloads.bar.bg = d["bg"]
c.colors.downloads.start.bg = d["purple"]
c.colors.downloads.stop.bg = d["green"]
c.colors.downloads.error.bg = d["red"]
c.tabs.padding = {"top": 6, "bottom": 6, "left": 10, "right": 10}
c.tabs.indicator.width = 2
c.tabs.favicons.scale = 1.0
c.statusbar.padding = {"top": 5, "bottom": 5, "left": 8, "right": 8}
c.fonts.default_family = "JetBrainsMono Nerd Font"
