-- Wallpaper: Mt Fuji in the version that fits the time of day (no hotkeys).
--
--   dawn 05–08 · day 08–17 · dusk 17–20 · night 20–05
--
-- Checked on the hour, at wake/unlock, and when a screen is plugged in; the picture is only
-- swapped when the slot changes. The four pictures are drawn once by
-- ~/dotfiles/wallpaper/make-wallpaper.py --time all into ~/Pictures/wallpapers/ (drawn here
-- in the background if one is missing). A still picture swapped a few times a day costs
-- next to no battery; only live/video wallpapers do.
--
-- Hammerspoon console: wallpaper.apply("dawn") to try one, wallpaper.apply() to go back.

local M = {}

local HOME = os.getenv("HOME")
local DIR = HOME .. "/Pictures/wallpapers/"
local MAKE = HOME .. "/dotfiles/wallpaper/make-wallpaper.py"

-- { starting hour, version } in order; before the first one it's still night.
M.SLOTS = { { 5, "dawn" }, { 8, "day" }, { 17, "dusk" }, { 20, "night" } }

function M.slotFor(hour)
  local name = "night"
  for _, s in ipairs(M.SLOTS) do
    if hour >= s[1] then name = s[2] end
  end
  return name
end

local drawing = false

local function draw(thenApply)
  if drawing then return end
  drawing = true
  M.task = hs.task.new(MAKE, function(code, _, err)
    drawing = false
    if code == 0 then thenApply() else print("wallpaper: make-wallpaper.py failed: " .. tostring(err)) end
  end, { "--time", "all" })
  M.task:setEnvironment({ HOME = HOME, PATH = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin" })
  M.task:start()
end

-- Set the picture for `name` (default: the one for now) on every screen.
function M.apply(name)
  name = name or M.slotFor(tonumber(os.date("%H")))
  local file = DIR .. "fuji-" .. name .. ".png"
  if not hs.fs.attributes(file) then
    draw(function() M.apply(name) end)
    return
  end
  local url = "file://" .. file
  for _, screen in ipairs(hs.screen.allScreens()) do
    if screen:desktopImageURL() ~= url then screen:desktopImageURL(url) end
  end
  M.current = name
end

-- Fire on the hour, every hour (re-armed after sleep, since timers drift while asleep).
local function secondsToNextHour()
  local t = os.date("*t")
  return 3600 - (t.min * 60 + t.sec) + 1
end

M.timer = hs.timer.new(3600, function() M.apply() end)
local function arm()
  M.timer:start()
  M.timer:setNextTrigger(secondsToNextHour())
end

M.wake = hs.caffeinate.watcher.new(function(event)
  local w = hs.caffeinate.watcher
  if event == w.systemDidWake or event == w.screensDidUnlock or event == w.screensDidWake then
    M.apply()
    arm()
  end
end):start()

M.screens = hs.screen.watcher.new(function() M.apply() end):start()

M.apply()
arm()

return M
