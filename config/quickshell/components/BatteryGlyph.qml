pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Item {
  id: root

  property int percent: 0
  property bool plugged: false
  property color color: Theme.text

  readonly property real innerWidth: Theme.batteryWidth - Theme.batteryBorder * 2
  readonly property real level: Math.max(0, Math.min(1, percent / 100))

  implicitWidth: Theme.batteryWidth + Theme.batteryCapGap + Theme.batteryCapWidth
  implicitHeight: Theme.batteryHeight

  Rectangle {
    id: body
    width: Theme.batteryWidth
    height: Theme.batteryHeight
    color: "transparent"
    border.width: Theme.batteryBorder
    border.color: root.color

    Behavior on border.color {
      ColorAnimation {
        duration: Theme.animColor
      }
    }

    Rectangle {
      x: Theme.batteryBorder
      y: Theme.batteryBorder
      width: Math.round(root.innerWidth * root.level)
      height: parent.height - Theme.batteryBorder * 2
      color: root.color

      Behavior on width {
        NumberAnimation {
          duration: Theme.animSlide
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
  }

  Rectangle {
    anchors.left: body.right
    anchors.leftMargin: Theme.batteryCapGap
    anchors.verticalCenter: body.verticalCenter
    width: Theme.batteryCapWidth
    height: Theme.batteryCapHeight
    color: root.color

    Behavior on color {
      ColorAnimation {
        duration: Theme.animColor
      }
    }
  }

  Item {
    anchors.centerIn: body
    width: Theme.batteryBoltSize
    height: Theme.batteryBoltSize
    opacity: root.plugged ? 1 : 0
    scale: root.plugged ? 1 : 0.6

    Behavior on opacity {
      NumberAnimation {
        duration: Theme.animHover
      }
    }
    Behavior on scale {
      NumberAnimation {
        duration: Theme.animMove
        easing.type: Theme.easeOut
        easing.overshoot: Theme.easeOvershoot
      }
    }

    Icon {
      anchors.centerIn: parent
      text: "bolt"
      size: Theme.batteryBoltSize + 4
      fill: 1
      weight: 700
      color: Theme.surface
    }

    Icon {
      anchors.centerIn: parent
      text: "bolt"
      size: Theme.batteryBoltSize
      fill: 1
      color: Theme.text
    }
  }
}
