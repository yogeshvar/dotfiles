-- Poll less on battery. Widgets register here with their two intervals:
--   require("helpers.power").adapt(item, ac_seconds, battery_seconds)
-- and switch over whenever the Mac is plugged in or unplugged.
local M = {}
local items = {}

local function apply()
  sbar.exec("pmset -g batt | head -1", function(out)
    local on_battery = out:find("Battery Power") ~= nil
    for _, it in ipairs(items) do
      it.item:set({ update_freq = on_battery and it.battery or it.ac })
    end
  end)
end

local watcher = sbar.add("item", "power.watcher", { drawing = false, updates = true })
watcher:subscribe({ "power_source_change", "system_woke", "forced" }, apply)

function M.adapt(item, ac, battery)
  table.insert(items, { item = item, ac = ac, battery = battery })
end

return M
