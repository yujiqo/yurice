pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  property var island: null
  readonly property var item: island?.selected ?? null
  property var stack: []
  readonly property string view: item ? `menu${stack.length}` : "apps"
  property var shownMenu: null
  property string shownTitle: ""
  property bool refocus: false

  spacing: Theme.menuGap

  onItemChanged: {
    stack = [];
    if (transition.shown === view)
      syncShown();
  }

  function keyboardDriven() {
    const focused = island?.focusedItem() ?? null;
    return focused !== null && focused !== root && focused.activeFocusOnTab;
  }

  function openApp(trayItem) {
    refocus = keyboardDriven();
    island.selected = trayItem;
  }

  function enter(entry) {
    if (entry.hasChildren) {
      refocus = keyboardDriven();
      stack = stack.concat([entry]);
      return;
    }
    entry.triggered();
    island.dismissed();
  }

  function back() {
    refocus = keyboardDriven();
    if (stack.length > 0)
      stack = stack.slice(0, -1);
    else
      island.selected = null;
  }

  function syncShown() {
    const depth = transition.shown === "apps" ? -1 : Number(transition.shown.slice(4));
    const entry = depth > 0 ? stack[depth - 1] : null;
    shownMenu = depth < 0 ? null : entry ?? item?.menu ?? null;
    shownTitle = entry ? entry.text.replace(/_/g, "") : Tray.name(item);
    if (refocus)
      Qt.callLater(focusFirst);
    refocus = false;
  }

  function focusFirst() {
    const targets = island.navTargets(content, []);
    if (targets.length > 0)
      island.focusOn(targets[0]);
    else
      content.forceActiveFocus();
  }

  Keys.onPressed: event => {
    if (event.key === Qt.Key_Backspace && root.item) {
      root.back();
      event.accepted = true;
    }
  }

  TabTransition {
    id: transition
    current: root.view
    order: ["apps", "menu0", "menu1", "menu2", "menu3", "menu4", "menu5", "menu6", "menu7"]
    onShownChanged: root.syncShown()
  }

  Component.onCompleted: syncShown()

  Instantiator {
    model: root.item?.menu ? [root.item.menu].concat(root.stack) : []

    QsMenuOpener {
      required property var modelData

      menu: modelData
    }
  }

  QsMenuOpener {
    id: opener
    menu: root.shownMenu
  }

  Column {
    id: content
    width: parent.width
    spacing: Theme.menuGap
    opacity: transition.fade
    transform: Translate {
      x: transition.slide
    }

    Item {
      width: parent.width
      height: 44

      IconButton {
        id: backButton
        anchors.left: parent.left
        anchors.leftMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        visible: transition.shown !== "apps"
        icon: "arrow_back"
        onClicked: root.back()
      }

      Text {
        anchors.left: backButton.visible ? backButton.right : parent.left
        anchors.leftMargin: backButton.visible ? 8 : 12
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: transition.shown === "apps" ? "Tray" : root.shownTitle
        elide: Text.ElideRight
        color: Theme.text
        font.family: Theme.labelFont
        font.pixelSize: Theme.menuHeaderSize
      }
    }

    MenuList {
      visible: transition.shown === "apps"
      model: transition.shown === "apps" ? Tray.items : []

      delegate: MenuItem {
        id: appRow

        required property var modelData

        width: ListView.view.width
        title: Tray.name(modelData)
        subtitle: modelData.tooltipTitle !== title ? modelData.tooltipTitle : ""
        leading: Component {
          AppIcon {
            size: Theme.trayMenuIconSize
            sources: Tray.iconSources(appRow.modelData.icon)
            fallbackText: appRow.title
          }
        }
        onClicked: root.openApp(modelData)

        Icon {
          visible: Tray.needsAttention(appRow.modelData)
          text: "priority_high"
          color: Theme.warn
          size: Theme.menuIconSize
        }

        Icon {
          visible: appRow.modelData.hasMenu
          text: "chevron_right"
          color: Theme.textVariant
          size: Theme.menuIconSize
        }
      }
    }

    EmptyState {
      visible: transition.shown !== "apps" && opener.children.values.length === 0
      text: root.item?.hasMenu ? "Loading menu…" : "This app has no menu"
    }

    MenuList {
      visible: transition.shown !== "apps"
      model: opener.children

      delegate: Item {
        id: entryRow

        required property var modelData
        readonly property bool checkable: modelData.buttonType !== QsMenuButtonType.None
        readonly property bool checked: modelData.checkState === Qt.Checked

        width: ListView.view.width
        height: modelData.isSeparator ? Theme.menuGap * 2 + 1 : Theme.trayMenuItemHeight

        Rectangle {
          anchors.centerIn: parent
          visible: entryRow.modelData.isSeparator
          width: parent.width - 24
          height: 1
          color: Theme.divider
        }

        MenuItem {
          anchors.fill: parent
          visible: !entryRow.modelData.isSeparator
          enabled: entryRow.modelData.enabled
          opacity: enabled ? 1 : 0.45
          implicitHeight: Theme.trayMenuItemHeight
          title: entryRow.modelData.text.replace(/_/g, "")
          icon: entryRow.checkable ? (entryRow.modelData.buttonType === QsMenuButtonType.RadioButton ? (entryRow.checked ? "radio_button_checked" : "radio_button_unchecked") : (entryRow.checked ? "check_box" : "check_box_outline_blank")) : ""
          leading: !entryRow.checkable && entryRow.modelData.icon !== "" ? entryIcon : null
          onClicked: root.enter(entryRow.modelData)

          Component {
            id: entryIcon

            AppIcon {
              size: Theme.menuIconSize
              sources: Tray.iconSources(entryRow.modelData.icon)
            }
          }

          Icon {
            visible: entryRow.modelData.hasChildren
            text: "chevron_right"
            color: Theme.textVariant
            size: Theme.menuIconSize
          }
        }
      }
    }
  }
}
