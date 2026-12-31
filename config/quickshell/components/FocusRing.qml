pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Rectangle {
  property Item target: parent

  anchors.fill: parent
  z: 100
  opacity: target.activeFocus ? 1 : 0
  visible: opacity > 0
  color: "transparent"
  radius: parent.radius ?? Theme.corner(height / 2)
  border.width: 2
  border.color: Theme.focusRing

  Behavior on opacity {
    NumberAnimation {
      duration: Theme.animHover
    }
  }
}
