local icons = require("icons")
local colors = require("colors")
local settings = require("settings")

local battery = sbar.add("item", "widgets.battery", {
  position = "right",
  icon = {
    font = {
      style = settings.font.style_map["Regular"],
      size = 19.0,
    }
  },
  label = { font = { family = settings.font.numbers } },
  update_freq = 180,
  popup = { align = "center" }
})

local function popup_row(title, value)
  return sbar.add("item", {
    position = "popup." .. battery.name,
    icon = { string = title, width = 110, align = "left" },
    label = { string = value, width = 150, align = "right" },
  })
end

local remaining_time = popup_row("Time remaining:", "??:??h")
local health_row = popup_row("Health:", "…")
local top_row = popup_row("Top app:", "…")


-- pmset -g batt, plus "lowpowermode N" from pmset -g, in one call
local STATUS = "pmset -g batt; pmset -g | grep lowpowermode"

battery:subscribe({"routine", "power_source_change", "system_woke", "forced"}, function()
  sbar.exec(STATUS, function(batt_info)
    local icon = "!"
    local label = "?"

    local found, _, charge = batt_info:find("(%d+)%%")
    if found then
      charge = tonumber(charge)
      label = charge .. "%"
    end

    local color = colors.green
    local charging, _, _ = batt_info:find("AC Power")

    if charging then
      icon = icons.battery.charging
    else
      if found and charge > 80 then
        icon = icons.battery._100
      elseif found and charge > 60 then
        icon = icons.battery._75
      elseif found and charge > 40 then
        icon = icons.battery._50
      elseif found and charge > 20 then
        icon = icons.battery._25
        color = colors.orange
      else
        icon = icons.battery._0
        color = colors.red
      end
    end

    -- yellow while low power mode is on (unless the level is already orange/red)
    if batt_info:find("lowpowermode%s+1") and color == colors.green then
      color = colors.yellow
    end

    local lead = ""
    if found and charge < 10 then
      lead = "0"
    end

    battery:set({
      icon = {
        string = icon,
        color = color
      },
      label = { string = lead .. label },
    })
  end)
end)

battery:subscribe("mouse.clicked", function(env)
  local drawing = battery:query().popup.drawing
  battery:set( { popup = { drawing = "toggle" } })

  if drawing == "off" then
    sbar.exec("pmset -g batt", function(batt_info)
      local found, _, remaining = batt_info:find(" (%d+:%d+) remaining")
      local label = found and remaining .. "h" or "No estimate"
      remaining_time:set( { label = label })
    end)
    sbar.exec("system_profiler SPPowerDataType | awk -F': ' '/Maximum Capacity/{m=$2} /Cycle Count/{c=$2} END{print m \" · \" c \" cycles\"}'", function(out)
      health_row:set({ label = (out:gsub("%s+$", "")) })
    end)
    sbar.exec("/usr/bin/top -l 2 -s 1 -o power -n 3 -stats command,power | awk '/^COMMAND/{n++; next} n==2 && NF && $1 != \"top\" {print; exit}'", function(out)
      local name = out:gsub("%s+[%d%.]+%s*$", ""):gsub("^%s+", "")
      top_row:set({ label = name ~= "" and name or "—" })
    end)
  end
end)

sbar.add("bracket", "widgets.battery.bracket", { battery.name }, {
  background = { color = colors.island, border_color = colors.island_border, border_width = 1, height = 30 }
})

sbar.add("item", "widgets.battery.padding", {
  position = "right",
  width = settings.group_paddings
})
