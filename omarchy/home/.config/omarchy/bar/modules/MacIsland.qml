import QtQuick
import qs.Commons
import qs.Commons as Commons

// The rounded backdrop every group on the bar floats on (island in sketchybar's colors.lua).
Rectangle {
  color: Util.alpha(Commons.Color.background, 0.92)
  border.color: Util.alpha(Commons.Color.accent, 0.33)
  border.width: 1
  radius: Style.space(10)
}
