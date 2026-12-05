local icons = require("icons")
local colors = require("colors")
local settings = require("settings")
local anim = require("helpers.anim")

-- "Now playing" island for Apple Music.
-- Polls ~/dotfiles/bin/_internal/now-playing (sketchybar's media_change event depends on a
-- private macOS API that recent versions block). Shown only while music plays;
-- click for ⏮ ⏯ ⏭.
local NOW = os.getenv("HOME") .. "/dotfiles/bin/_internal/now-playing"
local NOTE = "􀑪"   -- SF Symbol music.note
local APP_COLOR = { Music = colors.pink }

local media = sbar.add("item", "media.now", {
  position = "right",
  drawing = false,
  updates = true,      -- keep polling while hidden, so it can appear
  update_freq = 5,
  icon = {
    string = NOTE,
    color = colors.pink,
    padding_left = 10,
    padding_right = 6,
    font = { size = 14.0 },
  },
  label = {
    color = colors.white,
    padding_right = 10,
    max_chars = 32,
    font = { style = settings.font.style_map["Semibold"], size = 12.0 },
  },
  background = {
    color = colors.island,
    height = 30,
    border_color = colors.island_border,
    border_width = 1,
  },
  popup = { align = "center", horizontal = true },
})

sbar.add("item", "media.padding", { position = "right", width = settings.group_paddings })

local function control(cmd)
  return function()
    sbar.exec(NOW .. " " .. cmd, function() media:set({ popup = { drawing = false } }) end)
  end
end

for _, btn in ipairs({
  { icons.media.back, "prev" },
  { icons.media.play_pause, "toggle" },
  { icons.media.forward, "next" },
}) do
  local b = sbar.add("item", {
    position = "popup." .. media.name,
    icon = { string = btn[1], padding_left = 12, padding_right = 12, font = { size = 15.0 } },
    label = { drawing = false },
  })
  b:subscribe("mouse.clicked", control(btn[2]))
end

local function refresh()
  sbar.exec(NOW, function(out)
    local app, state, artist, title = tostring(out):match("^([^|]*)|([^|]*)|([^|]*)|([^\n]*)")
    if app and state == "playing" then
      local text = (artist ~= "" and (artist .. " · ") or "") .. title
      anim.show(media, { label = { string = text }, icon = { color = APP_COLOR[app] or colors.pink } })
    else
      anim.hide(media, { popup = { drawing = false } })
    end
  end)
end

media:subscribe({ "routine", "forced", "system_woke" }, refresh)
require("helpers.power").adapt(media, 5, 20)       -- every 5s plugged in, 20s on battery
media:subscribe("mouse.clicked", function() media:set({ popup = { drawing = "toggle" } }) end)
media:subscribe("mouse.exited.global", function() media:set({ popup = { drawing = false } }) end)
