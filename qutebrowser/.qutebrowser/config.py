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
#   ,d           toggle dark mode for this site
config.load_autoconfig(False)

import os
HOME = os.path.expanduser("~")
TW = f"{HOME}/dotfiles/bin/tw"
PLAY = (f'case "$1" in *twitch.tv/*) exec "{TW}" "$1";; '
        f'*) exec /opt/homebrew/bin/mpv --force-window=immediate "$1";; esac')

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
