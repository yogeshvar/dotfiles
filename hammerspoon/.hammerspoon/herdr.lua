-- herdr: one hotkey for the agent workspace, and a nudge when an agent needs you.
--   ctrl+alt+a        herdr on the team workspace (claude · codex · grok-a · grok-b), opening it if needed
--                     closing that window (or detaching) closes the team and stops its agents
--
-- Every few seconds this asks herdr (`herdr agent list`) for each agent's state. When an
-- agent goes to "blocked" (waiting on an approval or a question) or finishes a turn
-- (working -> done/idle), a macOS notification says so. Click it to jump to that pane.
-- No notification while the herdr window is in front: herdr shows it there already.
-- Nothing runs while herdr is not running beyond the one cheap check.

local HOME = os.getenv("HOME")
local HERDR = "/opt/homebrew/bin/herdr"
local TEAM = HOME .. "/dotfiles/bin/herdr-team"   -- builds or focuses the 2x2 agent workspace
local TITLE = "herdr"             -- kitty --title pins the window title, so we can find it
local POLL_AC, POLL_BATTERY = 4, 12   -- seconds between checks

local M = {}
local tasks, states, seeded = {}, {}, false

-- hs.task objects must stay referenced until they exit, or they get garbage-collected.
local function run(args, callback)
  local t
  t = hs.task.new(HERDR, function(code, out, err)
    tasks[t] = nil
    if callback then callback(code, out or "", err or "") end
  end, args)
  tasks[t] = true
  t:start()
end

local function herdrWindow()
  local kitty = hs.application.get("net.kovidgoyal.kitty")
  if not kitty then return nil end
  for _, w in ipairs(kitty:allWindows()) do
    if w:title() == TITLE then return w end
  end
  return nil
end

local function team()
  local t
  t = hs.task.new(TEAM, function(code, _, err)
    tasks[t] = nil
    if code ~= 0 then hs.alert.show("herdr-team: " .. (err or ""):gsub("%s+$", ""), 3) end
  end, {})
  tasks[t] = true
  t:start()
end

local function open()
  local w = herdrWindow()
  if w then w:focus(); team(); return end
  -- --attach runs herdr, builds or focuses the team, and closes the team when the window goes.
  hs.task.new("/usr/bin/open", nil, {
    "-na", "kitty", "--args", "--title", TITLE, "/bin/zsh", "-lc", "exec " .. TEAM .. " --attach",
  }):start()
end
M.open = open

local function focusAgent(paneId)
  open()
  if paneId then run({ "agent", "focus", paneId }) end
end

local function label(agent)
  local who = agent.name or agent.display_agent or agent.agent or "agent"
  local cwd = agent.foreground_cwd or agent.cwd
  if cwd then who = who .. " · " .. cwd:gsub("^" .. HOME, "~"):match("[^/]+$") end
  return who
end

local function notify(title, agent)
  local front = hs.window.frontmostWindow()
  if front and front:title() == TITLE then return end
  hs.notify.new(function() focusAgent(agent.pane_id) end, {
    title = title,
    informativeText = label(agent),
    soundName = hs.notify.defaultNotificationSound,
    withdrawAfter = 0,
  }):send()
end

local function check(agents)
  local seen = {}
  for _, agent in ipairs(agents) do
    local id, now = agent.pane_id, agent.agent_status
    if id and now then
      seen[id] = true
      local before = states[id]
      if seeded and before ~= now then
        if now == "blocked" then
          notify("Agent needs you", agent)
        elseif before == "working" and (now == "done" or now == "idle") then
          notify("Agent finished", agent)
        end
      end
      states[id] = now
    end
  end
  for id in pairs(states) do
    if not seen[id] then states[id] = nil end
  end
  seeded = true
end

local busy = false
local function poll()
  if busy then return end
  busy = true
  run({ "agent", "list" }, function(code, out)
    busy = false
    if code ~= 0 then        -- server not running: forget states, start fresh next time
      states, seeded = {}, false
      return
    end
    local ok, doc = pcall(hs.json.decode, out)
    local agents = ok and doc and doc.result and doc.result.agents
    if type(agents) == "table" then check(agents) end
  end)
end

local function interval()
  return hs.battery.powerSource() == "Battery Power" and POLL_BATTERY or POLL_AC
end

local every = nil
local function schedule()
  if every == interval() then return end
  every = interval()
  if M.timer then M.timer:stop() end
  M.timer = hs.timer.doEvery(every, poll)
end

schedule()
M.power = hs.battery.watcher.new(schedule):start()

hs.hotkey.bind({ "ctrl", "alt" }, "a", open)

return M
