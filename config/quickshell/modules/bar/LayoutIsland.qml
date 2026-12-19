pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Island {
  id: root

  panels: ({
      layout: layoutPanel
    })
  panelWidth: 340
  spacing: 0
  clickable: true
  onClicked: mouse => mouse.button === Qt.RightButton ? Niri.switchLayout("Next") : request("layout")

  Component {
    id: layoutPanel

    LayoutPanel {}
  }

  Segment {
    icon: "keyboard"
    label: Niri.currentLayout
    color: Theme.primary
    showLabel: true
    smoothLabel: true
  }

  Reveal {
    shown: root.expanded
    leading: Theme.pillSegmentGap

    Label {
      text: Niri.layoutNames[Niri.layoutIndex] ?? ""
      color: Theme.textVariant
      smooth: true
    }
  }
}
