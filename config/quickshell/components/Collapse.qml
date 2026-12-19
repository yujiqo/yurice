pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Item {
  id: root

  property bool shown: false
  property real leading: 0
  property bool smoothResize: false
  property bool animateIn: false
  default property alias content: holder.data
  readonly property real progress: spring.progress
  property real contentHeight: holder.childrenRect.height

  readonly property real stackGap: Utility.stackGap(root, true)

  implicitHeight: (contentHeight + leading + stackGap) * spring.value - stackGap
  clip: true
  visible: spring.present

  Behavior on contentHeight {
    enabled: root.smoothResize && root.visible
    NumberAnimation {
      duration: Theme.animMove
      easing.type: Theme.easeOut
      easing.overshoot: Theme.easeOvershoot
    }
  }

  Spring {
    id: spring
    target: root.shown ? 1 : 0
    Component.onCompleted: root.animateIn ? start() : snap()
  }

  Item {
    id: holder
    width: parent.width
    height: childrenRect.height
    y: root.leading + (root.progress - 1) * Theme.collapseDrop
    opacity: root.progress
  }
}
