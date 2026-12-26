.pragma library

// A module's place in its bar section. The bar keeps the order in the section's `keys`.
function slotOf(item) {
  while (item && !("widgetKey" in item)) item = item.parent
  return item
}

// Total width of the widgets next to `slot`, going `step` places at a time, up to a mac-* module.
function groupWidth(slot, step) {
  var section = slot ? slot.parent : null
  if (!section || !section.keys) return 0
  var slots = {}
  for (var i = 0; i < section.children.length; i++) {
    var child = section.children[i]
    if ("widgetKey" in child) slots[child.widgetKey] = child
  }
  var total = 0
  for (var j = section.keys.indexOf(slot.widgetKey) + step; j >= 0 && j < section.keys.length; j += step) {
    var next = slots[section.keys[j]]
    if (!next) continue
    if (String(next.moduleName).indexOf("mac-") === 0) break
    total += next.width
  }
  return total
}
