-- yazi plugins (installed with `ya pkg add`, pinned in package.toml; `ya pkg install` restores them)

-- Rounded borders around all three panes, like a proper window
require("full-border"):setup()

-- Git status sign next to each file inside a repo
require("git"):setup { order = 1500 }

-- macOS Finder tags as coloured dots; add with `b a`, remove with `b r`
require("mactag"):setup {
	keys = { r = "Red", o = "Orange", y = "Yellow", g = "Green", b = "Blue", p = "Purple" },
	colors = {
		Red = "#ff5555", Orange = "#ffb86c", Yellow = "#f1fa8c",
		Green = "#50fa7b", Blue = "#8be9fd", Purple = "#bd93f9",
	},
	order = 500,
}

-- Bookmarks like Finder's sidebar: `m<key>` saves, `'<key>` jumps. Kept across restarts.
require("bookmarks"):setup {
	last_directory = { enable = true, persist = true, mode = "dir" },
	persist = "all",
	desc_format = "full",
	show_keys = true,
	notify = { enable = true, timeout = 1 },
}
