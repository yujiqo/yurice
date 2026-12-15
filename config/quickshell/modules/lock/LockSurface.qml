pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Item {
  id: root

  property string wallpaper: ""
  property size imageSize: Qt.size(0, 0)
  property var wallpaperFrame: null
  property url snapshot
  property real reveal: 1
  property bool interactive: true
  property bool primary: true
  property string avatar: ""
  property string userName: ""
  property bool promptOpen: false
  property bool busy: false
  property string error: ""
  property bool firmwareAvailable: false
  property string armed: ""
  property string placeholder: "Password"
  property bool canSwitchUser: false
  property string timeText: ""
  property string dateText: ""
  property bool batteryAvailable: false
  property int batteryPercent: 0
  property bool batteryPlugged: false
  property color batteryColor: Theme.text
  property bool capsLock: false
  property string layoutName: ""
  property alias dateExtras: dateSlot.data
  property alias extras: extrasSlot.data
  readonly property real lockScale: 1 + Theme.lockZoom * (1 - reveal)

  readonly property var powerActions: {
    const list = [
      {
        id: "reboot",
        icon: "restart_alt",
        label: "Reboot"
      },
      {
        id: "poweroff",
        icon: "power_settings_new",
        label: "Power off"
      }
    ];
    if (firmwareAvailable)
      list.unshift({
        id: "firmware",
        icon: "memory",
        label: "Firmware setup"
      });
    return list;
  }

  readonly property bool wallpaperReady: wallpaper === "" || wallpaperImage.status === Image.Ready || wallpaperImage.status === Image.Error

  signal ready
  signal promptRequested
  signal promptDismissed
  signal submitted(string password)
  signal powerRequested(string action)
  signal userSwitchRequested(int delta)

  property string pendingText: ""
  readonly property var ignoredKeys: [Qt.Key_Escape, Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_AltGr, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Hyper_L, Qt.Key_Hyper_R, Qt.Key_CapsLock, Qt.Key_NumLock, Qt.Key_ScrollLock]

  Keys.onPressed: event => {
    event.accepted = true;
    if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
      return;
    if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier) || root.ignoredKeys.includes(event.key)) {
      event.accepted = false;
      return;
    }
    if (!root.interactive)
      return;
    if (root.canSwitchUser && [Qt.Key_Left, Qt.Key_Right, Qt.Key_H, Qt.Key_L].includes(event.key)) {
      root.userSwitchRequested(event.key === Qt.Key_Left || event.key === Qt.Key_H ? -1 : 1);
      return;
    }
    if (root.promptOpen)
      return;
    const typed = event.text.length === 1 && event.text >= " " && event.key !== Qt.Key_Space ? event.text : "";
    root.pendingText = typed;
    root.promptRequested();
    root.pendingText = "";
  }

  function reportReady() {
    if (wallpaperReady && imageSize.width > 0)
      ready();
  }

  focus: true
  onWallpaperReadyChanged: reportReady()
  onImageSizeChanged: reportReady()
  Component.onCompleted: {
    forceActiveFocus();
    reportReady();
  }

  onPromptOpenChanged: {
    if (promptOpen)
      field.text = pendingText;
    pendingText = "";
    if (promptOpen && primary)
      field.focusInput();
    else
      root.forceActiveFocus();
  }
  onPrimaryChanged: {
    if (promptOpen && primary)
      field.focusInput();
    else
      root.forceActiveFocus();
  }
  onBusyChanged: {
    if (!busy && promptOpen && primary) {
      field.text = "";
      field.focusInput();
    }
  }

  function activatePower(action) {
    if (armed !== action) {
      armed = action;
      disarm.restart();
      return;
    }
    armed = "";
    root.powerRequested(action);
  }

  Spring {
    id: stage
    target: root.promptOpen ? 1 : 0
    Component.onCompleted: snap()
  }

  Timer {
    id: disarm
    interval: 3000
    onTriggered: root.armed = ""
  }

  Rectangle {
    anchors.fill: parent
    color: Theme.surfaceContainerHigh
    opacity: root.reveal
    scale: root.lockScale
  }

  CroppedImage {
    id: wallpaperImage
    anchors.fill: parent
    source: root.imageSize.width > 0 ? Paths.fileUrl(root.wallpaper) : ""
    frame: root.wallpaperFrame
    pixelSize: root.imageSize
    opacity: root.reveal
    scale: root.lockScale
  }

  Rectangle {
    anchors.fill: parent
    color: Theme.surface
    opacity: Theme.lockWallpaperDim * root.reveal
    scale: root.lockScale
  }

  Image {
    id: snapshotImage
    anchors.fill: parent
    source: root.snapshot
    cache: false
    visible: false
  }

  Blur {
    anchors.fill: parent
    source: snapshotImage
    visible: root.reveal < 1 && snapshotImage.status === Image.Ready
    amount: root.reveal
    opacity: 1 - root.reveal
    scale: 1 - Theme.lockZoom * root.reveal
  }

  Item {
    anchors.fill: parent
    enabled: root.interactive
    opacity: root.reveal
    scale: root.lockScale

    MouseArea {
      anchors.fill: parent
      onClicked: root.promptRequested()
    }

    Item {
      id: clock

      readonly property real idleY: (parent.height - height) / 2
      readonly property real promptY: parent.height * Theme.lockClockTop + Theme.lockEdgeMargin / 2

      anchors.horizontalCenter: parent.horizontalCenter
      y: idleY + (promptY - idleY) * stage.value
      width: clockColumn.implicitWidth
      height: clockColumn.implicitHeight
      visible: root.timeText !== ""

      Item {
        id: clockShadow
        anchors.centerIn: parent
        anchors.verticalCenterOffset: Theme.lockClockShadowOffset
        width: parent.width + Theme.lockEdgeMargin * 2
        height: parent.height + Theme.lockEdgeMargin * 2

        Column {
          anchors.centerIn: parent

          Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.timeText
            color: Theme.surface
            pixelSize: Theme.lockClockSize
          }

          Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: dateRow.spacing

            Label {
              anchors.verticalCenter: parent.verticalCenter
              text: root.dateText
              color: Theme.surface
              pixelSize: Theme.lockDateSize
            }

            Item {
              width: dateSlot.width
              height: 1
              visible: dateSlot.visible
            }
          }
        }
      }

      Blur {
        anchors.fill: clockShadow
        source: clockShadow
        levels: Theme.lockClockShadowBlur
      }

      Column {
        id: clockColumn

        Label {
          id: timeLabel
          anchors.horizontalCenter: parent.horizontalCenter
          text: root.timeText
          pixelSize: Theme.lockClockSize
        }

        Row {
          id: dateRow
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: Theme.pillSegmentGap * 2

          Label {
            anchors.verticalCenter: parent.verticalCenter
            text: root.dateText
            color: Theme.clock
            pixelSize: Theme.lockDateSize
          }

          Row {
            id: dateSlot
            anchors.verticalCenter: parent.verticalCenter
            visible: visibleChildren.length > 0
            spacing: Theme.pillIconGap
          }
        }
      }
    }

    Column {
      id: user

      readonly property real idleScale: Theme.lockUserIdleScale
      readonly property real idleY: parent.height - Theme.lockEdgeMargin * 2 - Theme.lockPillHeight - (avatar.height + spacing + userRow.height) * idleScale
      readonly property real promptY: (parent.height - height) / 2

      anchors.horizontalCenter: parent.horizontalCenter
      y: idleY + (promptY - idleY) * stage.value
      width: 340
      spacing: 14
      transformOrigin: Item.Top
      scale: idleScale + (1 - idleScale) * stage.value

      Avatar {
        id: avatar
        anchors.horizontalCenter: parent.horizontalCenter
        width: 128
        height: 128
        path: root.avatar
        fallbackColor: Theme.surfaceContainerHigh
        iconColor: Theme.textVariant
        iconSize: 64

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.promptRequested()
        }
      }

      Column {
        width: parent.width

        Row {
          id: userRow
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: 6

          IconButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.canSwitchUser
            activeFocusOnTab: false
            color: Theme.surface
            icon: "chevron_left"
            onClicked: root.userSwitchRequested(-1)
          }

          Rectangle {
            width: userLabel.implicitWidth + 32
            height: 40
            radius: height / 2
            color: Theme.surface

            Label {
              id: userLabel
              anchors.centerIn: parent
              text: root.userName
              pixelSize: Theme.menuTitleSize + 3
            }
          }

          IconButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.canSwitchUser
            activeFocusOnTab: false
            color: Theme.surface
            icon: "chevron_right"
            onClicked: root.userSwitchRequested(1)
          }
        }

        Collapse {
          width: parent.width
          leading: 14
          shown: root.promptOpen && root.primary

          PasswordField {
            id: field
            width: parent.width
            placeholder: root.placeholder
            onAccepted: text => root.submitted(text)
            onCanceled: root.promptDismissed()
          }
        }
      }

      Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        height: Theme.lockHintHeight
        visible: root.primary

        Rectangle {
          anchors.centerIn: parent
          visible: root.busy || root.error !== ""
          width: root.busy ? height : errorLabel.implicitWidth + 28
          height: parent.height
          radius: height / 2
          color: Theme.surface

          Spinner {
            anchors.centerIn: parent
            visible: root.busy
            tint: Theme.text
          }

          Label {
            id: errorLabel
            anchors.centerIn: parent
            visible: !root.busy
            text: root.error
            pixelSize: Theme.menuTitleSize
          }
        }

        Rectangle {
          id: hint

          readonly property bool shown: !root.busy && root.error === "" && root.promptOpen && (root.capsLock || root.layoutName !== "")

          anchors.centerIn: parent
          width: hintRow.implicitWidth + Theme.lockHintHeight / 2
          height: parent.height
          radius: height / 2
          color: Theme.surface
          clip: true
          opacity: hintAppear.progress
          scale: 0.9 + 0.1 * hintAppear.progress
          visible: hintAppear.value > 0.001

          Spring {
            id: hintAppear
            target: hint.shown ? 1 : 0
            Component.onCompleted: snap()
          }

          Row {
            id: hintRow
            anchors.centerIn: parent

            Reveal {
              shown: root.layoutName !== ""
              leading: 0

              Row {
                spacing: Theme.pillIconGap

                Icon {
                  anchors.verticalCenter: parent.verticalCenter
                  text: "keyboard"
                  color: Theme.textVariant
                  size: Theme.menuIconSize
                }

                Label {
                  anchors.verticalCenter: parent.verticalCenter
                  text: root.layoutName
                  smooth: true
                  pixelSize: Theme.menuTitleSize
                }
              }
            }

            Reveal {
              shown: root.capsLock
              leading: root.layoutName !== "" ? Theme.pillSegmentGap * 1.5 : 0

              Row {
                spacing: Theme.pillIconGap

                Icon {
                  anchors.verticalCenter: parent.verticalCenter
                  text: "keyboard_capslock"
                  color: Theme.warn
                  size: Theme.menuIconSize
                  fill: 1
                }

                Label {
                  anchors.verticalCenter: parent.verticalCenter
                  text: "Caps Lock"
                  color: Theme.warn
                  pixelSize: Theme.menuTitleSize
                }
              }
            }
          }
        }
      }
    }

    Rectangle {
      anchors.top: parent.top
      anchors.right: parent.right
      anchors.margins: Theme.lockEdgeMargin
      visible: root.batteryAvailable
      width: batteryRow.implicitWidth + 28
      height: Theme.lockPillHeight
      radius: height / 2
      color: Theme.surface

      Row {
        id: batteryRow
        anchors.centerIn: parent
        spacing: Theme.pillIconGap

        Label {
          anchors.verticalCenter: parent.verticalCenter
          text: root.batteryPercent + "%"
        }

        BatteryGlyph {
          anchors.verticalCenter: parent.verticalCenter
          percent: root.batteryPercent
          plugged: root.batteryPlugged
          color: root.batteryColor
        }
      }
    }

    Item {
      id: extrasSlot
      anchors.left: parent.left
      anchors.bottom: parent.bottom
      anchors.margins: Theme.lockEdgeMargin
      width: childrenRect.width
      height: childrenRect.height
      visible: root.primary
    }

    Row {
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.margins: Theme.lockEdgeMargin
      spacing: 8

      Repeater {
        model: root.powerActions

        Rectangle {
          id: powerButton

          required property var modelData
          readonly property bool isArmed: root.armed === modelData.id

          anchors.verticalCenter: parent.verticalCenter
          width: buttonRow.implicitWidth + 24
          height: Theme.lockPillHeight
          radius: height / 2
          color: isArmed ? Theme.error : buttonMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surface
          scale: buttonMouse.pressed ? Theme.pressScale : 1

          Behavior on color {
            ColorAnimation {
              duration: Theme.animHover
            }
          }
          Behavior on scale {
            NumberAnimation {
              duration: Theme.animPress
            }
          }

          Row {
            id: buttonRow
            anchors.centerIn: parent
            height: parent.height

            Icon {
              anchors.verticalCenter: parent.verticalCenter
              text: powerButton.modelData.icon
              color: powerButton.isArmed ? Theme.surface : Theme.text
              size: Theme.menuIconSize
            }

            Reveal {
              anchors.verticalCenter: parent.verticalCenter
              shown: powerButton.isArmed || buttonMouse.containsMouse
              leading: 8

              Label {
                text: powerButton.isArmed ? "Press again" : powerButton.modelData.label
                color: powerButton.isArmed ? Theme.surface : Theme.text
                pixelSize: Theme.menuSubtitleSize + 1
              }
            }
          }

          MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.activatePower(powerButton.modelData.id)
          }
        }
      }
    }
  }
}
