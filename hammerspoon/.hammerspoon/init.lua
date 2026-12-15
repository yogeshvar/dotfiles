-- Hammerspoon: keyboard overlay that shows YOUR shortcuts on a picture of the keyboard.
--   ctrl+alt+/   this cheat sheet (opens on the tab that fits the app in front)
--   1-8          switch tab: AeroSpace · kitty · tmux · yazi · nvim · shell · Hammerspoon · Built
--                (Built = a short card of what you actually use; stays open until esc)
--   esc          close
--   ctrl+alt+t   Twitch picker: favourites + any channel
-- Data comes from ~/.cache/keys/keys.json (built by ~/dotfiles/bin/_internal/keys-gen from the real configs).

require("hs.ipc")   -- lets the `hs` command-line tool talk to Hammerspoon

local HOME = os.getenv("HOME")
local KEYS_JSON = HOME .. "/.cache/keys/keys.json"
local KEYS_GEN = HOME .. "/dotfiles/bin/_internal/keys-gen"
local HTML = HOME .. "/.hammerspoon/overlay.html"
local LAYERS = { "aerospace", "kitty", "tmux", "yazi", "nvim", "shell", "hammerspoon", "built" }

local function readFile(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

local function regenerate(callback)
  -- keys-gen needs Python 3.11+ (tomllib); macOS's /usr/bin/python3 is 3.9 and fails silently.
  local py = hs.fs.attributes("/opt/homebrew/bin/python3") and "/opt/homebrew/bin/python3" or "/usr/bin/python3"
  genTask = hs.task.new(py, function(code, _, err)
    if code ~= 0 then print("keys-gen failed: " .. tostring(err)) end
    if callback then callback() end
  end, { KEYS_GEN })
  genTask:start()
end

local overlay, modal = nil, hs.hotkey.modal.new()
local AUTO_CLOSE = 10  -- seconds; switching tabs restarts the countdown (the Built tab stays open)
local closeTimer = nil

local function hide()
  if closeTimer then closeTimer:stop(); closeTimer = nil end
  if overlay then overlay:delete(); overlay = nil end
  modal:exit()
end

local function restartTimer(layer)
  if closeTimer then closeTimer:stop(); closeTimer = nil end
  if layer == "built" then return end   -- for reading: stays until esc
  closeTimer = hs.timer.doAfter(AUTO_CLOSE, hide)
end

local function show()
  local data = readFile(KEYS_JSON)
  local page = readFile(HTML)
  if not data or not page then
    hs.alert.show("Building key list… try again in a second")
    regenerate()
    return
  end
  local front = hs.application.frontmostApplication()
  local bundle = front and front:bundleID() or ""
  local layer = (bundle == "net.kovidgoyal.kitty") and "tmux" or "aerospace"

  page = page:gsub("__KEYS__", function() return data end):gsub("__LAYER__", layer)

  local screen = hs.screen.mainScreen():frame()
  local w, h = math.min(1320, screen.w - 60), math.min(700, screen.h - 80)
  local rect = hs.geometry.rect(screen.x + (screen.w - w) / 2, screen.y + (screen.h - h) / 2, w, h)

  overlay = hs.webview.new(rect)
    :windowStyle({ "borderless", "nonactivating" })
    :level(hs.drawing.windowLevels.overlay)
    :transparent(true)
    :allowTextEntry(false)
    :html(page)
    :show()
  modal:enter()
  restartTimer()
end

modal:bind({}, "escape", hide)
for i, name in ipairs(LAYERS) do
  modal:bind({}, tostring(i), function()
    if overlay then
      overlay:evaluateJavaScript(string.format("setLayer(%q)", name))
      restartTimer(name)
    end
  end)
end

function keysOverlayIsOpen() return overlay ~= nil end

function toggleKeysOverlay()
  if overlay then hide() else show() end
end
hs.hotkey.bind({ "ctrl", "alt" }, "/", toggleKeysOverlay)

-- See-through PiP overlay (pip.lua), fed by Twitch (ctrl+alt+t) and YouTube (ctrl+alt+y)
twitch = require("twitch")
youtube = require("youtube")
power = require("power")   -- battery-saving automations (power.lua)
wallpaper = require("wallpaper")   -- Mt Fuji wallpaper that follows the time of day (wallpaper.lua)
herdr = require("herdr")   -- ctrl+alt+a opens herdr; notifies when an agent is blocked or done (herdr.lua)

-- Keep keys.json fresh: rebuild whenever one of the configs changes.
local watched = {
  HOME .. "/dotfiles/kitty/.config/kitty/",
  HOME .. "/dotfiles/tmux/",
  HOME .. "/dotfiles/aerospace/.config/aerospace/",
  HOME .. "/dotfiles/yazi/.config/yazi/",
  HOME .. "/dotfiles/hammerspoon/.hammerspoon/",
  HOME .. "/dotfiles/bin/",   -- Built tab: spots new or removed scripts
}
watchers = {}
for _, dir in ipairs(watched) do
  table.insert(watchers, hs.pathwatcher.new(dir, function() regenerate() end):start())
end

-- Reload this file automatically when it changes.
configWatcher = hs.pathwatcher.new(HOME .. "/.hammerspoon/", function(files)
  for _, f in ipairs(files) do
    if f:sub(-4) == ".lua" then hs.reload(); return end
  end
end):start()

regenerate()
hs.alert.show("Keyboard overlay ready: ctrl+alt+/", 1.5)
