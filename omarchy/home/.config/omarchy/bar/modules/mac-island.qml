import QtQuick
import qs.Commons
import qs.Ui
import "mac-layout.js" as Layout

// Draws one island behind the Omarchy widgets between it and the next mac-end.
// It reads their sizes from the bar's own layout; if Omarchy changes that layout,
// the island disappears and the widgets keep working.
BarWidget {
  id: root

  readonly property int gap: Style.space(10)
  readonly property int padding: Style.space(8)
  readonly property real span: vertical ? 0 : Layout.groupWidth(Layout.slotOf(root.parent), 1)

  implicitWidth: span > 0 ? gap + padding : 0
  implicitHeight: barSize

  MacIsland {
    visible: root.span > 0
    x: root.gap
    width: root.span + root.padding * 2
    height: Style.space(30)
    anchors.verticalCenter: parent.verticalCenter
  }
}
