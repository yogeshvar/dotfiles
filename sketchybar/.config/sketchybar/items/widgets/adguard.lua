local colors = require("colors")
local settings = require("settings")

-- AdGuard island: AdGuard's own icon + whether ads are actually being blocked.
-- AdGuard for Mac has no AppleScript/CLI and keeps its stats private, so this
-- checks the real effect: a known ad domain resolves to 0.0.0.0 when AdGuard's
-- DNS protection is on. Click opens AdGuard (pause/resume it there).
local PROBE = "doubleclick.net"
local CHECK = "pgrep -q -f 'com.adguard.mac.adguard' || { echo closed; exit; }; "
  .. "ip=$(dscacheutil -q host -a name " .. PROBE .. " | awk '/ip_address/{print $2; exit}'); "
  .. "case \"$ip\" in 0.0.0.0|::|\"\") echo on ;; *) echo off ;; esac"

local adguard = sbar.add("item", "widgets.adguard", {
  position = "right",
  update_freq = 30,
  icon = { drawing = false },
  label = {
    string = "…",
    padding_left = 4,
    padding_right = 10,
    font = { family = settings.font.text, style = settings.font.style_map["Semibold"], size = 12.0 },
  },
  background = {
    image = { string = "app.com.adguard.mac.adguard", scale = 0.55, border_width = 0, corner_radius = 0 },
    color = colors.transparent,
    padding_left = 8,
  },
  padding_left = 8,
  click_script = "open -a Adguard",
})

-- reserve room for the icon to the left of the label
adguard:set({ icon = { drawing = true, string = " ", width = 22 } })

sbar.add("bracket", "widgets.adguard.bracket", { adguard.name }, {
  background = { color = colors.island, border_color = colors.island_border, border_width = 1, height = 30 },
})
sbar.add("item", "widgets.adguard.padding", { position = "right", width = settings.group_paddings })

local STATES = {
  on = { text = "blocking", color = colors.green },
  off = { text = "paused", color = colors.red },
  closed = { text = "off", color = colors.grey },
}

local function refresh()
  sbar.exec(CHECK, function(out)
    local s = STATES[tostring(out):match("%a+") or ""] or STATES.closed
    adguard:set({ label = { string = s.text, color = s.color } })
  end)
end

adguard:subscribe({ "routine", "forced", "system_woke" }, refresh)
