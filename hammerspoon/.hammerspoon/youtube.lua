-- YouTube in the see-through PiP overlay (pip.lua).
--
--   ctrl+alt+y        YouTube: your Home feed, other feeds, search
--   ctrl+alt+space    YouTube overlay: play / pause
--   ctrl+alt+, / .    YouTube overlay: back / forward 10s
-- The picker opens on your account's Home feed (recommendations); rows at the bottom
-- switch to Subscriptions, Watch later, Liked, History. Typing searches; a pasted link
-- plays. Your login comes from Safari via `yt cookies` (see bin/yt).
-- In the picker: ⏎ overlay · ⇧⏎ mpv (ad-free). Drag the overlay by its top edge;
-- the rest of it is YouTube's own player (seek bar, captions, quality).
-- From a terminal: `yt <link or search>`. In qutebrowser: `,p`.
--
-- The page embeds YouTube's player. It is loaded with a https://localhost/ base URL
-- because YouTube refuses embeds from a page with no origin (error 152/153).

local pip = require("pip")

local HOME = os.getenv("HOME")
local PAGE = HOME .. "/.hammerspoon/pip-youtube.html"
local BREW = "/opt/homebrew/bin"
local YT = HOME .. "/dotfiles/bin/yt"

local M = {}

local function readFile(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

-- Tasks are kept referenced until they exit, or they get garbage-collected (see twitch.lua).
local tasks = {}
local function run(cmd, args, callback)
  local t
  t = hs.task.new(cmd, function(code, out, err)
    tasks[t] = nil
    if callback then callback(code, out, err) end
  end, args)
  tasks[t] = true
  t:start()
  return t
end

-- "90", "90s", "1m30s", "1h2m3s" → seconds
local function seconds(t)
  if not t or t == "" then return nil end
  if t:match("^%d+$") then return tonumber(t) end
  local n = 0
  for v, u in t:gmatch("(%d+)([hms])") do
    n = n + tonumber(v) * ({ h = 3600, m = 60, s = 1 })[u]
  end
  return n > 0 and n or nil
end

-- A link or a bare video id → { id, list, start, url }, or nil if it isn't YouTube.
function M.parse(s)
  s = (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if s == "" then return nil end
  local id, list
  if s:match("^[%w_-]+$") and #s == 11 then
    id = s
  elseif s:find("youtu%.?be") then
    id = s:match("youtu%.be/([%w_-]+)")
      or s:match("[?&]v=([%w_-]+)")
      or s:match("/shorts/([%w_-]+)")
      or s:match("/live/([%w_-]+)")
      or s:match("/embed/([%w_-]+)")
    list = s:match("[?&]list=([%w_-]+)")
  end
  if not id and not list then return nil end
  local start = seconds(s:match("[?&#]t=([%dhms]+)") or s:match("[?&]start=(%d+)"))
  local url = id and ("https://www.youtube.com/watch?v=" .. id .. (list and "&list=" .. list or ""))
    or ("https://www.youtube.com/playlist?list=" .. list)
  return { id = id, list = list, start = start, url = url }
end

local ytKeys = {}

function M.open(input)
  local v = M.parse(input)
  if not v then hs.alert.show("not a YouTube link: " .. tostring(input), 2); return end
  local page = readFile(PAGE)
  if not page then hs.alert.show("missing " .. PAGE, 2); return end
  local cfg = hs.json.encode({ id = v.id or "", list = v.list or "", start = v.start or 0 })
  page = page:gsub("__CFG__", function() return cfg end)
  pip.open({ kind = "youtube", title = "YouTube", html = page, baseURL = "https://localhost/",
             kick = true, keys = ytKeys })
end

-- Play in mpv instead (no ads; mpv uses yt-dlp itself). Detached, so it survives a reload.
function M.mpv(input)
  local v = M.parse(input)
  local url = v and v.url or input
  local t
  t = hs.task.new("/bin/sh", function() tasks[t] = nil end,
    { "-c", 'PATH="$0:$PATH" nohup mpv "$1" </dev/null >/dev/null 2>&1 &', BREW, url })
  tasks[t] = true
  t:start()
  hs.alert.show("▶ mpv", 1)
end

local mods = { "ctrl", "alt" }
ytKeys = {
  hs.hotkey.new(mods, "space", function() pip.js('ytCmd("toggle")') end),
  hs.hotkey.new(mods, ",", function() pip.js('ytCmd("seek", -10)') end, nil,
    function() pip.js('ytCmd("seek", -10)') end),
  hs.hotkey.new(mods, ".", function() pip.js('ytCmd("seek", 10)') end, nil,
    function() pip.js('ytCmd("seek", 10)') end),
}

-- ─── picker: ctrl+alt+y ───────────────────────────────────────────────────────
-- Opens on your Home feed (your account's recommendations, via `yt feed`). Rows at the
-- bottom switch to your other feeds. Typing searches; a pasted link plays.
local FEEDS = {
  { name = "home",    label = "Home" },
  { name = "subs",    label = "Subscriptions" },
  { name = "later",   label = "Watch later" },
  { name = "liked",   label = "Liked" },
  { name = "history", label = "History" },
}
local function feedLabel(name)
  for _, f in ipairs(FEEDS) do if f.name == name then return f.label end end
  return name
end

local chooser
local feed = "home"                 -- the feed the empty query shows
local feedRows = {}                 -- feed name → rows
local feedTask, feedError = nil, nil
local results = {}                  -- rows from the last search
local searchTask, searchTimer, searchedFor = nil, nil, nil
local thumbs = {}                   -- video id → hs.image (or false while loading)
local redrawTimer = nil

-- `yt feed` / `yt find` output → chooser rows
local function parseRows(out)
  local rows = {}
  for line in (out or ""):gmatch("[^\n]+") do
    local id, title, channel, dur, live = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
    if id and id ~= "" and id ~= "NA" then
      local sub = {}
      if channel ~= "" and channel ~= "NA" then table.insert(sub, channel) end
      if live == "is_live" then table.insert(sub, "● live")
      elseif dur ~= "" and dur ~= "NA" then table.insert(sub, dur) end
      table.insert(rows, { text = title, subText = table.concat(sub, "  ·  "), url = id, vid = id })
    end
  end
  return rows
end

local function feedSwitchRows()
  local rows = {}
  for _, f in ipairs(FEEDS) do
    if f.name ~= feed then
      table.insert(rows, { text = f.label .. "  ›", subText = "switch to your " .. f.label:lower(), feed = f.name })
    end
  end
  return rows
end

local redraw   -- defined below; thumbnails call it when they arrive

-- Thumbnails load in the background; rows show without them until then.
local function withThumbs(rows)
  for _, r in ipairs(rows) do
    if r.vid then
      local img = thumbs[r.vid]
      if img then
        r.image = img
      elseif img == nil then
        thumbs[r.vid] = false
        hs.image.imageFromURL("https://i.ytimg.com/vi/" .. r.vid .. "/mqdefault.jpg", function(im)
          thumbs[r.vid] = im or false
          if im and not redrawTimer then
            redrawTimer = hs.timer.doAfter(0.25, function() redrawTimer = nil; redraw() end)
          end
        end)
      end
    end
  end
  return rows
end

local function emptyRows()
  local rows = {}
  local list = feedRows[feed]
  if list and #list > 0 then
    for _, r in ipairs(list) do table.insert(rows, r) end
  elseif feedError then
    table.insert(rows, { text = "couldn't load your " .. feedLabel(feed):lower(), subText = feedError, url = "" })
  else
    table.insert(rows, { text = "loading your YouTube " .. feedLabel(feed):lower() .. "…", subText = "", url = "" })
  end
  for _, r in ipairs(feedSwitchRows()) do table.insert(rows, r) end
  return rows
end

local function currentRows(q)
  local trimmed = q:gsub("^%s+", ""):gsub("%s+$", "")
  if trimmed == "" then return emptyRows() end
  if M.parse(trimmed) then return { { text = "▶  play " .. trimmed, subText = "", url = trimmed } } end
  if searchedFor == trimmed and #results > 0 then return results end
  return { { text = "searching YouTube for “" .. trimmed .. "”…", subText = "", url = "" } }
end

-- Put the rows back, keeping the highlighted row where it was.
redraw = function()
  if not chooser or not chooser:isVisible() then return end
  local sel = chooser:selectedRow()
  chooser:choices(withThumbs(currentRows(chooser:query())))
  if sel and sel > 1 then chooser:selectedRow(sel) end
end

local function loadFeed(name)
  -- the last copy shows at once; a fresh one replaces it when it arrives
  if not feedRows[name] then
    local cached = parseRows(readFile(HOME .. "/.cache/yt/" .. name .. ".tsv"))
    if #cached > 0 then feedRows[name] = cached end
  end
  if feedTask and feedTask:isRunning() then feedTask:terminate() end
  feedError = nil
  feedTask = run(YT, { "feed", name }, function(code, out, err)
    local rows = parseRows(out)
    if code == 0 and #rows > 0 then
      feedRows[name] = rows
    elseif not feedRows[name] or #feedRows[name] == 0 then
      feedError = ((err or ""):gsub("^yt: ", ""):gsub("%s+$", ""))
      if feedError == "" then feedError = "run `yt cookies` in kitty" end
    end
    if name == feed then redraw() end
  end)
end

local function search(q)
  if searchTask and searchTask:isRunning() then searchTask:terminate() end
  searchedFor = q
  searchTask = run(YT, { "find", q }, function(_, out)
    if searchedFor ~= q then return end
    results = parseRows(out)
    if #results == 0 then results = { { text = "nothing found for “" .. q .. "”", subText = "", url = "" } } end
    redraw()
  end)
end

local function onQuery(q)
  if searchTimer then searchTimer:stop(); searchTimer = nil end
  local trimmed = q:gsub("^%s+", ""):gsub("%s+$", "")
  if trimmed ~= "" and not M.parse(trimmed) and searchedFor ~= trimmed then
    searchTimer = hs.timer.doAfter(0.4, function() search(trimmed) end)
  end
  chooser:choices(withThumbs(currentRows(q)))
end

local function openPicker(name)
  feed = name or "home"
  results, searchedFor = {}, nil
  chooser:placeholderText(feedLabel(feed) .. "  ·  type to search, or paste a link   ⏎ overlay · ⇧⏎ mpv")
  chooser:query("")
  onQuery("")
  chooser:show()
  loadFeed(feed)
end

local function onPick(choice)
  if not choice then return end
  if choice.feed then hs.timer.doAfter(0, function() openPicker(choice.feed) end); return end
  if (choice.url or "") == "" then return end
  if hs.eventtap.checkKeyboardModifiers().shift then M.mpv(choice.url) else M.open(choice.url) end
end

chooser = hs.chooser.new(onPick)
  :searchSubText(false)
  :queryChangedCallback(onQuery)

function youtubePicker(name) openPicker(name) end
hs.hotkey.bind(mods, "y", function() openPicker("home") end)

-- for `yt` and `hs -c` (deferred so the CLI call returns at once)
function youtubePip(input) hs.timer.doAfter(0, function() M.open(input) end) end
function youtubeMpv(input) hs.timer.doAfter(0, function() M.mpv(input) end) end

return M
