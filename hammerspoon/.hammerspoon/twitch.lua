-- Twitch: picker (ctrl+alt+t) + see-through picture-in-picture overlay.
--
-- Picker: type to filter favourites or any channel name.
--   ⏎ mpv (ad-free) · ⇧⏎ overlay · ⌘⏎ IINA · ⌥⏎ mpv + chat
--   ctrl+alt+return   swap: overlay → full mpv, or the stream in mpv → overlay
-- Overlay keys (size, opacity, corner, mute, close) are in pip.lua, shared with YouTube.
-- Also: drag the overlay with the mouse. From a terminal: `tw -p <channel>`.
--
-- The overlay is an hs.webview (WebKit plays Twitch's HLS natively), which is what
-- makes real transparency possible. Twitch ads do play here; mpv filters them.

local HOME = os.getenv("HOME")
local TW = HOME .. "/dotfiles/bin/tw"
local PIP_HTML = HOME .. "/.hammerspoon/pip.html"
local CURRENT = HOME .. "/.cache/tw/current"   -- written by `tw` when mpv starts
local PIP_QUALITY = "720p60,720p30,720p,best"
local PIP_QUALITY_BATTERY = "480p60,480p30,480p,best"   -- lighter stream when unplugged

local pip = require("pip")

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

-- ─── overlay (the window itself lives in pip.lua) ─────────────────────────────
local pipChannel = nil   -- the channel the overlay is showing, while it shows Twitch

local function streamUrl(channel, callback)
  local q = hs.battery.powerSource() == "Battery Power" and PIP_QUALITY_BATTERY or PIP_QUALITY
  tw({ "url", channel, q }, function(code, out)
    local url = (out or ""):match("(https?://%S+)")
    callback(code == 0 and url or nil)
  end)
end

local function showingTwitch() return pip.isOpen("twitch") and pipChannel ~= nil end

-- stream ended or the playlist token expired: get a fresh URL, or give up if offline
local function onDead()
  local ch = pipChannel
  streamUrl(ch, function(url)
    if not pip.isOpen("twitch") or pipChannel ~= ch then return end
    if url then pip.js(string.format("setSrc(%s)", pip.jsString(url)))
    else hs.alert.show(ch .. " went offline", 2); pip.close() end
  end)
end

function M.closePip() if showingTwitch() then pip.close() end end

function M.openPip(channel)
  channel = (channel or ""):lower():gsub("%s", "")
  if channel == "" then return end
  hs.alert.show("▶ " .. channel .. " (overlay)", 1)
  streamUrl(channel, function(url)
    if not url then hs.alert.show("twitch.tv/" .. channel .. " isn't live", 2); return end
    local page = readFile(PIP_HTML)
    if not page then hs.alert.show("missing " .. PIP_HTML, 2); return end
    page = page:gsub("__URL__", function() return url end)
    pipChannel = channel
    pip.open({ kind = "twitch", title = channel, html = page, kick = true, onDead = onDead })
  end)
end

-- overlay → mpv, or whatever mpv is playing → overlay
function M.swap()
  if showingTwitch() then
    local ch = pipChannel
    pip.close()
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
hs.hotkey.bind(mods, "return", M.swap)

-- for `tw -p` and `hs -c` (deferred so the CLI call returns at once)
function twitchPip(channel) hs.timer.doAfter(0, function() M.openPip(channel) end) end
function twitchPipState()
  if not showingTwitch() then return nil end
  local s = pip.state()
  s.channel = pipChannel
  return s
end
function twitchPipEval(code, cb)
  if not showingTwitch() then if cb then cb(nil) end return end
  pip.js(code, cb)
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
