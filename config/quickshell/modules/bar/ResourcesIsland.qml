pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services

Island {
  id: root

  readonly property var icons: ({
      cpu: "memory",
      gpu: "developer_board",
      ram: "memory_alt",
      swap: "swap_horiz",
      disk: "hard_drive",
      fan: "mode_fan"
    })

  function valueText(id) {
    if (id === "fan")
      return Resources.ready ? String(Resources.fan).padStart(4) : "   –";
    const percent = Resources.percentOf(id);
    return (percent < 0 ? "–" : Math.round(percent) + "%").padStart(3);
  }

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

      height: Theme.pillHeight

      Item {
        width: metric.index > 0 ? Theme.pillSegmentGap : 0
        height: 1
      }

      Segment {
        icon: root.icons[metric.modelData]
        label: metric.modelData.toUpperCase()
        color: Resources.colorOf(metric.modelData, Resources.percentOf(metric.modelData))
        showLabel: root.expanded
      }

      Item {
        width: Theme.pillIconGap
        height: 1
      }

      Label {
        anchors.verticalCenter: parent.verticalCenter
        text: root.valueText(metric.modelData)
      }
    }
  }
}
