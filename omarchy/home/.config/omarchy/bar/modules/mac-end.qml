import QtQuick
import qs.Commons
import qs.Ui
import "mac-layout.js" as Layout

// The right-hand padding of a mac-island.
BarWidget {
  id: root

  implicitWidth: !vertical && Layout.groupWidth(Layout.slotOf(root.parent), -1) > 0 ? Style.space(8) : 0
  implicitHeight: barSize
}
