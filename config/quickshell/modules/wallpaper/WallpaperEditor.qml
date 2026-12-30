pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.theme
import qs.components
import qs.services

PanelWindow {
  id: root

  property ShellScreen targetScreen: Quickshell.screens[0] ?? null
  property string path: ""
  property real centerX: 0.5
  property real centerY: 0.5
  property real zoom: 1
  readonly property real minZoom: 0.1

  property bool shown: false
  readonly property bool ready: picture.status === Image.Ready && measured
  readonly property real dpr: targetScreen?.devicePixelRatio ?? 1
  readonly property var image: Wallpapers.resolutions[path] ?? null
  readonly property bool measured: (image?.w ?? 0) > 0
  readonly property var screenSizes: Quickshell.screens.map(s => ({
        name: s.name,
        width: s.width * s.devicePixelRatio,
        height: s.height * s.devicePixelRatio
      }))
  readonly property var ratios: WallpaperCrops.screenRatios(screenSizes)
  readonly property real ratio: ratios[0]?.ratio ?? 16 / 9
  readonly property var crop: measured ? WallpaperCrops.placeFrame(image, ratio, centerX, centerY, zoom) : null
  readonly property int cropWidth: crop ? Math.round(crop.w * image.w) : 0
  readonly property int cropHeight: crop ? Math.round(crop.h * image.h) : 0
  readonly property bool soft: crop !== null && cropHeight < Math.max(...screenSizes.map(s => s.height))
  property bool smoothCrop: false
  property rect shownRect: crop ? Qt.rect(crop.x, crop.y, crop.w, crop.h) : Qt.rect(0, 0, 0, 0)
  readonly property var shownCrop: crop ? {
    x: shownRect.x,
    y: shownRect.y,
    w: shownRect.width,
    h: shownRect.height
  } : null

  screen: targetScreen
  visible: true
  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "yurice-wallpaper-editor"
  WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  color: "transparent"
  BackgroundEffect.blurRegion: BlurRegion {
    target: content
    inset: 0
  }
  mask: Region {
    item: root.shown ? content : null
  }

  Component.onDestruction: WallpaperCrops.editing = ""

  Connections {
    target: WallpaperCrops
    function onEditingChanged() {
      if (WallpaperCrops.editing !== "")
        root.open(WallpaperCrops.editing);
      else
        root.shown = false;
    }
  }

  Timer {
    interval: Theme.animMove
    running: !root.shown && root.path !== ""
    onTriggered: root.path = ""
  }

  Behavior on shownRect {
    enabled: root.smoothCrop
    PropertyAnimation {
      duration: Theme.animMove
      easing.type: Theme.easeOut
      easing.overshoot: Theme.easeOvershoot
    }
  }

  function open(file) {
    targetScreen = Quickshell.screens.find(s => s.name === Niri.activeOutput) ?? targetScreen;
    smoothCrop = false;
    path = file;
    shown = true;
    reset();
    const saved = WallpaperCrops.cropOf(file);
    if (saved && measured) {
      const largest = WallpaperCrops.largestFrame(image, ratio);
      place(saved.x + saved.w / 2, saved.y + saved.h / 2, Math.sqrt(saved.w * saved.h / (largest.w * largest.h)));
    }
    content.forceActiveFocus();
  }

  function close() {
    WallpaperCrops.editing = "";
  }

  function reset() {
    centerX = 0.5;
    centerY = 0.5;
    zoom = 1;
  }

  function place(x, y, s) {
    zoom = Math.min(1, Math.max(minZoom, s));
    if (!measured) {
      centerX = x;
      centerY = y;
      return;
    }
    const frame = WallpaperCrops.placeFrame(image, ratio, x, y, zoom);
    centerX = frame.x + frame.w / 2;
    centerY = frame.y + frame.h / 2;
  }

  function move(dx, dy) {
    if (crop)
      place(centerX + dx * crop.w, centerY + dy * crop.h, zoom);
  }

  function save() {
    if (!crop)
      return;
    WallpaperCrops.set(path, WallpaperCrops.isDefault(crop, image, ratio) ? null : crop);
    close();
  }

  function handleKey(event) {
    const step = event.modifiers & Qt.ShiftModifier ? 0.005 : 0.05;
    smoothCrop = true;
    switch (event.key) {
    case Qt.Key_Escape:
      close();
      break;
    case Qt.Key_Return:
    case Qt.Key_Enter:
      save();
      break;
    case Qt.Key_R:
      reset();
      break;
    case Qt.Key_Left:
    case Qt.Key_H:
      move(-step, 0);
      break;
    case Qt.Key_Right:
    case Qt.Key_L:
      move(step, 0);
      break;
    case Qt.Key_Up:
    case Qt.Key_K:
      move(0, -step);
      break;
    case Qt.Key_Down:
    case Qt.Key_J:
      move(0, step);
      break;
    case Qt.Key_Plus:
    case Qt.Key_Equal:
      place(centerX, centerY, zoom / 1.1);
      break;
    case Qt.Key_Minus:
      place(centerX, centerY, zoom * 1.1);
      break;
    default:
      return;
    }
    event.accepted = true;
  }

  Item {
    id: content

    anchors.fill: parent
    opacity: root.shown ? 1 : 0
    focus: true
    Keys.onPressed: event => root.handleKey(event)

    Behavior on opacity {
      NumberAnimation {
        duration: Theme.animMove
        easing.type: Theme.easeOut
        easing.overshoot: Theme.easeOvershoot
      }
    }

    Rectangle {
      anchors.fill: parent
      color: Qt.alpha(Theme.scrim, Theme.cropDim)
    }

    Spinner {
      anchors.centerIn: viewport
      visible: root.shown && !root.ready
    }

    Item {
      id: viewport

      anchors.fill: parent
      anchors.margins: Theme.cropEditorMargin
      anchors.bottomMargin: Theme.cropEditorMargin + controls.height + Theme.panelPadding * 2
      opacity: root.shown && root.ready ? 1 : 0
      scale: root.shown && root.ready ? 1 : Theme.enterScale

      Behavior on opacity {
        NumberAnimation {
          duration: Theme.animMove
          easing.type: Theme.easeOut
          easing.overshoot: Theme.easeOvershoot
        }
      }
      Behavior on scale {
        NumberAnimation {
          duration: Theme.animMove
          easing.type: Theme.easeOut
          easing.overshoot: Theme.easeOvershoot
        }
      }

      Image {
        id: picture
        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        source: root.path !== "" ? Paths.fileUrl(root.path) : ""
        sourceSize: Qt.size(width * root.dpr, height * root.dpr)
        asynchronous: true
        smooth: true
        mipmap: true
      }

      Item {
        id: area

        x: (viewport.width - picture.paintedWidth) / 2
        y: (viewport.height - picture.paintedHeight) / 2
        width: picture.paintedWidth
        height: picture.paintedHeight
        visible: picture.status === Image.Ready && root.crop !== null
        clip: true

        Rectangle {
          readonly property real thickness: Math.max(area.width, area.height)

          x: (root.shownCrop?.x ?? 0) * area.width - thickness
          y: (root.shownCrop?.y ?? 0) * area.height - thickness
          width: (root.shownCrop?.w ?? 0) * area.width + thickness * 2
          height: (root.shownCrop?.h ?? 0) * area.height + thickness * 2
          color: "transparent"
          border.width: thickness
          border.color: Qt.alpha(Theme.scrim, Theme.cropDim)
        }

        Repeater {
          model: root.ratios

          delegate: Item {
            id: frameItem

            required property var modelData
            required property int index
            readonly property var frame: WallpaperCrops.fitFrame(root.shownCrop, root.image, Qt.size(modelData.ratio * 1000, 1000))

            visible: frame !== null
            x: (frame?.x ?? 0) * area.width
            y: (frame?.y ?? 0) * area.height
            width: (frame?.w ?? 0) * area.width
            height: (frame?.h ?? 0) * area.height

            Rectangle {
              anchors.fill: parent
              color: "transparent"
              border.width: frameItem.index === 0 ? 2 : 1
              border.color: frameItem.index === 0 ? Theme.primary : Theme.text
            }

            Rectangle {
              x: 6
              y: 6 + frameItem.index * (height + 4)
              width: label.implicitWidth + 12
              height: label.implicitHeight + 6
              radius: Theme.corner(height / 2)
              color: Theme.surfaceContainerHigh

              Text {
                id: label
                anchors.centerIn: parent
                text: `${frameItem.modelData.label} · ${frameItem.modelData.names.join(", ")}`
                color: frameItem.index === 0 ? Theme.primary : Theme.text
                font.family: Theme.labelFont
                font.pixelSize: Theme.menuSubtitleSize - 1
              }
            }
          }
        }

        MouseArea {
          property real grabX: 0
          property real grabY: 0

          anchors.fill: parent
          cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
          onPressed: mouse => {
            root.smoothCrop = false;
            const x = mouse.x / area.width;
            const y = mouse.y / area.height;
            const c = root.crop;
            if (x >= c.x && x <= c.x + c.w && y >= c.y && y <= c.y + c.h) {
              grabX = x - root.centerX;
              grabY = y - root.centerY;
            } else {
              grabX = 0;
              grabY = 0;
              root.place(x, y, root.zoom);
            }
          }
          onPositionChanged: mouse => {
            if (pressed)
              root.place(mouse.x / area.width - grabX, mouse.y / area.height - grabY, root.zoom);
          }
          onWheel: wheel => {
            root.smoothCrop = false;
            root.place(root.centerX, root.centerY, root.zoom * Math.pow(1.1, -wheel.angleDelta.y / 120));
          }
        }
      }
    }

    Column {
      id: controls

      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      anchors.bottomMargin: Theme.cropEditorMargin
      spacing: Theme.panelPadding

      Row {
        anchors.horizontalCenter: parent.horizontalCenter

        Text {
          id: cropSize
          text: root.crop ? `${root.cropWidth}×${root.cropHeight}` : ""
          color: root.soft ? Theme.warn : Theme.text
          font.family: Theme.labelFont
          font.pixelSize: Theme.menuSubtitleSize

          Behavior on color {
            ColorAnimation {
              duration: Theme.animColor
            }
          }
        }

        Reveal {
          shown: root.soft
          leading: 0
          implicitHeight: cropSize.implicitHeight

          Text {
            text: " · smaller than your screen, it will look blurry"
            color: Theme.warn
            font.family: Theme.labelFont
            font.pixelSize: Theme.menuSubtitleSize
          }
        }
      }

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: "Drag or arrows to move, Shift for small steps · scroll or +/- to zoom · R to reset"
        color: Theme.textVariant
        font.family: Theme.labelFont
        font.pixelSize: Theme.menuSubtitleSize - 1
      }

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8

        Chip {
          icon: "restart_alt"
          text: "Reset"
          onClicked: root.reset()
        }

        Chip {
          icon: "close"
          text: "Cancel"
          onClicked: root.close()
        }

        Chip {
          icon: "check"
          text: "Save"
          selected: true
          available: root.crop !== null
          onClicked: root.save()
        }
      }
    }
  }
}
