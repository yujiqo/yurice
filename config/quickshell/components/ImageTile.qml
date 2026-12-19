pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Item {
  id: root

  property url source
  property string resolution: ""
  property color resolutionColor: Theme.text
  property bool checked: false
  property bool badged: false
  property bool busy: false
  property bool dimmed: busy
  property bool showResolution: hovered && !busy
  readonly property bool hovered: hover.hovered
  readonly property alias frame: frame
  default property alias overlay: frame.data

  signal clicked
  signal rightClicked

  activeFocusOnTab: true

  Rectangle {
    id: frame
    anchors.fill: parent
    anchors.margins: 3
    radius: Theme.corner(Theme.menuItemRadius - 2)
    color: Theme.surfaceContainerHigh

    FocusRing {
      target: root
    }

    scale: mouse.pressed ? Theme.pressScale : root.hovered ? Theme.hoverScale : 1
    z: root.hovered ? 1 : 0

    HoverHandler {
      id: hover
    }

    Behavior on scale {
      NumberAnimation {
        duration: Theme.animMove
        easing.type: Theme.easeOut
        easing.overshoot: Theme.easeOvershoot
      }
    }

    RoundedImage {
      anchors.fill: parent
      radius: frame.radius
      source: root.source
      sourceSize: Qt.size(width * 1.5, height * 1.5)
      opacity: status === Image.Ready ? (root.dimmed ? 0.45 : 1) : 0

      Behavior on opacity {
        NumberAnimation {
          duration: Theme.animColor
        }
      }
    }

    Rectangle {
      anchors.left: parent.left
      anchors.bottom: parent.bottom
      anchors.margins: 6
      width: resLabel.implicitWidth + 12
      height: 20
      radius: Theme.corner(10)
      color: Qt.alpha(Theme.surface, 0.8)
      opacity: root.showResolution && root.resolution !== "" ? 1 : 0

      Behavior on opacity {
        NumberAnimation {
          duration: Theme.animHover
        }
      }

      Text {
        id: resLabel
        anchors.centerIn: parent
        text: root.resolution
        color: root.resolutionColor
        font.family: Theme.labelFont
        font.pixelSize: 12
      }
    }

    Row {
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.margins: 6
      spacing: 4

      Badge {
        color: Theme.primary
        shown: root.checked
        icon: "check"
        iconColor: Theme.textOnPrimary
      }

      Badge {
        color: Qt.alpha(Theme.surface, 0.8)
        shown: root.badged
        icon: "verified_user"
        iconColor: Theme.primary
      }
    }

    Spinner {
      anchors.centerIn: parent
      visible: root.busy
      tint: Theme.text
    }

    MouseArea {
      id: mouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: event => event.button === Qt.RightButton ? root.rightClicked() : root.clicked()
    }
  }

  component Badge: Rectangle {
    property bool shown: false
    property alias icon: badgeIcon.text
    property alias iconColor: badgeIcon.color

    width: 24
    height: 24
    radius: Theme.corner(12)
    scale: shown ? 1 : 0
    visible: scale > 0

    Behavior on scale {
      NumberAnimation {
        duration: Theme.animMove
        easing.type: Theme.easePop
      }
    }

    Icon {
      id: badgeIcon
      anchors.centerIn: parent
      size: 16
    }
  }
}
