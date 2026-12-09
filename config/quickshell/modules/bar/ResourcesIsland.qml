pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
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

  Segment {
    visible: Resources.pill.length === 0
    icon: "memory"
    color: Theme.resources
  }

  Repeater {
    model: ScriptModel {
      values: Resources.pill
    }

    Row {
      id: metric

      required property string modelData
      required property int index
      readonly property bool isFan: modelData === "fan"
      readonly property real current: isFan ? (Resources.ready ? Resources.fan : -1) : Resources.percentOf(modelData)

      height: Theme.pillHeight

      Spring {
        id: counter
        target: Math.max(0, metric.current)
      }

      Item {
        width: metric.index > 0 ? Theme.pillSegmentGap : 0
        height: 1
      }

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
