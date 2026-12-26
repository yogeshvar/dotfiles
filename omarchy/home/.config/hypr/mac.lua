-- Mac keys and look for Hyprland, on top of Omarchy's defaults.
-- alt = windows (AeroSpace's keys, see aerospace.toml) · super = cmd · ctrl-a = tmux
--
-- omarchy/setup adds two lines to ~/.config/hypr/hyprland.lua:
--   require("hypr.mac")          before Omarchy's defaults, so it can see their bindings
--   require("hypr.mac").apply()  after your own files, before Omarchy's toggles

local M = {}
local DOTFILES = os.getenv("HOME") .. "/dotfiles"

-- Omarchy's Super bindings by key, so the ones kitty needs can be switched off while it has focus.
local super_binds = {}
local hl_bind = hl.bind
hl.bind = function(keys, ...)
  local bind = hl_bind(keys, ...)
  if keys:match("^SUPER") then
    super_binds[keys] = super_binds[keys] or {}
    table.insert(super_binds[keys], bind)
  end
  return bind
end

-- ⌘ keys kitty.conf uses that Omarchy also binds. Super + C/V already copy and paste, and
-- Super + 1-9 and Super + Return keep Omarchy's meaning.
local KITTY_KEYS = {
  "SUPER + W", "SUPER + T", "SUPER + F", "SUPER + O", "SUPER + K", "SUPER + A", "SUPER + S", "SUPER + G",
  "SUPER + comma", "SUPER + SLASH", "SUPER + code:20", "SUPER + code:21",
  "SUPER + SHIFT + F", "SUPER + SHIFT + D", "SUPER + SHIFT + O", "SUPER + SHIFT + M",
  "SUPER + SHIFT + P", "SUPER + SHIFT + E", "SUPER + SHIFT + W", "SUPER + SHIFT + Y",
}

local function kitty_keys_follow_focus()
  local function update(window)
    local enabled = not (window and window.class == "kitty")
    for _, keys in ipairs(KITTY_KEYS) do
      for _, bind in ipairs(super_binds[keys] or {}) do
        -- Hyprland 0.56 crashes on a handle whose binding was removed.
        if tostring(bind) ~= "HL.Keybind(expired)" then
          bind:set_enabled(enabled)
        end
      end
    end
  end

  hl.on("window.active", update)
  update(hl.get_active_window())
end

-- Alt + S: every window full size, one on top of the other, like AeroSpace's accordion.
local function stacked()
  local workspace = hl.get_active_workspace()
  return workspace ~= nil and workspace.tiled_layout == "monocle"
end

local function set_layout(layout)
  return function()
    local workspace = hl.get_active_workspace()
    if workspace and workspace.id > 0 then
      hl.workspace_rule({ workspace = tostring(workspace.id), layout = layout })
    end
  end
end

local function focus(direction, stack_message)
  return function()
    hl.dispatch(stacked() and hl.dsp.layout(stack_message) or hl.dsp.focus({ direction = direction }))
  end
end

local function resize(x, y)
  return hl.dsp.window.resize({ x = x, y = y, relative = true })
end

-- A script from ~/dotfiles/bin in a floating kitty window.
local function popup(script)
  return o.launch("kitty --class TUI.float -e " .. o.shell_quote(DOTFILES .. "/bin/" .. script))
end

local function window_keys()
  local directions = {
    { key = "H", name = "left", dir = "l", stack = "cycleprev", x = -1, y = 0 },
    { key = "J", name = "down", dir = "d", stack = "cyclenext", x = 0, y = 1 },
    { key = "K", name = "up", dir = "u", stack = "cycleprev", x = 0, y = -1 },
    { key = "L", name = "right", dir = "r", stack = "cyclenext", x = 1, y = 0 },
  }

  for _, d in ipairs(directions) do
    o.rebind("ALT + " .. d.key, "Focus " .. d.name, focus(d.dir, d.stack))
    o.rebind("ALT + SHIFT + " .. d.key, "Move window " .. d.name, hl.dsp.window.move({ direction = d.dir }))
    o.rebind("ALT + CTRL + " .. d.key, "Resize " .. d.name, resize(d.x * 40, d.y * 40), { repeating = true })
  end
  o.rebind("ALT + code:20", "Shrink window", resize(-50, 0), { repeating = true })
  o.rebind("ALT + code:21", "Grow window", resize(50, 0), { repeating = true })

  -- Alt + Shift + R, then h/j/k/l as often as you like; esc or enter to finish.
  o.rebind("ALT + SHIFT + R", "Resize mode", hl.dsp.submap("resize"))
  hl.define_submap("resize", function()
    for _, d in ipairs(directions) do
      hl.bind(d.key, resize(d.x * 50, d.y * 50), { repeating = true })
    end
    hl.bind("ESCAPE", hl.dsp.submap("reset"))
    hl.bind("RETURN", hl.dsp.submap("reset"))
  end)

  o.rebind("ALT + E", "Even split", hl.dsp.layout("splitratio exact 1"))
  o.rebind("ALT + R", "Rotate split", hl.dsp.layout("togglesplit"))
  o.rebind("ALT + SLASH", "Rotate split", hl.dsp.layout("togglesplit"))
  o.rebind("ALT + S", "Stack windows", set_layout("monocle"))
  o.rebind("ALT + comma", "Stack windows", set_layout("monocle"))
  o.rebind("ALT + B", "Back to tiles", set_layout("dwindle"))
  o.rebind("ALT + F", "Float or tile window", hl.dsp.window.float({ action = "toggle" }))
  o.rebind("ALT + SHIFT + SPACE", "Full screen", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
  o.rebind("ALT + SHIFT + Q", "Close window", hl.dsp.window.close())
  o.rebind("ALT + SHIFT + B", "Hide or show the bar", "omarchy-toggle-bar")
end

local function workspace_keys()
  for workspace = 1, 9 do
    local key = "code:" .. (workspace + 9)
    o.rebind("ALT + " .. key, "Switch to workspace " .. workspace, o.workspaces.focus(workspace))
    o.rebind("ALT + SHIFT + " .. key, "Move window to workspace " .. workspace, o.workspaces.move_window(workspace))
    if workspace <= 5 then
      o.rebind("ALT + CTRL + " .. key, "Move window to workspace " .. workspace, o.workspaces.move_window(workspace))
    end
  end
  o.rebind("ALT + LEFT", "Previous workspace", hl.dsp.focus({ workspace = "m-1" }))
  o.rebind("ALT + RIGHT", "Next workspace", hl.dsp.focus({ workspace = "m+1" }))
  o.rebind("ALT + TAB", "Former workspace", hl.dsp.focus({ workspace = "previous_per_monitor" }))
  o.rebind("ALT + SHIFT + TAB", "Move workspace to next monitor", o.workspaces.move_to_monitor("+1"))
end

local function app_keys()
  o.rebind("ALT + RETURN", "Terminal", o.launch_terminal())
  o.rebind("ALT + GRAVE", "Drop-down terminal", o.launch("kitten quick-access-terminal"))
  o.rebind("ALT + W", "Browser (qutebrowser)", { launch = "qutebrowser", focus = "org.qutebrowser.qutebrowser" })
  o.rebind("ALT + O", "Obsidian", { launch = "obsidian", focus = "^obsidian$" })
  o.rebind("CTRL + ALT + T", "Twitch", popup("tw"))
  o.rebind("CTRL + ALT + SLASH", "Cheat sheet", popup("keys"))
end

local function input_and_look()
  -- Caps Lock is Control. This replaces Omarchy's Shift + Caps Lock compose key.
  local options = {}
  for option in (hl.get_config("input.kb_options") or ""):gmatch("[^,]+") do
    if option ~= "omarchy:shift_caps_compose" and option ~= "ctrl:nocaps" then
      table.insert(options, option)
    end
  end
  table.insert(options, "ctrl:nocaps")

  hl.config({
    input = {
      kb_options = table.concat(options, ","),
      repeat_rate = 33, -- KeyRepeat 2 in macos/defaults.sh
      repeat_delay = 225, -- InitialKeyRepeat 15
    },
    -- The border's purple to pink comes from the dracula theme.
    general = { gaps_in = 5, gaps_out = 10, border_size = 3 },
    decoration = {
      rounding = 10,
      blur = { enabled = true, size = 8, passes = 2 },
    },
    animations = { enabled = false },
  })
end

-- The same apps on the same workspaces as aerospace.toml.
local function app_workspaces()
  o.window(o.chromium_browsers, { workspace = "2" })
  o.window("org.qutebrowser.qutebrowser", { workspace = "2" })
  o.window("(org.telegram.desktop|discord|teams-for-linux)", { workspace = "3" })
  o.window("mpv", { workspace = "4", float = true })
  o.window("obsidian", { workspace = "5" })
  o.window("(steam|com.moonlight_stream.Moonlight)", { workspace = "6" })
end

function M.apply()
  input_and_look()
  window_keys()
  workspace_keys()
  app_keys()
  app_workspaces()
  kitty_keys_follow_focus()
end

return M
