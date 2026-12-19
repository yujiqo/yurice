pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Item {
  id: root

  property bool playing: false
  property real size: Theme.equalizerSize

  implicitWidth: size
  implicitHeight: size

  Row {
    anchors.centerIn: parent
    height: root.size
    spacing: Theme.equalizerGap

    Repeater {
      model: 3

      Rectangle {
        id: bar
        required property int index
        readonly property int period: Theme.equalizerPeriod + index * Theme.equalizerPeriodStep

        anchors.verticalCenter: parent.verticalCenter
        width: Theme.equalizerBarWidth
        height: Theme.equalizerRest
        radius: Theme.corner(width / 2)
        color: root.playing ? Theme.music : Theme.off

        Behavior on color {
          ColorAnimation {
            duration: Theme.animColor
          }
        }

        SequentialAnimation on height {
          running: root.playing
          loops: Animation.Infinite
          onRunningChanged: {
            if (!running)
              bar.height = Theme.equalizerRest;
          }
          NumberAnimation {
            to: root.size
            duration: bar.period
            easing.type: Theme.easeInOut
          }
          NumberAnimation {
            to: Theme.equalizerRest
            duration: bar.period
            easing.type: Theme.easeInOut
          }
        }
      }
    }
  }
}
