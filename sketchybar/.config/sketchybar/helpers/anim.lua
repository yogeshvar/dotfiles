-- Small animation helpers shared by the pills (mode, now playing).
--   anim.show(item, props)  slide the pill down into the bar (or just update it if visible)
--   anim.hide(item, props)  slide it up out of view, then stop drawing it
local M = {}

local DIST = 34        -- start/end this far above the bar
local gen = {}         -- per-item counter, so a hide can't cancel a later show

local function visible(item)
  return item:query().geometry.drawing == "on"
end

function M.show(item, props)
  props = props or {}
  gen[item.name] = (gen[item.name] or 0) + 1
  if visible(item) then
    props.y_offset = 0
    item:set(props)
    return
  end
  props.drawing = true
  props.y_offset = DIST
  item:set(props)
  sbar.animate("tanh", 16, function() item:set({ y_offset = 0 }) end)
end

function M.hide(item, props)
  props = props or {}
  if not visible(item) then
    if next(props) then item:set(props) end
    return
  end
  gen[item.name] = (gen[item.name] or 0) + 1
  local mine = gen[item.name]
  sbar.animate("tanh", 12, function() item:set({ y_offset = DIST }) end)
  sbar.delay(0.3, function()
    if gen[item.name] ~= mine then return end   -- shown again meanwhile
    props.drawing = false
    props.y_offset = 0
    item:set(props)
  end)
end

return M
