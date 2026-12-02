local colors = require("colors")
local settings = require("settings")

-- AdGuard island: AdGuard's own icon + a dot showing whether ads are actually blocked.
-- AdGuard for Mac has no AppleScript/CLI and keeps its stats private, so this
-- checks the real effect: a known ad domain resolves to 0.0.0.0 when AdGuard's
-- DNS protection is on. Click opens AdGuard (pause/resume it there).
-- Uses a live lookup (dig), not the macOS DNS cache: the cache keeps the old
-- "blocked" answer for a while after protection is switched off.
-- "closed" = the AdGuard app itself isn't running (its system extension stays loaded).
local PROBE = "doubleclick.net"
local CHECK = "pgrep -xq Adguard || { echo closed; exit; }; "
  .. "ip=$(/usr/bin/dig +short +time=2 +tries=1 " .. PROBE .. " A | head -1); "
  .. "case \"$ip\" in 0.0.0.0|\"\") echo on ;; *) echo off ;; esac"

local adguard = sbar.add("item", "widgets.adguard", {
  position = "right",
  update_freq = 10,
  icon = { drawing = false },
  label = {
    string = "●",
    color = colors.grey,
    padding_left = 0,
    padding_right = 10,
    font = { family = settings.font.text, style = settings.font.style_map["Regular"], size = 9.0 },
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

-- dot colour: green = blocking, red = running but not blocking, grey = closed
local STATES = {
  on = { color = colors.green },
  off = { color = colors.red },
  closed = { color = colors.grey },
}

local function refresh()
  sbar.exec(CHECK, function(out)
    local s = STATES[tostring(out):match("%a+") or ""] or STATES.closed
    adguard:set({ label = { string = "●", color = s.color } })
  end)
end

adguard:subscribe({ "routine", "forced", "system_woke" }, refresh)
require("helpers.power").adapt(adguard, 10, 60)   -- every 10s plugged in, 60s on battery
