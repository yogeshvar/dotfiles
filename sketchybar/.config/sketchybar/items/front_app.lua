local colors = require("colors")
local settings = require("settings")

local front_app = sbar.add("item", "front_app", {
  display = "active",
  icon = { drawing = false },
  label = {
    color = colors.white,
    padding_left = 12,
    padding_right = 12,
    font = {
      style = settings.font.style_map["Black"],
      size = 12.0,
    },
  },
  background = {
    color = colors.island,
    height = 30,
    border_color = colors.island_border,
    border_width = 1,
  },
  updates = true,
})

front_app:subscribe("front_app_switched", function(env)
  front_app:set({ label = { string = env.INFO } })
end)

front_app:subscribe("mouse.clicked", function(env)
  sbar.trigger("swap_menus_and_spaces")
end)
