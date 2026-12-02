-- Twitch: picker (ctrl+alt+t) + see-through picture-in-picture overlay.
--
-- Picker: type to filter favourites or any channel name.
--   ⏎ mpv (ad-free) · ⇧⏎ overlay · ⌘⏎ IINA · ⌥⏎ mpv + chat
-- Overlay keys (only active while the overlay is open):
--   ctrl+alt+p        overlay: expand ↔ shrink back to its corner
--   ctrl+alt+[        overlay: more see-through
--   ctrl+alt+]        overlay: more solid
--   ctrl+alt+o        overlay: next corner
--   ctrl+alt+m        overlay: mute
--   ctrl+alt+x        overlay: close
--   ctrl+alt+return   swap: overlay → full mpv, or the stream in mpv → overlay
-- Also: drag the overlay with the mouse. From a terminal: `tw -p <channel>`.
--
-- The overlay is an hs.webview (WebKit plays Twitch's HLS natively), which is what
-- makes real transparency possible. AeroSpace doesn't manage it, so it stays on
-- screen on every workspace. Twitch ads do play here; mpv filters them.

local HOME = os.getenv("HOME")
local TW = HOME .. "/dotfiles/bin/tw"
local PIP_HTML = HOME .. "/.hammerspoon/pip.html"
local CURRENT = HOME .. "/.cache/tw/current"   -- written by `tw` when mpv starts
local PIP_QUALITY = "720p60,720p30,720p,best"
local PIP_QUALITY_BATTERY = "480p60,480p30,480p,best"   -- lighter stream when unplugged

local M = {}

local function readFile(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

-- Run `tw` with args. Tasks are kept referenced until they exit: an unreferenced
-- hs.task gets garbage-collected and its process killed (that broke the swap key).
local tasks = {}
local function tw(args, callback)
  local t
  t = hs.task.new(TW, function(code, out, err)
    tasks[t] = nil
    if callback then callback(code, out, err) end
  end, args)
  tasks[t] = true
  t:start()
  return t
end

-- Start playback detached, so mpv/IINA survive a Hammerspoon reload.
local function twDetached(args)
  local t
  t = hs.task.new("/bin/sh", function() tasks[t] = nil end,
    { "-c", 'nohup "$0" "$@" </dev/null >/dev/null 2>&1 &', TW, table.unpack(args) })
  tasks[t] = true
  t:start()
end

local function jsString(s) return (string.format("%q", s or ""):gsub("\\\n", "\\n")) end

-- ─── overlay ──────────────────────────────────────────────────────────────────
local pip = nil   -- { view, channel, corner, expanded, alpha, muted }
local CORNERS = { "br", "bl", "tl", "tr" }
local pipKeys = {}

local function smallFrame(corner)
  local s = hs.screen.mainScreen():frame()
  local w = math.floor(s.w * 0.26)
  local h = math.floor(w * 9 / 16)
  local m = 16
  local x = corner:sub(2, 2) == "l" and s.x + m or s.x + s.w - w - m
  local y = corner:sub(1, 1) == "t" and s.y + m or s.y + s.h - h - m
  return hs.geometry.rect(x, y, w, h)
end

local function bigFrame()
  local s = hs.screen.mainScreen():frame()
  local w = math.floor(s.w * 0.70)
  local h = math.floor(w * 9 / 16)
  if h > s.h * 0.85 then h = math.floor(s.h * 0.85); w = math.floor(h * 16 / 9) end
  return hs.geometry.rect(s.x + (s.w - w) / 2, s.y + (s.h - h) / 2, w, h)
end

local function js(code)
  if pip then pip.view:evaluateJavaScript(code) end
end

local function showInfo()
  js(string.format("info(%s)", jsString(string.format("%s  ·  %d%%%s", pip.channel,
    math.floor(pip.alpha * 100 + 0.5), pip.muted and "  ·  muted" or ""))))
end

local function streamUrl(channel, callback)
  local q = hs.battery.powerSource() == "Battery Power" and PIP_QUALITY_BATTERY or PIP_QUALITY
  tw({ "url", channel, q }, function(code, out)
    local url = (out or ""):match("(https?://%S+)")
    callback(code == 0 and url or nil)
  end)
end

local function setPipKeys(on)
  for _, k in ipairs(pipKeys) do if on then k:enable() else k:disable() end end
end

function M.closePip()
  if not pip then return end
  if pip.kicker then pip.kicker:stop() end
  pip.view:delete()
  pip = nil
  setPipKeys(false)
end

local function onMessage(msg)
  if not pip then return end
  local body = msg.body or {}
  if body.type == "drag" then
    local f = pip.view:frame()
    pip.view:topLeft({ x = f.x + body.dx, y = f.y + body.dy })
  elseif body.type == "dead" then
    -- stream ended or the playlist token expired: get a fresh URL, or give up if offline
    local ch = pip.channel
    streamUrl(ch, function(url)
      if not pip or pip.channel ~= ch then return end
      if url then js(string.format("setSrc(%s)", jsString(url)))
      else hs.alert.show(ch .. " went offline", 2); M.closePip() end
    end)
  end
end

function M.openPip(channel)
  channel = (channel or ""):lower():gsub("%s", "")
  if channel == "" then return end
  hs.alert.show("▶ " .. channel .. " (overlay)", 1)
  streamUrl(channel, function(url)
    if not url then hs.alert.show("twitch.tv/" .. channel .. " isn't live", 2); return end
    local page = readFile(PIP_HTML)
    if not page then hs.alert.show("missing " .. PIP_HTML, 2); return end
    page = page:gsub("__URL__", function() return url end)

    if pip then
      -- reuse the open overlay, keep its size, place and opacity
      pip.channel = channel
      pip.view:html(page)
      showInfo()
      return
    end

    local uc = hs.webview.usercontent.new("tw"):setCallback(onMessage)
    local corner = "br"
    local view = hs.webview.new(smallFrame(corner), {}, uc)
      :windowStyle({ "borderless", "nonactivating" })
      :level(hs.drawing.windowLevels.floating)
      :behaviorAsLabels({ "canJoinAllSpaces", "stationary" })
      :shadow(true)
      :alpha(0.9)
      :html(page)
      :show()
    pip = { view = view, channel = channel, corner = corner, expanded = false, alpha = 0.9, muted = false, uc = uc }
    -- WebKit refuses autoplay-with-sound from the page, but play() sent from here is
    -- allowed. Nudge it now and keep nudging, so a paused live stream resumes.
    pip.kicker = hs.timer.doEvery(2, function() js("window.kick && kick()") end)
    hs.timer.doAfter(0.7, function() js("window.kick && kick()") end)
    setPipKeys(true)
    hs.timer.doAfter(1, function() if pip then showInfo() end end)
  end)
end

function M.togglePipSize()
  if not pip then return end
  pip.expanded = not pip.expanded
  pip.view:frame(pip.expanded and bigFrame() or smallFrame(pip.corner))
end

function M.nextCorner()
  if not pip then return end
  local i = 1
  for n, c in ipairs(CORNERS) do if c == pip.corner then i = n end end
  pip.corner = CORNERS[i % #CORNERS + 1]
  pip.expanded = false
  pip.view:frame(smallFrame(pip.corner))
end

function M.changeOpacity(delta)
  if not pip then return end
  pip.alpha = math.max(0.3, math.min(1.0, pip.alpha + delta))
  pip.view:alpha(pip.alpha)
  showInfo()
end

function M.toggleMute()
  if not pip then return end
  pip.muted = not pip.muted
  js(string.format("setMuted(%s)", pip.muted and "true" or "false"))
  showInfo()
end

-- overlay → mpv, or whatever mpv is playing → overlay
function M.swap()
  if pip then
    local ch = pip.channel
    M.closePip()
    twDetached({ ch })
    hs.alert.show("▶ " .. ch .. " (mpv)", 1)
    return
  end
  -- mpv started from the command line has no bundle id, so fall back to its name
  local mpv = hs.application.get("io.mpv") or hs.application.get("mpv")
  local ch = (readFile(CURRENT) or ""):match("%S+")
  if not mpv or not ch then hs.alert.show("nothing playing to swap", 1.5); return end
  mpv:kill()
  M.openPip(ch)
end

local mods = { "ctrl", "alt" }
pipKeys = {
  hs.hotkey.new(mods, "p", M.togglePipSize),
  hs.hotkey.new(mods, "[", function() M.changeOpacity(-0.15) end, nil, function() M.changeOpacity(-0.15) end),
  hs.hotkey.new(mods, "]", function() M.changeOpacity(0.15) end, nil, function() M.changeOpacity(0.15) end),
  hs.hotkey.new(mods, "o", M.nextCorner),
  hs.hotkey.new(mods, "m", M.toggleMute),
  hs.hotkey.new(mods, "x", M.closePip),
}
hs.hotkey.bind(mods, "return", M.swap)

-- for `tw -p` and `hs -c` (deferred so the CLI call returns at once)
function twitchPip(channel) hs.timer.doAfter(0, function() M.openPip(channel) end) end
function twitchPipState()
  if not pip then return nil end
  return { channel = pip.channel, alpha = pip.view:alpha(), frame = pip.view:frame(), expanded = pip.expanded, corner = pip.corner }
end
function twitchPipEval(code, cb)
  if not pip then if cb then cb(nil) end return end
  pip.view:evaluateJavaScript(code, cb)
end

-- ─── picker: ctrl+alt+t ───────────────────────────────────────────────────────
local twChooser, twRows = nil, {}

local function twRow(ch, live, game, title)
  return {
    text = (live and "● " or "   ") .. ch,
    subText = live and ((game ~= "" and game .. "  ·  " or "") .. title) or "offline",
    channel = ch,
  }
end

local function twRefresh()
  tw({ "ls" }, function(_, out)
    local rows = {}
    for line in (out or ""):gmatch("[^\n]+") do
      local ch, state, game, title = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
      if ch then table.insert(rows, twRow(ch, state == "live", game, title)) end
    end
    twRows = rows
    if twChooser and twChooser:query() == "" then twChooser:choices(twRows) end
  end)
end

local function twPlay(choice)
  if not choice or (choice.channel or "") == "" then return end
  local m = hs.eventtap.checkKeyboardModifiers()
  if m.shift then M.openPip(choice.channel); return end
  local args = {}
  if m.cmd then table.insert(args, "-i") end
  if m.alt then table.insert(args, "-c") end
  table.insert(args, choice.channel)
  twDetached(args)
  hs.alert.show("▶ twitch.tv/" .. choice.channel, 1)
end

twChooser = hs.chooser.new(twPlay)
  :placeholderText("Twitch channel…   ⏎ mpv · ⇧⏎ overlay · ⌘⏎ IINA · ⌥⏎ +chat")
  :searchSubText(true)
  :queryChangedCallback(function(q)
    local rows = {}
    q = q:gsub("%s", ""):lower()
    if q ~= "" then
      local exact = false
      for _, r in ipairs(twRows) do if r.channel == q then exact = true end end
      if not exact then table.insert(rows, { text = "▶  " .. q, subText = "watch twitch.tv/" .. q, channel = q }) end
    end
    for _, r in ipairs(twRows) do
      if q == "" or r.channel:find(q, 1, true) or (r.subText or ""):lower():find(q, 1, true) then
        table.insert(rows, r)
      end
    end
    twChooser:choices(rows)
  end)

function twitchPicker()
  if #twRows == 0 then
    twChooser:choices({ { text = "checking who's live…", subText = "type a channel name to watch anything", channel = "" } })
  end
  twChooser:query(""):show()
  twRefresh()
end
hs.hotkey.bind(mods, "t", twitchPicker)

return M
