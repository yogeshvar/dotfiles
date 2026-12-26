-- yazi on Omarchy: yazi/.config/yazi/init.lua without Finder tags.
require("full-border"):setup()
require("git"):setup { order = 1500 }
require("bookmarks"):setup {
	last_directory = { enable = true, persist = true, mode = "dir" },
	persist = "all",
	desc_format = "full",
	show_keys = true,
	notify = { enable = true, timeout = 1 },
}
