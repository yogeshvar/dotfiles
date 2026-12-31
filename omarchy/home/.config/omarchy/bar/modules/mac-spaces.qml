import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "mac-icons.js" as Icons

// Workspaces 一 to 九 in one island, each with the icons of its apps
// (sketchybar's items/spaces.lua). Click to switch, scroll to step.
BarWidget {
  id: root

  readonly property var kanji: ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
  // Omarchy gives every monitor its own block of ten workspaces.
  readonly property int blockSize: 10
  readonly property var monitor: {
    var window = root.QsWindow.window
    return window && window.screen ? Hyprland.monitorFor(window.screen) : Hyprland.focusedMonitor
  }
  readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
  readonly property int base: activeId > 0 ? Math.floor((activeId - 1) / blockSize) * blockSize : 0

  // The first five, and any later one that is in use.
  readonly property var ids: {
    var list = [1, 2, 3, 4, 5].map(function(slot) { return base + slot })
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) {
      var id = values[i].id
      if (id > base + 5 && id <= base + blockSize) list.push(id)
    }
    return list.sort(function(a, b) { return a - b })
  }

  function icons(id) {
    var glyphs = []
    var windows = Hyprland.toplevels.values
    for (var i = 0; i < windows.length; i++) {
      var window = windows[i]
      if (!window.workspace || window.workspace.id !== id) continue
      var appId = window.wayland ? window.wayland.appId : (window.lastIpcObject || {})["class"]
      var glyph = Icons.glyph(String(appId || ""))
      if (glyphs.indexOf(glyph) === -1) glyphs.push(glyph)
    }
    return glyphs.join("")
  }

  function focusWorkspace(id) {
    Hyprland.dispatch("o.workspaces.focus(" + (id - base) + ", \"" + (monitor ? monitor.name : "") + "\")")
  }

  property real wheel: 0
  function scroll(delta) {
    var step = Util.wheelSteps(wheel, delta)
    wheel = step.remainder
    var target = ids[Util.clamp(ids.indexOf(activeId) - step.steps, 0, ids.length - 1)]
    if (step.steps !== 0 && target !== activeId) focusWorkspace(target)
  }

  // Quickshell learns a window's workspace and a switch on another monitor only by asking.
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (["openwindow", "closewindow", "movewindowv2"].indexOf(event.name) !== -1) Hyprland.refreshToplevels()
      if (["workspacev2", "moveworkspacev2"].indexOf(event.name) !== -1) {
        Hyprland.refreshMonitors()
        Hyprland.refreshWorkspaces()
      }
    }
  }
  Component.onCompleted: Hyprland.refreshToplevels()

  implicitWidth: vertical ? barSize : row.width + Style.space(18)
  implicitHeight: vertical ? row.height + Style.space(8) : barSize

  MacIsland {
    anchors.centerIn: parent
    width: root.vertical ? Style.space(30) : row.width + Style.space(8)
    height: root.vertical ? parent.height : Style.space(30)
  }

  Grid {
    id: row
    anchors.centerIn: parent
    columns: root.vertical ? 1 : root.ids.length
    spacing: Style.space(2)

    Repeater {
      model: root.ids

      Rectangle {
        id: space
        required property int modelData
        readonly property bool active: modelData === root.activeId
        readonly property string apps: root.vertical ? "" : root.icons(modelData)

        width: root.vertical ? Style.space(24) : label.width + Style.space(18)
        height: Style.space(24)
        radius: Style.space(8)
        color: active ? Util.alpha(Commons.Color.muted, 0.45) : "transparent"
        Behavior on color { ColorAnimation { duration: Style.duration(160) } }

        Row {
          id: label
          anchors.centerIn: parent
          spacing: Style.space(6)

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.kanji[space.modelData - root.base - 1]
            color: space.active ? Commons.Color.accent : Commons.Color.muted
            font.family: "Noto Sans CJK JP"
            font.pixelSize: Style.space(13)
            font.weight: Font.Bold
          }
          Text {
            visible: !root.vertical
            anchors.verticalCenter: parent.verticalCenter
            text: space.apps || "—"
            color: space.active ? Commons.Color.foreground : Commons.Color.muted
            font.family: space.apps ? "sketchybar-app-font" : "Inter"
            font.pixelSize: space.apps ? Style.space(15) : Style.space(12)
          }
        }

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.focusWorkspace(space.modelData)
          onWheel: function(wheel) { root.scroll(wheel.angleDelta.y) }
        }
      }
    }
  }
}
