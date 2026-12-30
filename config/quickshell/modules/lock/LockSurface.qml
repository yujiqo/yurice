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
  property var users: []
  property int selected: 0
  property bool promptOpen: false
  property bool busy: false
  property string error: ""
  property bool firmwareAvailable: false
  property string armed: ""
  property string placeholder: "Password"
  property int mirrorLength: 0
  readonly property string mirrorText: "*".repeat(mirrorLength)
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
  readonly property alias backdrop: glassBackdrop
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

  property CroppedImage wallpaperFront: wallpaperA
  readonly property CroppedImage wallpaperBack: wallpaperFront === wallpaperA ? wallpaperB : wallpaperA
  readonly property url wallpaperUrl: imageSize.width > 0 && wallpaper !== "" ? Paths.fileUrl(wallpaper) : ""
  property real wallpaperMix: 0
  readonly property bool wallpaperReady: wallpaper === "" || wallpaperFront.status === Image.Ready || wallpaperFront.status === Image.Error

  signal ready
  signal promptRequested
  signal promptDismissed
  signal submitted(string password)
  signal typed(int length)
  signal powerRequested(string action)
  signal userSelected(int index)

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
    if (root.users.length > 1 && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
      const step = event.key === Qt.Key_Left ? -1 : 1;
      root.userSelected((root.selected + step + root.users.length) % root.users.length);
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
  onWallpaperUrlChanged: loadWallpaper()
  Component.onCompleted: {
    forceActiveFocus();
    loadWallpaper();
    reportReady();
  }

  function loadWallpaper() {
    if (wallpaperFade.running) {
      wallpaperFade.stop();
      swapWallpaper();
    }
    if (wallpaperFront.source.toString() === wallpaperUrl.toString())
      return;
    if (wallpaperFront.source.toString() === "") {
      wallpaperFront.source = wallpaperUrl;
      return;
    }
    wallpaperBack.source = wallpaperUrl;
    fadeWallpaper(wallpaperBack);
  }

  function fadeWallpaper(image) {
    if (image === wallpaperBack && image.source.toString() === wallpaperUrl.toString() && image.status !== Image.Loading)
      wallpaperFade.restart();
  }

  function swapWallpaper() {
    const old = wallpaperFront;
    wallpaperFront = wallpaperBack;
    wallpaperMix = 0;
    old.source = "";
  }

  onPromptOpenChanged: {
    if (promptOpen)
      field.text = primary ? pendingText : mirrorText;
    pendingText = "";
    if (promptOpen && primary)
      field.focusInput();
    else
      root.forceActiveFocus();
  }
  onPrimaryChanged: {
    field.text = primary ? "" : mirrorText;
    if (promptOpen && primary)
      field.focusInput();
    else
      root.forceActiveFocus();
  }
  onMirrorTextChanged: {
    if (!primary)
      field.text = mirrorText;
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

  NumberAnimation {
    id: wallpaperFade
    target: root
    property: "wallpaperMix"
    from: 0
    to: 1
    duration: Theme.animWallpaper
    easing.type: Theme.easeInOut
    onFinished: root.swapWallpaper()
  }

  component WallpaperLayer: CroppedImage {
    id: wallpaperLayer

    anchors.fill: parent
    frame: root.wallpaperFrame
    pixelSize: root.imageSize
    opacity: root.wallpaperFront === wallpaperLayer ? 1 - root.wallpaperMix : root.wallpaperMix
    onStatusChanged: root.fadeWallpaper(wallpaperLayer)
  }

  Rectangle {
    anchors.fill: parent
    color: Theme.surfaceContainerHigh
    opacity: root.reveal
    scale: root.lockScale
  }

  Item {
    id: wallpaperLayers
    anchors.fill: parent
    opacity: root.reveal
    scale: root.lockScale

    WallpaperLayer {
      id: wallpaperA
    }

    WallpaperLayer {
      id: wallpaperB
    }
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
    id: content

    readonly property real cardHeight: Theme.lockAvatarSize + Theme.lockUserSpacing + Theme.lockNameHeight
    readonly property real rowBottom: height - Theme.lockEdgeMargin * 2 - Theme.lockPillHeight
    readonly property real promptTop: (height - cardHeight - promptBlock.height) / 2

    anchors.fill: parent
    enabled: root.interactive
    opacity: root.reveal
    scale: root.lockScale

    Backdrop {
      id: glassBackdrop
      anchors.fill: parent
      target: wallpaperLayers
    }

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

    Row {
      id: userRow
      x: (parent.width - width) / 2

      Repeater {
        model: root.users

        Item {
          id: slot

          required property var modelData
          required property int index
          readonly property bool isSelected: index === root.selected
          readonly property real rowScale: Theme.lockUserRowScale + (Theme.lockUserIdleScale - Theme.lockUserRowScale) * emphasis.value
          readonly property real rowTop: content.rowBottom - card.height * rowScale
          readonly property real rowCenterX: userRow.x + x + width / 2

          width: (card.width * rowScale + Theme.lockUserGap) * (1 - lift.progress)
          height: card.height

          Spring {
            id: emphasis
            target: slot.isSelected ? 1 : 0
            Component.onCompleted: snap()
          }

          Spring {
            id: lift
            target: slot.isSelected && root.promptOpen ? 1 : 0
            Component.onCompleted: snap()
          }

          Item {
            id: card

            parent: content
            z: lift.value > 0 ? 1 : 0
            x: slot.rowCenterX + (content.width / 2 - slot.rowCenterX) * lift.value - width / 2
            y: slot.rowTop + (content.promptTop - slot.rowTop) * lift.value
            width: cardColumn.implicitWidth
            height: cardColumn.implicitHeight
            transformOrigin: Item.Top
            scale: slot.rowScale + (1 - slot.rowScale) * lift.value

            Column {
              id: cardColumn
              spacing: Theme.lockUserSpacing

              Avatar {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.lockAvatarSize
                height: Theme.lockAvatarSize
                path: slot.modelData.avatar
                fallbackColor: Theme.surfaceContainerHigh
                iconColor: Theme.textVariant
                iconSize: Theme.lockAvatarSize / 2
              }

              Rectangle {
                id: namePill
                anchors.horizontalCenter: parent.horizontalCenter
                width: nameLabel.implicitWidth + 32
                height: Theme.lockNameHeight
                radius: Theme.corner(height / 2)
                color: Theme.panelSurface

                GlassPane {
                  backdrop: glassBackdrop
                  radius: namePill.radius
                }

                Label {
                  id: nameLabel
                  anchors.centerIn: parent
                  text: slot.modelData.name
                  pixelSize: Theme.menuTitleSize + 3
                }
              }
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                if (!slot.isSelected)
                  root.userSelected(slot.index);
                root.promptRequested();
              }
            }
          }
        }
      }
    }

    Column {
      id: promptBlock
      anchors.horizontalCenter: parent.horizontalCenter
      y: content.promptTop + content.cardHeight
      width: Theme.lockUserWidth
      spacing: Theme.lockUserSpacing

      Collapse {
        width: parent.width
        leading: Theme.lockUserSpacing
        shown: root.promptOpen

        PasswordField {
          id: field
          width: parent.width
          enabled: root.primary
          placeholder: root.placeholder
          onTextChanged: {
            if (root.primary)
              root.typed(text.length);
          }
          onAccepted: text => root.submitted(text)
          onCanceled: root.promptDismissed()
          trailing: [
            Reveal {
              shown: root.layoutName !== ""
              leading: 0

              Label {
                text: root.layoutName
                smooth: true
                color: Theme.textVariant
                pixelSize: Theme.menuTitleSize
              }
            },
            Reveal {
              shown: root.capsLock
              leading: root.layoutName !== "" ? Theme.pillIconGap : 0

              Icon {
                text: "keyboard_capslock"
                color: Theme.warn
                size: Theme.menuIconSize
                fill: 1
              }
            }
          ]
        }
      }

      Item {
        width: parent.width
        height: Theme.lockHintHeight

        Rectangle {
          id: hintPill
          anchors.centerIn: parent
          visible: root.busy || root.error !== ""
          width: root.busy ? height : errorLabel.implicitWidth + 28
          height: parent.height
          radius: Theme.corner(height / 2)
          color: Theme.panelSurface

          GlassPane {
            backdrop: glassBackdrop
            radius: hintPill.radius
          }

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
      }
    }

    Rectangle {
      id: batteryPill
      anchors.top: parent.top
      anchors.right: parent.right
      anchors.margins: Theme.lockEdgeMargin
      visible: root.batteryAvailable
      width: batteryRow.implicitWidth + 28
      height: Theme.lockPillHeight
      radius: Theme.corner(height / 2)
      color: Theme.panelSurface

      GlassPane {
        backdrop: glassBackdrop
        radius: batteryPill.radius
      }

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
          radius: Theme.corner(height / 2)
          color: isArmed ? Theme.error : buttonMouse.containsMouse ? Theme.glassy(Theme.surfaceContainerHighest, Theme.panelGlassOpacity) : Theme.panelSurface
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

          GlassPane {
            backdrop: glassBackdrop
            radius: powerButton.radius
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
