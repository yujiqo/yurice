pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Island {
  id: root

  property var selected: null

  function showMenu(item) {
    selected = item;
    if (!open)
      request("tray");
  }

  panels: ({
      tray: trayPanel
    })
  panelWidth: 320
  padding: (Theme.pillHeight - Theme.iconSize) / 2
  spacing: 0

  onOpenChanged: {
    if (!open)
      selected = null;
  }

  Connections {
    target: Tray
    function onItemsChanged() {
      if (root.selected && !Tray.items.includes(root.selected))
        root.selected = null;
    }
  }

  Component {
    id: trayPanel

    TrayPanel {
      island: root
    }
  }

  Reveal {
    shown: !root.expanded
    leading: 0

    Row {
      height: Theme.pillHeight
      spacing: Theme.pillIconGap

      Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: "apps"
        color: Tray.attentionCount > 0 ? Theme.warn : Theme.primary
      }

      Label {
        anchors.verticalCenter: parent.verticalCenter
        text: Tray.count
      }

      Item {
        width: 2
        height: 1
      }
    }
  }

  Reveal {
    shown: root.expanded
    leading: 0

    Row {
      height: Theme.pillHeight
      spacing: Theme.trayIconGap

      Repeater {
        model: Tray.items

        Item {
          id: slot

          required property var modelData
          readonly property bool chosen: root.selected === modelData

          width: Theme.pillHeight - 6
          height: Theme.pillHeight

          HoverHighlight {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            active: slotMouse.containsMouse || slot.chosen
          }

          AppIcon {
            anchors.centerIn: parent
            sources: Tray.iconSources(slot.modelData.icon)
            fallbackText: Tray.name(slot.modelData)
          }

          Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: 5
            width: 6
            height: 6
            radius: Theme.corner(3)
            color: Theme.warn
            visible: Tray.needsAttention(slot.modelData)
          }

          MouseArea {
            id: slotMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            onClicked: mouse => {
              if (mouse.button === Qt.MiddleButton)
                Tray.secondaryActivate(slot.modelData);
              else if (mouse.button === Qt.RightButton || slot.modelData.onlyMenu)
                root.showMenu(slot.modelData);
              else
                Tray.activate(slot.modelData);
            }
            onWheel: wheel => {
              const horizontal = Math.abs(wheel.angleDelta.x) > Math.abs(wheel.angleDelta.y);
              Tray.scroll(slot.modelData, horizontal ? wheel.angleDelta.x : wheel.angleDelta.y, horizontal);
            }
          }
        }
      }
    }
  }
}
