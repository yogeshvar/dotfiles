-- Power: battery-saving automations (no hotkeys).
--
-- Energy hog alert (on battery only): every minute, check what's using the CPU.
--   An app that stays above 50% for 3 minutes in a row gets a notification with a
--   Quit button. Each app is reported at most once every 30 minutes.
--
-- Lid closed / Mac sleeping / screen locked: stop Twitch (the overlay, and mpv +
--   streamlink started by `tw`) so a forgotten stream can't keep playing.
--   Going to sleep also turns Bluetooth off if nothing is connected, and turns it
--   back on when the Mac wakes. Needs `blueutil` (brew) and Bluetooth access for
--   Hammerspoon (System Settings → Privacy & Security → Bluetooth).
--
-- Plugging in or unplugging starts or stops the hog check. sketchybar, `tw` and the
-- Twitch overlay check the power source themselves.

local M = {}

local BLUEUTIL = "/opt/homebrew/bin/blueutil"
local CPU_LIMIT = 50        -- percent of one core
local STRIKES = 3           -- consecutive minutes above the limit before alerting
local REMIND_AFTER = 30 * 60
local IGNORE = {            -- system processes you can't (or shouldn't) quit
  kernel_task = true, WindowServer = true, launchd = true, top = true,
  coreaudiod = true, powerd = true, logd = true,
}

local function onBattery() return hs.battery.powerSource() == "Battery Power" end

-- ── energy hog alert ─────────────────────────────────────────────────────────
local strikes, lastAlert, alerts = {}, {}, {}
local hogTask, hogTimer

local function displayName(pid, command)
  local app = hs.application.applicationForPID(pid)
  return app and app:name() or command, app
end

local function alert(pid, command, cpu)
  local name, app = displayName(pid, command)
  local key = name
  if lastAlert[key] and os.time() - lastAlert[key] < REMIND_AFTER then return end
  lastAlert[key] = os.time()
  local n = hs.notify.new(function(note)
    if note:activationType() == hs.notify.activationTypes.actionButtonClicked then
      local a = hs.application.applicationForPID(pid)
      if a then a:kill() else hs.execute("/bin/kill " .. pid) end
    end
    alerts[pid] = nil
  end, {
    title = "Battery: " .. name .. " is busy",
    informativeText = string.format("Using %d%% CPU for %d+ minutes on battery.", cpu, STRIKES),
    hasActionButton = true,
    actionButtonTitle = app and "Quit" or "Stop",
    otherButtonTitle = "Ignore",
    withdrawAfter = 0,
  })
  alerts[pid] = n   -- keep a reference, or the button callback is lost
  n:send()
end

local function parseTop(out)
  -- two samples are printed; the first one's CPU numbers are meaningless
  local _, second = out:find(".*\nPID%s+%%CPU%s+COMMAND[ ]*\n")
  local seen = {}
  for line in out:sub((second or 0) + 1):gmatch("[^\n]+") do
    local pid, cpu, command = line:match("^%s*(%d+)%s+([%d%.]+)%s+(.-)%s*$")
    if pid then
      pid, cpu = tonumber(pid), tonumber(cpu)
      if cpu >= CPU_LIMIT and not IGNORE[command] then
        seen[pid] = true
        strikes[pid] = (strikes[pid] or 0) + 1
        if strikes[pid] >= STRIKES then alert(pid, command, cpu) end
      end
    end
  end
  for pid in pairs(strikes) do if not seen[pid] then strikes[pid] = nil end end
end

function M.checkHogs()
  if hogTask and hogTask:isRunning() then return end
  hogTask = hs.task.new("/usr/bin/top", function(_, out) parseTop(out or "") end,
    { "-l", "2", "-s", "2", "-o", "cpu", "-n", "8", "-stats", "pid,cpu,command" })
  hogTask:start()
end

-- debugging: hs -c 'return power.state()'
function M.state() return hs.inspect({ strikes = strikes, lastAlert = lastAlert, timer = hogTimer ~= nil }) end

local function updateHogTimer()
  if onBattery() then
    if not hogTimer then hogTimer = hs.timer.doEvery(60, M.checkHogs) end
  elseif hogTimer then
    hogTimer:stop(); hogTimer = nil; strikes = {}
  end
end

-- ── sleep / lock ─────────────────────────────────────────────────────────────
function M.stopStreams()
  if twitch and twitch.closePip then pcall(twitch.closePip) end
  -- streamlink started by `tw` (its command line starts "<python> .../bin/streamlink
  -- --twitch-low-latency"), and the mpv it feeds. Anchored so it can't match a shell
  -- that merely mentions streamlink.
  hs.execute("for p in $(/usr/bin/pgrep -f '^[^ ]+ [^ ]+/bin/streamlink --twitch-low-latency'); do /usr/bin/pkill -P $p; /bin/kill $p; done")
end

local function blue(args)
  local out, ok = hs.execute(BLUEUTIL .. " " .. args .. " 2>&1")
  if not ok and out:find("access to Bluetooth") then
    print("power.lua: give Hammerspoon Bluetooth access (System Settings → Privacy & Security → Bluetooth)")
    return nil
  end
  return ok and out or nil
end

local function bluetoothOffIfIdle()
  if not hs.fs.attributes(BLUEUTIL) then return end
  local power, connected = blue("--power"), blue("--connected --format json")
  if power and connected and power:match("1") and connected:match("^%s*%[%s*%]%s*$") then
    blue("--power 0")
    hs.settings.set("power.bluetoothOffBySleep", true)   -- survives a Hammerspoon reload
  end
end

local function bluetoothRestore()
  if hs.settings.get("power.bluetoothOffBySleep") then
    blue("--power 1")
    hs.settings.set("power.bluetoothOffBySleep", nil)
  end
end

local W = hs.caffeinate.watcher
function M.onEvent(event)
  if event == W.systemWillSleep then
    M.stopStreams()
    bluetoothOffIfIdle()
  elseif event == W.screensDidLock then
    M.stopStreams()
  elseif event == W.systemDidWake or event == W.screensDidWake then
    bluetoothRestore()
  end
end
M.sleepWatcher = W.new(M.onEvent):start()

M.batteryWatcher = hs.battery.watcher.new(updateHogTimer):start()
updateHogTimer()
bluetoothRestore()   -- in case Hammerspoon restarted while Bluetooth was off

return M
