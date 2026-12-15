-- See-through picture-in-picture overlay, shared by Twitch (twitch.lua) and YouTube (youtube.lua).
--
-- One borderless hs.webview at the floating window level, on every Space. AeroSpace
-- doesn't manage it, so it stays on screen on every workspace. Übersicht can't do this:
-- its widgets live on the desktop layer, under every window.
--
-- Keys (only active while the overlay is open):
--   ctrl+alt+p        expand ↔ shrink back to its corner
--   ctrl+alt+[ / ]    more see-through / more solid
--   ctrl+alt+o        next corner
--   ctrl+alt+m        mute
--   ctrl+alt+x        close
-- Each source can add its own keys (opts.keys); they are on only while it is showing.
--
-- pip.open{ kind=, title=, html=, baseURL=, kick=, onDead=, onMessage=, keys= }
--   html      the page to show; it posts { type = "drag" | "dead" | "title", ... } to `pip`
--   baseURL   gives the page an origin (YouTube refuses embeds from a page without one)
--   kick      call the page's kick() every 2s (resume after WebKit's autoplay block)

local M = {}

local cur = nil   -- { view, uc, kind, title, corner, expanded, alpha, muted, kicker, opts }
local CORNERS = { "br", "bl", "tl", "tr" }
local baseKeys = {}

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

function M.jsString(s) return (string.format("%q", s or ""):gsub("\\\n", "\\n")) end

function M.js(code, cb)
  if not cur then if cb then cb(nil) end return end
  -- like html(), evaluateJavaScript() rejects an explicit nil
  if cb then cur.view:evaluateJavaScript(code, cb) else cur.view:evaluateJavaScript(code) end
end

function M.isOpen(kind) return cur ~= nil and (kind == nil or cur.kind == kind) end
function M.current() return cur and { kind = cur.kind, title = cur.title } or nil end
function M.view() return cur and cur.view or nil end

local function showInfo()
  if not cur then return end
  M.js(string.format("info(%s)", M.jsString(string.format("%s  ·  %d%%%s", cur.title or "",
    math.floor(cur.alpha * 100 + 0.5), cur.muted and "  ·  muted" or ""))))
end

-- hs.webview:html() rejects an explicit nil base URL, so only pass one when there is one
local function load(view, opts)
  if opts.baseURL then view:html(opts.html, opts.baseURL) else view:html(opts.html) end
  return view
end

local function setKeys(list, on)
  for _, k in ipairs(list or {}) do if on then k:enable() else k:disable() end end
end

function M.close()
  if not cur then return end
  if cur.kicker then cur.kicker:stop() end
  setKeys(cur.opts.keys, false)
  setKeys(baseKeys, false)
  cur.view:delete()
  cur = nil
end

local function onMessage(msg)
  if not cur then return end
  local body = msg.body or {}
  if body.type == "drag" then
    local f = cur.view:frame()
    cur.view:topLeft({ x = f.x + body.dx, y = f.y + body.dy })
  elseif body.type == "close" then
    M.close(); return
  elseif body.type == "title" and body.title then
    cur.title = body.title
  elseif body.type == "dead" and cur.opts.onDead then
    cur.opts.onDead()
  end
  if cur and cur.opts.onMessage then cur.opts.onMessage(body) end
end

-- Keep the overlay on its own page. A click on a link inside the player (YouTube logo,
-- title, "watch on YouTube") would otherwise load youtube.com here or open a stray
-- window Hammerspoon can't close. Those links go to the default browser instead.
local function isOurPage(url)
  return url == nil or url == "" or url == "about:blank" or url:match("^https://localhost/") ~= nil
end

local function policy(action, _, nav)
  local req = nav and nav.request or {}
  local url = req.URL
  if action == "newWindow" then
    if url and url ~= "" then hs.urlevent.openURL(url) end
    return false
  end
  if action == "navigationAction" then
    local main = nav.targetFrame and nav.targetFrame.mainFrame
    if main and not isOurPage(url) then
      hs.urlevent.openURL(url)
      return false
    end
  end
  return true
end

local function startKicker()
  if cur.kicker then cur.kicker:stop(); cur.kicker = nil end
  if not cur.opts.kick then return end
  -- WebKit refuses autoplay-with-sound from the page, but play() sent from here is
  -- allowed. Nudge it now and keep nudging, so a paused stream resumes.
  cur.kicker = hs.timer.doEvery(2, function() M.js("window.kick && kick()") end)
  hs.timer.doAfter(0.7, function() M.js("window.kick && kick()") end)
end

function M.open(opts)
  if cur then
    -- reuse the open overlay, keep its size, place and opacity
    setKeys(cur.opts.keys, false)
    cur.opts, cur.kind, cur.title, cur.muted = opts, opts.kind, opts.title, false
    load(cur.view, opts)
  else
    local uc = hs.webview.usercontent.new("pip"):setCallback(onMessage)
    local corner = "br"
    local view = hs.webview.new(smallFrame(corner), {}, uc)
      :windowStyle({ "borderless", "nonactivating" })
      :level(hs.drawing.windowLevels.floating)
      :behaviorAsLabels({ "canJoinAllSpaces", "stationary" })
      :shadow(true)
      :alpha(0.9)
      :allowNewWindows(false)
      :policyCallback(policy)
    load(view, opts):show()
    cur = { view = view, uc = uc, kind = opts.kind, title = opts.title, corner = corner,
            expanded = false, alpha = 0.9, muted = false, opts = opts }
    setKeys(baseKeys, true)
  end
  setKeys(opts.keys, true)
  startKicker()
  hs.timer.doAfter(1, showInfo)
end

function M.toggleSize()
  if not cur then return end
  cur.expanded = not cur.expanded
  cur.view:frame(cur.expanded and bigFrame() or smallFrame(cur.corner))
end

function M.nextCorner()
  if not cur then return end
  local i = 1
  for n, c in ipairs(CORNERS) do if c == cur.corner then i = n end end
  cur.corner = CORNERS[i % #CORNERS + 1]
  cur.expanded = false
  cur.view:frame(smallFrame(cur.corner))
end

function M.changeOpacity(delta)
  if not cur then return end
  cur.alpha = math.max(0.3, math.min(1.0, cur.alpha + delta))
  cur.view:alpha(cur.alpha)
  showInfo()
end

function M.toggleMute()
  if not cur then return end
  cur.muted = not cur.muted
  M.js(string.format("setMuted(%s)", cur.muted and "true" or "false"))
  showInfo()
end

function M.state()
  if not cur then return nil end
  return { kind = cur.kind, title = cur.title, alpha = cur.view:alpha(), frame = cur.view:frame(),
           expanded = cur.expanded, corner = cur.corner }
end

local mods = { "ctrl", "alt" }
baseKeys = {
  hs.hotkey.new(mods, "p", M.toggleSize),
  hs.hotkey.new(mods, "[", function() M.changeOpacity(-0.15) end, nil, function() M.changeOpacity(-0.15) end),
  hs.hotkey.new(mods, "]", function() M.changeOpacity(0.15) end, nil, function() M.changeOpacity(0.15) end),
  hs.hotkey.new(mods, "o", M.nextCorner),
  hs.hotkey.new(mods, "m", M.toggleMute),
  hs.hotkey.new(mods, "x", M.close),
}

-- Close it before a reload; an overlay left over from the old config can't be reached.
local prevShutdown = hs.shutdownCallback
hs.shutdownCallback = function()
  M.close()
  if prevShutdown then prevShutdown() end
end

-- for `hs -c`
function pipState() return M.state() end

return M
