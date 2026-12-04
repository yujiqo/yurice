pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  property var island: null
  property string hoveredId: ""
  property string focusedId: ""
  readonly property var labelApp: Dock.appsById[hoveredId || focusedId] ?? null
  property string labelText: ""

  onLabelAppChanged: {
    if (labelApp)
      labelText = Dock.name(labelApp);
  }

  spacing: 2
  bottomPadding: 4

  function focusInitial() {
    const focusedApp = Dock.apps.findIndex(app => app.focused);
    const item = repeater.itemAt(Math.max(0, focusedApp));
    if (item)
      root.island.focusOn(item.button);
  }

  function finish() {
    root.island.dismissed();
  }

  Connections {
    target: root.island?.host ?? null
    function onGlancingChanged() {
      if (!root.island.host.glancing && root.focusedId === "")
        root.focusInitial();
    }
  }

  Component.onCompleted: {
    if (!(island?.host?.glancing ?? false))
      Qt.callLater(focusInitial);
  }

  IdListModel {
    id: appIds
    ids: Dock.apps.map(app => app.id)
  }

  EmptyState {
    visible: appIds.model.count === 0
    text: "Pin apps in the user panel's settings"
  }

  Item {
    width: parent.width
    height: flow.height
    visible: appIds.model.count > 0

    Flow {
      id: flow
      anchors.horizontalCenter: parent.horizontalCenter
      width: Math.min(parent.width, root.island?.dockContentWidth ?? parent.width)
      spacing: Theme.dockGap

      Repeater {
        id: repeater
        model: appIds.model

        Row {
          id: slot

          required property string itemId
          readonly property string appId: itemId
          required property int index
          readonly property var app: Dock.appsById[appId] ?? null
          readonly property bool firstRunning: !(app?.pinned ?? true) && index === Dock.pinnedCount && Dock.pinnedCount > 0
          property alias button: button

          spacing: Theme.dockGap

          Rectangle {
            visible: slot.firstRunning
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: Theme.dockIconSize - 6
            color: Theme.divider
          }

          Rectangle {
            id: button

            activeFocusOnTab: true
            width: Theme.dockCell
            height: Theme.dockCell
            radius: Theme.menuItemRadius
            color: mouse.containsMouse || activeFocus ? Theme.surfaceContainerHigh : Qt.alpha(Theme.surfaceContainerHigh, 0)

            function keyActivate() {
              const launching = (slot.app?.windows.length ?? 0) === 0;
              Dock.activate(slot.app);
              if (launching)
                root.finish();
            }

            onActiveFocusChanged: {
              if (activeFocus)
                root.focusedId = slot.appId;
              else if (root.focusedId === slot.appId)
                root.focusedId = "";
            }

            Keys.onPressed: event => {
              if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                return;
              if (event.key === Qt.Key_N) {
                Dock.launch(slot.app);
                root.finish();
                event.accepted = true;
              } else if (event.key === Qt.Key_P) {
                Dock.togglePin(slot.app);
                event.accepted = true;
              }
            }

            Behavior on color {
              ColorAnimation {
                duration: Theme.animHover
              }
            }

            AppIcon {
              anchors.centerIn: parent
              anchors.verticalCenterOffset: -3
              size: Theme.dockIconSize
              sources: Dock.iconSources(slot.app)
              fallbackText: Dock.name(slot.app)
            }

            Row {
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.bottom: parent.bottom
              anchors.bottomMargin: 3
              spacing: 3

              Repeater {
                model: Math.min(slot.app?.windows.length ?? 0, 3)

                Rectangle {
                  width: slot.app?.focused ? Theme.dockDotActive : Theme.dockDot
                  height: Theme.dockDot
                  radius: height / 2
                  color: slot.app?.urgent ? Theme.wsUrgent : slot.app?.focused ? Theme.wsActive : Theme.wsOccupied

                  Behavior on width {
                    NumberAnimation {
                      duration: Theme.animMove
                      easing.type: Theme.easeOut
                    }
                  }
                }
              }
            }

            FocusRing {}

            MouseArea {
              id: mouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              acceptedButtons: Qt.LeftButton | Qt.MiddleButton
              onContainsMouseChanged: {
                if (containsMouse)
                  root.hoveredId = slot.appId;
                else if (root.hoveredId === slot.appId)
                  root.hoveredId = "";
              }
              onClicked: event => {
                if (event.button === Qt.MiddleButton)
                  Dock.launch(slot.app);
                else
                  Dock.activate(slot.app);
              }
            }
          }
        }
      }
    }
  }

  Item {
    width: parent.width
    height: 24
    visible: appIds.model.count > 0

    Label {
      anchors.centerIn: parent
      maxWidth: parent.width
      text: root.labelText
      smooth: true
      opacity: root.labelApp ? 1 : 0
      color: Theme.textVariant
      pixelSize: Theme.menuSubtitleSize

      Behavior on opacity {
        NumberAnimation {
          duration: Theme.animHover
        }
      }
    }
  }
}
