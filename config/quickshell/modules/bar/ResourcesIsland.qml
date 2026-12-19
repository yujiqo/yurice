pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Island {
  id: root

  panels: ({
      resources: resourcesPanel
    })
  panelWidth: 340
  spacing: 0
  clickable: true
  onClicked: request("resources")

  Component {
    id: resourcesPanel

    ResourcesPanel {}
  }

  Reveal {
    shown: Resources.pill.length === 0
    leading: 0

    Segment {
      icon: "memory"
      color: Theme.resources
    }
  }

  Repeater {
    model: Resources.metrics

    Reveal {
      id: metric

      required property string modelData
      required property int index
      readonly property bool isFan: modelData === "fan"
      readonly property real current: isFan ? (Resources.ready ? Resources.fan : -1) : Resources.percentOf(modelData)

      shown: Resources.pill.includes(modelData)
      leading: Resources.metrics.slice(0, index).some(other => Resources.pill.includes(other)) ? Theme.pillSegmentGap : 0
      Behavior on leading {
        NumberAnimation {
          duration: Theme.animMove
          easing.type: Theme.easeOut
          easing.overshoot: Theme.easeOvershoot
        }
      }

      Spring {
        id: counter
        target: Math.max(0, metric.current)
      }

      Row {
        height: Theme.pillHeight

        Segment {
          icon: Resources.icons[metric.modelData]
          label: Resources.names[metric.modelData].toUpperCase()
          color: Resources.colorOf(metric.modelData, Resources.percentOf(metric.modelData))
          showLabel: root.expanded
        }

        Item {
          width: Theme.pillIconGap
          height: 1
        }

        Item {
          anchors.verticalCenter: parent.verticalCenter
          implicitWidth: valueWidth.value
          implicitHeight: value.implicitHeight
          clip: valueWidth.running

          Label {
            id: value
            text: metric.current < 0 ? "–" : Math.round(counter.value) + (metric.isFan ? "" : "%")
          }

          Spring {
            id: valueWidth
            target: value.implicitWidth
            Component.onCompleted: snap()
          }
        }
      }
    }
  }
}
