local colors = require("colors")
local settings = require("settings")
local anim = require("helpers.anim")

-- Shows which AeroSpace mode you're in (hidden in "main").
-- AeroSpace has no mode-changed hook, so the mode bindings in aerospace.toml fire
--   sketchybar --trigger aerospace_mode_change MODE=<mode>
local AEROSPACE = "/opt/homebrew/bin/aerospace"

local MODES = {
  resize = { text = "RESIZE", hint = "h j k l · e · esc", color = colors.pink },
  service = { text = "SERVICE", hint = "esc r f b", color = colors.magenta },
}

sbar.add("event", "aerospace_mode_change")

local mode = sbar.add("item", "aerospace.mode", {
  drawing = false,
  updates = true,   -- the bar default is "when_shown"; hidden items would miss the event
  icon = {
    color = colors.bg1,
    padding_left = 10,
    padding_right = 4,
    font = { style = settings.font.style_map["Black"], size = 12.0 },
  },
  label = {
    color = colors.with_alpha(colors.black, 0.75),
    padding_right = 10,
    font = { style = settings.font.style_map["Semibold"], size = 11.0 },
  },
  background = { color = colors.pink, height = 30, border_width = 0 },
  padding_left = 6,
})

local function show(name)
  local m = MODES[name]
  if not m then
    anim.hide(mode)
    return
  end
  anim.show(mode, {
    icon = { string = m.text },
    label = { string = m.hint },
    background = { color = m.color },
  })
end

mode:subscribe("aerospace_mode_change", function(env) show(env.MODE) end)

-- On (re)load, ask AeroSpace so the pill is never stale.
sbar.exec(AEROSPACE .. " list-modes --current", function(out)
  show(tostring(out):match("%S+"))
end)
