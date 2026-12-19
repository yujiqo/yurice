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

  property real naturalSlotsWidth: 0
  readonly property real maxContentWidth: Theme.dockMaxWidth - Theme.panelPadding * 2
  readonly property real iconScale: naturalSlotsWidth > Theme.dockGap ? Math.min(1, maxContentWidth / (naturalSlotsWidth - Theme.dockGap)) : 1
  readonly property real slotsWidth: naturalSlotsWidth > 0 ? (naturalSlotsWidth - Theme.dockGap) * iconScale + Theme.dockGap : 0
  property int movingSlots: 0

  function focusInitial() {
    const focusedApp = Dock.apps.find(app => app.focused) ?? Dock.apps[0];
    const item = repeater.itemAt(Math.max(0, appIds.indexOf(focusedApp?.id ?? "")));
    if (item)
      root.island.focusOn(item.button);
  }

  function measureSlots() {
    let total = 0;
    for (let i = 0; i < repeater.count; i++)
      total += repeater.itemAt(i)?.naturalWidth ?? 0;
    naturalSlotsWidth = total;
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

  Timer {
    id: initialFocus
    interval: 0
    onTriggered: root.focusInitial()
  }

  Component.onCompleted: {
    if (!(island?.host?.glancing ?? false))
      initialFocus.start();
  }

  Binding {
    target: root.island
    property: "dockSlotsWidth"
    value: root.slotsWidth
    when: root.island !== null && root.slotsWidth > 0
  }

  Binding {
    target: root.island
    property: "dockResizing"
    value: root.movingSlots > 0
    when: root.island !== null
  }

  IdListModel {
    id: appIds
    ids: Dock.apps.map(app => app.id)
    holdLeaving: true
  }

  EmptyState {
    visible: appIds.model.count === 0
    text: "Pin apps in the user panel's settings"
  }

  Item {
    width: parent.width
    height: Theme.dockCell * root.iconScale
    visible: appIds.model.count > 0

    Row {
      y: -Theme.dockGap * root.iconScale / 2
      anchors.horizontalCenter: parent.horizontalCenter

      Repeater {
        id: repeater
        model: appIds.model
        onItemAdded: root.measureSlots()
        onItemRemoved: root.measureSlots()

        Item {
          id: slot

          required property string itemId
          required property bool leaving
          required property bool entering
          readonly property string appId: itemId
          readonly property var liveApp: Dock.appsById[appId] ?? null
          property var keptApp: null
          readonly property var app: liveApp ?? keptApp
          readonly property bool firstRunning: !leaving && !(app?.pinned ?? true) && Dock.pinnedCount > 0 && Dock.apps[Dock.pinnedCount]?.id === appId
          readonly property real fullWidth: Theme.dockCell + Theme.dockGap + (firstRunning ? Theme.dockGap + 1 : 0)
          property alias button: button

          readonly property real naturalWidth: fullWidth * presence.progress

          width: naturalWidth * root.iconScale
          height: (Theme.dockCell + Theme.dockGap) * root.iconScale

          onLiveAppChanged: {
            if (liveApp)
              keptApp = liveApp;
          }
          onNaturalWidthChanged: root.measureSlots()
          Component.onCompleted: keptApp = liveApp
          Component.onDestruction: {
            if (presence.running)
              root.movingSlots--;
          }

          Spring {
            id: presence
            target: slot.leaving ? 0 : 1
            onRunningChanged: root.movingSlots += running ? 1 : -1
            onSettled: {
              if (slot.leaving)
                appIds.release(slot.itemId);
            }
            Component.onCompleted: {
              if (slot.entering)
                start();
              else
                snap();
            }
          }

          Row {
            anchors.centerIn: parent
            spacing: Theme.dockGap
            opacity: presence.progress
            scale: (Theme.enterScale + (1 - Theme.enterScale) * presence.progress) * root.iconScale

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
              enabled: !slot.leaving
              width: Theme.dockCell
              height: Theme.dockCell
              radius: Theme.corner(Theme.menuItemRadius)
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
                    radius: Theme.corner(height / 2)
                    color: slot.app?.urgent ? Theme.wsUrgent : slot.app?.focused ? Theme.wsActive : Theme.wsOccupied

                    Behavior on width {
                      NumberAnimation {
                        duration: Theme.animMove
                        easing.type: Theme.easeOut
                        easing.overshoot: Theme.easeOvershoot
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
