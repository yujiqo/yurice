pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Item {
  id: root

  property bool checked: false
  signal toggled

  function keyActivate() {
    toggled();
  }

  activeFocusOnTab: true
  implicitWidth: 44
  implicitHeight: 26

  Rectangle {
    anchors.fill: parent
    radius: Theme.corner(height / 2)
    color: root.checked ? Theme.primary : Theme.surfaceContainerHighest
    border.width: root.checked ? 0 : 2
    border.color: Theme.outline
    Behavior on color {
      ColorAnimation {
        duration: Theme.animColor
      }
    }
  }

  Rectangle {
    property real size: root.checked ? 18 : 12
    property real center: root.checked ? root.width - 13 : 13
    anchors.verticalCenter: parent.verticalCenter
    x: center - size / 2
    width: size
    height: size
    radius: Theme.corner(size / 2)
    color: root.checked ? Theme.textOnPrimary : Theme.outline
    Behavior on center {
      NumberAnimation {
        duration: Theme.animMove
        easing.type: Theme.easeOut
        easing.overshoot: Theme.easeOvershoot
      }
    }
    Behavior on size {
      NumberAnimation {
        duration: Theme.animMove
        easing.type: Theme.easeOut
        easing.overshoot: Theme.easeOvershoot
      }
    }
    Behavior on color {
      ColorAnimation {
        duration: Theme.animColor
      }
    }
  }

  FocusRing {}

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggled()
  }
}
