pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Item {
  id: root

  property real value: 0
  property color accent: Theme.primary
  property real step: 0.05
  property bool interactive: true
  property real trackHeight: 14
  readonly property bool pressed: mouse.pressed
  property real dragValue: 0
  property bool glide: false
  readonly property real shown: Math.max(0, Math.min(1, pressed ? dragValue : glide ? spring.value : value))
  readonly property real handleWidth: 4
  readonly property real handleGap: 4
  readonly property real handleX: shown * (width - handleWidth)

  signal moved(real value)

  function keyAdjust(direction) {
    moved(Math.max(0, Math.min(1, value + direction * step)));
  }

  function emitAt(x) {
    dragValue = Math.max(0, Math.min(1, (x - handleWidth / 2) / (width - handleWidth)));
    moved(dragValue);
  }

  activeFocusOnTab: interactive
  implicitWidth: 200
  implicitHeight: 32

  onValueChanged: pressed ? spring.jump(value) : spring.target = value

  Spring {
    id: spring
    Component.onCompleted: jump(root.value)
  }

  FocusRing {
    anchors.margins: -2
  }

  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    x: 0
    width: Math.max(0, root.handleX - root.handleGap)
    height: root.trackHeight
    radius: Theme.corner(height / 2)
    visible: width > 0
    color: root.accent
    topRightRadius: Theme.corner(3)
    bottomRightRadius: Theme.corner(3)
  }

  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    x: root.handleX + root.handleWidth + root.handleGap
    width: Math.max(0, root.width - x)
    height: root.trackHeight
    radius: Theme.corner(height / 2)
    visible: width > 0
    color: Theme.surfaceContainerHighest
    topLeftRadius: Theme.corner(3)
    bottomLeftRadius: Theme.corner(3)
  }

  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    x: root.handleX
    width: root.handleWidth
    height: root.pressed ? root.height : root.height - 4
    radius: Theme.corner(width / 2)
    color: root.accent
    Behavior on height {
      NumberAnimation {
        duration: Theme.animPress
      }
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: root.interactive
    cursorShape: Qt.PointingHandCursor
    preventStealing: true
    onPressed: event => root.emitAt(event.x)
    onReleased: spring.jump(root.dragValue)
    onPositionChanged: event => root.emitAt(event.x)
    property real wheelAccum: 0
    onWheel: event => {
      wheelAccum += event.angleDelta.y || -event.angleDelta.x;
      const notches = Math.trunc(wheelAccum / 120);
      if (notches === 0)
        return;
      wheelAccum -= notches * 120;
      root.moved(Math.max(0, Math.min(1, root.value + notches * root.step)));
    }
  }
}
