local colors = require("colors")
local icons = require("icons")
local settings = require("settings")
local app_icons = require("helpers.app_icons")

-- Workspaces come from AeroSpace (aerospace.toml fires aerospace_workspace_change).
-- Items are plain "item"s named space.N so menus.lua can still toggle /space\..*/.
local AEROSPACE = "/opt/homebrew/bin/aerospace"
local space_labels = { "一", "二", "三", "四", "五", "六", "七", "八", "九" }   -- Japanese kanji numerals
local WORKSPACES = 9

sbar.add("event", "aerospace_workspace_change")

local spaces = {}
local brackets = {}

-- The focused workspace gets a purple kanji on a lighter tile inside the island.
local function set_selected(i, selected)
  -- the highlight tile and kanji colour ease over instead of jumping
  sbar.animate("tanh", 10, function()
    spaces[i]:set({
      icon = { highlight = selected },
      label = { highlight = selected },
      background = { color = selected and colors.bg2 or colors.transparent },
    })
  end)
end

-- Refresh app icons on every workspace; hide empty ones except the focused one.
local function refresh_icons(focused)
  sbar.exec(AEROSPACE .. " list-windows --all --format '%{workspace}|%{app-name}'", function(out)
    local apps = {}
    for line in tostring(out):gmatch("[^\r\n]+") do
      local ws, app = line:match("^(%d+)|(.+)$")
      if ws then
        ws = tonumber(ws)
        apps[ws] = apps[ws] or {}
        apps[ws][app] = true
      end
    end
    for i = 1, WORKSPACES do
      local line = ""
      for app, _ in pairs(apps[i] or {}) do
        line = line .. (app_icons[app] or app_icons["Default"])
      end
      local used = line ~= "" or i == focused or i <= 5
      spaces[i]:set({
        drawing = used,
        label = line == "" and " —" or line,
      })
    end
  end)
end

for i = 1, WORKSPACES, 1 do
  local space = sbar.add("item", "space." .. i, {
    icon = {
      font = { family = settings.font.numbers },
      string = space_labels[i] or tostring(i),
      padding_left = 10,
      padding_right = 6,
      color = colors.grey,
      highlight_color = colors.magenta,
    },
    label = {
      padding_right = 12,
      color = colors.grey,
      highlight_color = colors.white,
      font = "sketchybar-app-font:Regular:16.0",
      y_offset = -1,
    },
    padding_right = 1,
    padding_left = 1,
    background = {
      color = colors.transparent,
      border_width = 0,
      height = 24,
      corner_radius = 8,
    },
  })
  spaces[i] = space

  space:subscribe("mouse.clicked", function(_)
    sbar.exec(AEROSPACE .. " workspace " .. i)
  end)
end

-- All workspaces share one island.
local space_names = {}
for i = 1, WORKSPACES do space_names[i] = "space." .. i end
sbar.add("bracket", "spaces.island", space_names, {
  background = {
    color = colors.island,
    height = 30,
    border_color = colors.island_border,
    border_width = 1,
  },
})

local space_observer = sbar.add("item", { drawing = false, updates = true })

space_observer:subscribe("aerospace_workspace_change", function(env)
  local focused = tonumber(env.FOCUSED_WORKSPACE)
  for i = 1, WORKSPACES do set_selected(i, i == focused) end
  refresh_icons(focused)
end)

-- New/closed windows change the icons too.
space_observer:subscribe({ "front_app_switched", "space_windows_change", "system_woke" }, function(_)
  sbar.exec(AEROSPACE .. " list-workspaces --focused", function(out)
    local focused = tonumber(tostring(out):match("%d+"))
    for i = 1, WORKSPACES do set_selected(i, i == focused) end
    refresh_icons(focused)
  end)
end)

-- Hidden in the floating-islands look; clicking the app name does the same swap.
local spaces_indicator = sbar.add("item", {
  drawing = false,
  padding_left = -3,
  padding_right = 0,
  icon = {
    padding_left = 8,
    padding_right = 9,
    color = colors.grey,
    string = icons.switch.on,
  },
  label = {
    width = 0,
    padding_left = 0,
    padding_right = 8,
    string = "Spaces",
    color = colors.bg1,
  },
  background = {
    color = colors.with_alpha(colors.grey, 0.0),
    border_color = colors.with_alpha(colors.bg1, 0.0),
  }
})

spaces_indicator:subscribe("swap_menus_and_spaces", function(env)
  local currently_on = spaces_indicator:query().icon.value == icons.switch.on
  spaces_indicator:set({
    icon = currently_on and icons.switch.off or icons.switch.on
  })
end)

spaces_indicator:subscribe("mouse.entered", function(env)
  sbar.animate("tanh", 30, function()
    spaces_indicator:set({
      background = {
        color = { alpha = 1.0 },
        border_color = { alpha = 1.0 },
      },
      icon = { color = colors.bg1 },
      label = { width = "dynamic" }
    })
  end)
end)

spaces_indicator:subscribe("mouse.exited", function(env)
  sbar.animate("tanh", 30, function()
    spaces_indicator:set({
      background = {
        color = { alpha = 0.0 },
        border_color = { alpha = 0.0 },
      },
      icon = { color = colors.grey },
      label = { width = 0, }
    })
  end)
end)

spaces_indicator:subscribe("mouse.clicked", function(env)
  sbar.trigger("swap_menus_and_spaces")
end)
