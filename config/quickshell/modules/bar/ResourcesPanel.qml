pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  function percentText(percent) {
    return Resources.ready && percent >= 0 ? Math.round(percent) + "%" : "—";
  }

  function sizeText(usage) {
    if (!usage)
      return "—";
    const gb = bytes => (bytes / 1024 ** 3).toFixed(1);
    return `${gb(usage.used)} / ${gb(usage.total)} GB · ${Math.round(usage.percent)}%`;
  }

  spacing: 8

  Card {
    padding: 8
    spacing: 6

    InfoRow {
      width: parent.width
      icon: "memory"
      label: "CPU"
      value: root.percentText(Resources.cpu)
      valueColor: Resources.colorOf("cpu", Resources.cpu)
    }

    Sparkline {
      x: 12
      width: parent.width - 24
      values: Resources.history.cpu ?? []
      color: Resources.colorOf("cpu", Resources.cpu)
    }

    Row {
      id: cores
      x: 12
      width: parent.width - 24
      height: Theme.coreBarsHeight
      spacing: Theme.coreBarGap

      Repeater {
        model: Resources.cores.length

        Rectangle {
          id: core

          required property int index
          readonly property real percent: Resources.cores[index] ?? 0

          width: (cores.width - cores.spacing * (Resources.cores.length - 1)) / Resources.cores.length
          height: cores.height
          radius: Theme.corner(Theme.coreBarGap)
          color: Theme.surfaceContainerHighest

          Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: Math.max(radius * 2, parent.height * core.percent / 100)
            radius: parent.radius
            color: Resources.colorOf("cpu", core.percent)
            Behavior on height {
              NumberAnimation {
                duration: Theme.animSlide
                easing.type: Theme.easeOut
                easing.overshoot: Theme.easeOvershoot
              }
            }
          }
        }
      }
    }
  }

  Card {
    visible: Resources.gpus.length > 0
    padding: 8
    spacing: 6

    Repeater {
      model: Resources.gpus

      Column {
        id: gpu

        required property var modelData
        readonly property var samples: Resources.history["gpu " + modelData.pdev] ?? []

        width: parent.width
        spacing: 6

        InfoRow {
          width: parent.width
          icon: "developer_board"
          label: Resources.gpus.length > 1 ? `GPU · ${gpu.modelData.name}` : "GPU"
          value: gpu.modelData.awake ? root.percentText(gpu.modelData.busy) : "Off"
          valueColor: Resources.colorOf("gpu", gpu.modelData.busy)
        }

        Sparkline {
          x: 12
          width: parent.width - 24
          visible: gpu.modelData.awake && gpu.samples.length > 1
          values: gpu.samples
          color: Resources.colorOf("gpu", gpu.modelData.busy)
        }
      }
    }
  }

  Card {
    padding: 8
    spacing: 6

    InfoRow {
      width: parent.width
      icon: "memory_alt"
      label: "RAM"
      value: root.sizeText(Resources.ram)
      valueColor: Resources.colorOf("ram", Resources.percentOf("ram"))
    }

    Sparkline {
      x: 12
      width: parent.width - 24
      values: Resources.history.ram ?? []
      color: Resources.colorOf("ram", Resources.percentOf("ram"))
    }

    InfoRow {
      width: parent.width
      visible: Resources.swap !== null
      icon: "swap_horiz"
      label: "Swap"
      value: root.sizeText(Resources.swap)
      valueColor: Resources.colorOf("swap", Resources.percentOf("swap"))
    }

    Sparkline {
      x: 12
      width: parent.width - 24
      visible: Resources.swap !== null
      values: Resources.history.swap ?? []
      color: Resources.colorOf("swap", Resources.percentOf("swap"))
    }
  }

  Card {
    padding: 8
    spacing: 6

    InfoRow {
      width: parent.width
      icon: "hard_drive"
      label: "Disk /"
      value: root.sizeText(Resources.disk)
      valueColor: Resources.colorOf("disk", Resources.percentOf("disk"))
    }

    Meter {
      x: 12
      width: parent.width - 24
      value: Resources.percentOf("disk") / 100
      fill: Resources.colorOf("disk", Resources.percentOf("disk"))
    }

    Item {
      width: 1
      height: 6
    }
  }

  Card {
    visible: Resources.fans.length > 0

    Repeater {
      model: Resources.fans

      InfoRow {
        required property var modelData
        required property int index

        width: parent.width
        icon: "mode_fan"
        label: modelData.label || (Resources.fans.length > 1 ? `Fan ${index + 1}` : "Fan")
        value: modelData.rpm + " rpm"
      }
    }
  }
}
