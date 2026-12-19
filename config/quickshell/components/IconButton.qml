pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Rectangle {
  id: root

  property string icon: ""
  property bool onAccent: false
  property color iconColor: onAccent ? Theme.textOnPrimary : Theme.textVariant
  signal clicked

  activeFocusOnTab: true
  implicitWidth: 32
  implicitHeight: 32
  radius: Theme.corner(width / 2)
  readonly property color hoverColor: onAccent ? Theme.hoverOnPrimary : Theme.surfaceContainerHighest

  color: mouse.containsMouse ? hoverColor : Qt.alpha(hoverColor, 0)

  Behavior on color {
    ColorAnimation {
      duration: Theme.animHover
    }
  }

  Icon {
    anchors.centerIn: parent
    text: root.icon
    color: root.iconColor
    size: Theme.menuIconSize
  }

  FocusRing {}

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
