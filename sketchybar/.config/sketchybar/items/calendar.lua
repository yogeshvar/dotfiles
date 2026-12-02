local settings = require("settings")
local colors = require("colors")

-- Padding item required because of bracket
sbar.add("item", { position = "right", width = settings.group_paddings })

local cal = sbar.add("item", {
  icon = {
    color = colors.magenta,
    padding_left = 8,
    font = {
      style = settings.font.style_map["Black"],
      size = 12.0,
    },
  },
  label = {
    color = colors.white,
    padding_right = 8,
    width = 49,
    align = "right",
    font = { family = settings.font.numbers },
  },
  position = "right",
  update_freq = 30,
  padding_left = 1,
  padding_right = 1,
  background = { color = colors.transparent },
  click_script = "open -a 'Calendar'"
})

-- Double border for calendar using a single item bracket
sbar.add("bracket", { cal.name }, {
  background = {
    color = colors.island,
    height = 30,
    border_color = colors.island_border,
    border_width = 1,
  }
})

-- Padding item required because of bracket
sbar.add("item", { position = "right", width = settings.group_paddings })

-- Japanese date: 12月2日 (水)
local WEEKDAYS = { "日", "月", "火", "水", "木", "金", "土" }   -- Sunday first, like os.date("%w")

cal:subscribe({ "forced", "routine", "system_woke" }, function(env)
  local t = os.date("*t")
  cal:set({
    icon = string.format("%d月%d日 (%s)", t.month, t.day, WEEKDAYS[t.wday]),
    label = os.date("%H:%M"),
  })
end)
