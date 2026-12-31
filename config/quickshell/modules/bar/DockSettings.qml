pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  property Flickable scroller: null
  property var draft: null
  property string carriedId: ""
  readonly property bool carrying: carriedId !== ""

  width: parent?.width ?? 0

  function take(id) {
    place();
    draft = Dock.pinned;
    carriedId = id;
  }

  function shownIds() {
    return draft.filter(id => Dock.appsById[id]);
  }

  function carryTo(index) {
    const target = shownIds()[index];
    if (target && target !== carriedId)
      draft = Dock.moved(draft, carriedId, target);
  }

  function step(direction) {
    carryTo(shownIds().indexOf(carriedId) + direction);
  }

  function place() {
    if (!carrying)
      return;
    const order = draft;
    carriedId = "";
    Dock.reorder(order);
    draft = null;
  }

  function cancel() {
    carriedId = "";
    draft = null;
  }

  function reveal(top, height, limit) {
    if (!scroller)
      return;
    const y = mapToItem(scroller.contentItem, 0, top).y;
    const above = scroller.contentY - y;
    const below = y + height - scroller.contentY - scroller.height;
    if (above > 0)
      scroller.contentY -= Math.min(limit, above);
    else if (below > 0)
      scroller.contentY += Math.min(limit, below, -above);
  }

  function pin(entry) {
    if (!entry)
      return;
    Dock.pin(entry.id);
    search.text = "";
    search.forceActiveFocus();
  }

  Connections {
    target: Dock
    function onPinnedChanged() {
      root.cancel();
    }
  }

  IdListModel {
    id: pinnedIds
    ids: root.draft ?? Dock.pinned
  }

  ListView {
    id: list

    width: parent.width
    height: contentHeight
    interactive: false
    currentIndex: -1
    model: pinnedIds.model

    move: Transition {
      NumberAnimation {
        properties: "y"
        duration: Theme.animMove
        easing.type: Theme.easeOut
      }
    }
    moveDisplaced: Transition {
      NumberAnimation {
        properties: "y"
        duration: Theme.animMove
        easing.type: Theme.easeOut
      }
    }
    displaced: Transition {
      NumberAnimation {
        properties: "y"
        duration: Theme.animMove
        easing.type: Theme.easeOut
      }
    }

    delegate: Collapse {
      id: slot

      required property string itemId
      required property bool entering
      readonly property var app: Dock.appsById[itemId] ?? null
      readonly property bool carried: root.carriedId === itemId
      readonly property bool dragged: carried && dragArea.dragging
      property bool removing: false
      property bool handleFocused: false
      property real dragTop: 0
      property real settle: 0

      width: ListView.view.width
      animateIn: entering
      shown: app !== null && !removing
      z: carried ? 2 : settle !== 0 ? 1 : 0
      transform: Translate {
        y: slot.dragged ? slot.dragTop - slot.y : slot.settle
      }

      onVisibleChanged: {
        if (!visible && removing)
          Dock.unpin(itemId);
      }
      onDraggedChanged: {
        if (dragged) {
          settling.stop();
          return;
        }
        settle = dragTop - y;
        settling.start();
      }

      NumberAnimation {
        id: settling
        target: slot
        property: "settle"
        to: 0
        duration: Theme.animMove
        easing.type: Theme.easeOut
      }

      FrameAnimation {
        running: slot.carried
        onTriggered: {
          if (slot.dragged)
            dragArea.follow();
          root.reveal(list.y + (slot.dragged ? slot.dragTop : slot.y), slot.height, Theme.dragScrollSpeed * frameTime);
        }
      }

      MenuItem {
        id: pinnedRow

        x: 4
        width: parent.width - 8
        activeFocusOnTab: false
        active: slot.carried
        title: Dock.name(slot.app)
        smoothSubtitle: true
        subtitle: slot.dragged || !slot.handleFocused ? "" : slot.carried ? "↑↓ · Enter to place" : "Enter to move"
        leading: Component {
          Row {
            spacing: 8

            Rectangle {
              id: handle

              function keyActivate() {
                root.take(slot.itemId);
              }

              anchors.verticalCenter: parent.verticalCenter
              activeFocusOnTab: true
              width: 28
              height: 32
              radius: Theme.corner(8)
              color: "transparent"

              onActiveFocusChanged: {
                slot.handleFocused = activeFocus;
                if (!activeFocus && slot.carried && !slot.dragged)
                  root.place();
              }

              Keys.onPressed: event => {
                if (!slot.carried)
                  return;
                event.accepted = true;
                switch (event.key) {
                case Qt.Key_K:
                case Qt.Key_Up:
                  root.step(-1);
                  break;
                case Qt.Key_J:
                case Qt.Key_Down:
                  root.step(1);
                  break;
                case Qt.Key_Return:
                case Qt.Key_Enter:
                case Qt.Key_Space:
                  if (!event.isAutoRepeat)
                    root.place();
                  break;
                case Qt.Key_Escape:
                  root.cancel();
                  break;
                }
              }

              Icon {
                anchors.centerIn: parent
                text: "drag_indicator"
                color: slot.carried ? Theme.textOnPrimary : Theme.textVariant
                size: Theme.menuIconSize
              }

              FocusRing {
                border.color: slot.carried ? Qt.alpha(Theme.textOnPrimary, Theme.focusRingOpacity) : Theme.focusRing
              }
            }

            AppIcon {
              anchors.verticalCenter: parent.verticalCenter
              size: Theme.menuIconSize + 4
              sources: Dock.iconSources(slot.app)
              fallbackText: pinnedRow.title
              fallbackColor: slot.carried ? Theme.textOnPrimary : Theme.primary
            }
          }
        }

        IconButton {
          id: removeButton
          icon: "close"
          onAccent: slot.carried
          onClicked: slot.removing = true
        }
      }

      MouseArea {
        id: dragArea

        property real grabY: 0
        property real pointerY: 0
        property bool dragging: false

        x: pinnedRow.x
        width: pinnedRow.width - removeButton.width - 16
        height: pinnedRow.height
        enabled: !slot.removing
        preventStealing: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        function follow() {
          const pointer = list.mapFromItem(null, 0, pointerY).y;
          slot.dragTop = Math.max(0, Math.min(list.height - slot.height, pointer - grabY));
          root.carryTo(Math.floor((slot.dragTop + slot.height / 2) / slot.height));
        }

        onPressed: mouse => grabY = mouse.y
        onPositionChanged: mouse => {
          pointerY = mapToItem(null, 0, mouse.y).y;
          if (!dragging && Math.abs(mouse.y - grabY) >= drag.threshold) {
            slot.dragTop = slot.y;
            dragging = true;
            root.take(slot.itemId);
          }
          if (slot.dragged)
            follow();
        }
        onReleased: {
          if (slot.dragged)
            root.place();
          dragging = false;
        }
        onCanceled: {
          if (slot.dragged)
            root.cancel();
          dragging = false;
        }
      }
    }
  }

  Column {
    id: adder

    width: parent.width
    bottomPadding: 6

    TextField {
      id: search
      x: 8
      width: parent.width - 16
      implicitHeight: 40
      leadingIcon: "add"
      placeholder: "Add an app to the dock"
      escapeLeaves: true
      clearable: true
      onTextChanged: results.currentIndex = 0
      onKeyPressed: event => {
        switch (event.key) {
        case Qt.Key_Down:
        case Qt.Key_Tab:
          results.step(1);
          break;
        case Qt.Key_Up:
        case Qt.Key_Backtab:
          results.step(-1);
          break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
          root.pin(results.model[results.currentIndex]);
          break;
        default:
          return;
        }
        event.accepted = true;
      }

      IconButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: search.inputActiveFocus
        implicitWidth: 28
        implicitHeight: 28
        icon: "expand_less"
        onClicked: search.forceActiveFocus()
      }
    }

    Collapse {
      id: resultsSlot

      width: parent.width
      shown: search.inputActiveFocus
      leading: 6
      onHeightChanged: {
        if (shown)
          root.reveal(adder.y, adder.height, Infinity);
      }

      EmptyState {
        height: 56
        visible: results.count === 0
        text: "No apps found"
      }

      MenuList {
        id: results
        x: 4
        width: parent.width - 8
        followCurrent: true
        model: resultsSlot.visible ? Launcher.apps(search.text).filter(entry => !Dock.isPinned(entry.id)) : []
        onModelChanged: currentIndex = 0

        delegate: MenuItem {
          id: resultRow

          required property var modelData
          required property int index

          width: ListView.view.width
          activeFocusOnTab: false
          active: index === results.currentIndex
          title: modelData.name
          subtitle: modelData.genericName || modelData.comment || ""
          leading: Component {
            AppIcon {
              size: Theme.menuIconSize + 4
              sources: [Launcher.iconFor(resultRow.modelData.icon)].filter(source => source !== "")
              fallbackText: resultRow.title
              fallbackColor: resultRow.active ? Theme.textOnPrimary : Theme.primary
            }
          }
          onClicked: root.pin(modelData)
        }
      }
    }
  }
}
