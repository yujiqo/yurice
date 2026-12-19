pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Rectangle {
  id: root

  property real value: 0
  property color fill: Theme.primary

  implicitWidth: 200
  implicitHeight: Theme.meterHeight
  radius: Theme.corner(height / 2)
  color: Theme.surfaceContainerHighest

  Rectangle {
    width: root.width * Math.max(0, Math.min(1, root.value))
    height: parent.height
    radius: Theme.corner(height / 2)
    color: root.fill
    Behavior on width {
      NumberAnimation {
        duration: Theme.animSlide
        easing.type: Theme.easeOut
        easing.overshoot: Theme.easeOvershoot
      }
    }
  }
}
