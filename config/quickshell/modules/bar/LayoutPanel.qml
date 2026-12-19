pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  spacing: 8

  PanelHeader {
    icon: "keyboard"
    title: Niri.layoutNames[Niri.layoutIndex] ?? ""
    subtitle: `${Niri.layoutNames.length} layouts`
    smoothTitle: true
  }

  Card {
    Repeater {
      model: Niri.layoutNames

      MenuItem {
        id: layoutItem

        required property string modelData
        required property int index

        width: parent.width
        leading: Component {
          Label {
            width: Theme.menuIconSize
            text: Niri.shortLayoutName(layoutItem.modelData)
            color: layoutItem.active ? layoutItem.activeContent : Theme.primary
            pixelSize: Theme.menuTitleSize
          }
        }
        title: modelData
        active: index === Niri.layoutIndex
        onClicked: Niri.switchLayout({
          Index: index
        })
      }
    }
  }

  Card {
    InfoRow {
      width: parent.width
      icon: "keyboard_capslock"
      label: "Caps Lock"
      value: CapsLock.available ? (CapsLock.active ? "On" : "Off") : "—"
      valueColor: CapsLock.active ? Theme.warn : Theme.text
    }
  }
}
