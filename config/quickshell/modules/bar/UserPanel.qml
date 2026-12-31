pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Item {
  id: root

  property bool settingsOpen: false
  readonly property bool keepOpen: AvatarEditor.active || Cursor.browsing || Displays.editing || Displays.confirming || settings.carrying
  readonly property string view: AvatarEditor.active ? "avatar" : Cursor.browsing ? "cursor" : Displays.editing ? "displays" : "main"
  readonly property real maxHeight: Theme.userPanelMaxHeight - Theme.pillHeight - Theme.panelPadding * 2

  implicitHeight: transition.shown === "avatar" ? picker.implicitHeight : transition.shown === "cursor" ? cursorBrowser.implicitHeight : transition.shown === "displays" ? displays.implicitHeight : flick.height

  Component.onCompleted: {
    SystemInfo.refresh();
    Displays.views++;
  }
  Component.onDestruction: {
    AvatarEditor.close();
    Cursor.closeBrowser();
    Displays.views--;
    Displays.detach();
  }

  TabTransition {
    id: transition
    current: root.view
    order: ["main", "displays", "cursor", "avatar"]
  }

  DisplaysView {
    id: displays
    width: parent.width
    visible: transition.shown === "displays"
    opacity: transition.fade
    transform: Translate {
      x: transition.slide
    }
  }

  AvatarPicker {
    id: picker
    width: parent.width
    visible: transition.shown === "avatar"
    opacity: transition.fade
    transform: Translate {
      x: transition.slide
    }
  }

  CursorBrowser {
    id: cursorBrowser
    width: parent.width
    visible: transition.shown === "cursor"
    opacity: transition.fade
    transform: Translate {
      x: transition.slide
    }
  }

  Flickable {
    id: flick
    width: parent.width
    height: Math.min(content.implicitHeight, root.maxHeight)
    contentHeight: content.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    visible: transition.shown === "main"
    opacity: transition.fade
    transform: Translate {
      x: transition.slide
    }

    Column {
      id: content
      width: flick.width
      spacing: 8

      Item {
        width: parent.width
        height: 72

        Avatar {
          id: hero
          anchors.left: parent.left
          anchors.leftMargin: 8
          anchors.verticalCenter: parent.verticalCenter
          width: 56
          height: 56
          path: WeebMode.avatar
          iconSize: 30
        }

        Column {
          anchors.left: hero.right
          anchors.leftMargin: 14
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: 4

          Label {
            width: parent.width
            text: Session.userName
            color: Theme.text
            pixelSize: 24
          }

          Label {
            width: parent.width
            text: SystemInfo.hostname !== "" ? Session.userName + "@" + SystemInfo.hostname : ""
            color: Theme.textVariant
            pixelSize: Theme.menuSubtitleSize
          }
        }
      }

      Card {
        InfoRow {
          width: parent.width
          icon: "schedule"
          label: "Uptime"
          value: SystemInfo.loaded ? SystemInfo.uptime : "—"
        }

        InfoRow {
          width: parent.width
          icon: "dns"
          label: "Hostname"
          value: SystemInfo.hostname || "—"
        }

        InfoRow {
          width: parent.width
          icon: "memory"
          label: "Kernel"
          value: SystemInfo.kernel || "—"
        }

        InfoRow {
          width: parent.width
          icon: SystemInfo.nixos ? "ac_unit" : "computer"
          label: SystemInfo.osName || "System"
          value: SystemInfo.version || "—"
        }

        InfoRow {
          width: parent.width
          visible: SystemInfo.nixos
          icon: "history"
          label: "Generation"
          value: SystemInfo.generation > 0 ? `${SystemInfo.generation} · ${Qt.formatDateTime(SystemInfo.generationDate, "dd MMM yyyy")}` : "—"
        }
      }

      MenuItem {
        width: parent.width
        icon: "settings"
        title: "Settings"
        onClicked: root.settingsOpen = !root.settingsOpen

        Icon {
          anchors.verticalCenter: parent.verticalCenter
          text: "expand_more"
          color: Theme.textVariant
          size: Theme.menuIconSize
          rotation: root.settingsOpen ? 180 : 0

          Behavior on rotation {
            NumberAnimation {
              duration: Theme.animMove
              easing.type: Theme.easeOut
            }
          }
        }
      }

      Collapse {
        width: parent.width
        shown: root.settingsOpen

        UserSettings {
          id: settings
          scroller: flick
          width: parent.width
          bottomPadding: 4
        }
      }
    }
  }

  Scrollbar {
    flickable: flick
  }
}
