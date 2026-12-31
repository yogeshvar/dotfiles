import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The focused app's name, and a pink RESIZE pill while alt+shift+r is on
// (sketchybar's front_app.lua and aerospace_mode.lua).
BarWidget {
  id: root

  readonly property string appId: ToplevelManager.activeToplevel ? ToplevelManager.activeToplevel.appId : ""
  readonly property string appName: {
    if (!appId) return ""
    var entry = DesktopEntries.heuristicLookup(appId)
    if (entry && entry.name) return entry.name
    var last = appId.split(".").pop()
    return last.charAt(0).toUpperCase() + last.slice(1)
  }
  property string mode: ""

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "submap") root.mode = event.data
    }
  }

  visible: !vertical && (appName !== "" || mode !== "")
  implicitWidth: visible ? pills.width + Style.space(5) : 0
  implicitHeight: barSize

  Row {
    id: pills
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(10)

    MacIsland {
      visible: root.appName !== ""
      width: name.width + Style.space(24)
      height: Style.space(30)

      Text {
        id: name
        anchors.centerIn: parent
        text: root.appName
        color: Commons.Color.foreground
        font.family: "Inter"
        font.weight: Font.Black
        font.pixelSize: Style.space(12)
      }
    }

    MacIsland {
      visible: root.mode !== ""
      color: "#ff79c6"
      border.width: 0
      width: hint.width + Style.space(20)
      height: Style.space(30)

      Text {
        id: hint
        anchors.centerIn: parent
        text: root.mode.toUpperCase() + "  h j k l · esc"
        color: Commons.Color.background
        font.family: "Inter"
        font.weight: Font.Black
        font.pixelSize: Style.space(12)
      }
    }
  }
}
