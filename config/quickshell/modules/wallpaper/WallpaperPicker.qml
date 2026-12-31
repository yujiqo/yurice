pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.theme
import qs.components
import qs.services

PanelWindow {
  id: root

  property string phase: "closed"
  property ShellScreen targetScreen: Quickshell.screens[0] ?? null
  property list<string> items: []
  property int originIndex: 0
  property int anchorIndex: 0
  property int selected: 0
  property int preloadIndex: -1
  property int randomIndex: -1
  property string backdropPath: ""
  property bool warmed: false
  property bool warming: false
  property int warmAttempts: 0

  readonly property real progress: progressSpring.value
  readonly property real zoom: 1 + (Theme.pickerScale - 1) * progress
  readonly property bool interactive: phase === "opening" || phase === "open"
  readonly property bool shown: phase !== "closed" && phase !== "loading"
  readonly property real tileW: targetScreen?.width ?? 1920
  readonly property real tileH: targetScreen?.height ?? 1080
  readonly property real dpr: targetScreen?.devicePixelRatio ?? 1
  readonly property real gap: Theme.pickerGap / Theme.pickerScale
  readonly property int cols: Math.max(1, Math.ceil(Math.sqrt(items.length)))
  readonly property real cornerRadius: Theme.corner(Theme.pickerRadius * (1 - zoom) / (1 - Theme.pickerScale) / zoom)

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
  WlrLayershell.namespace: "yurice-wallpaper-picker"
  WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  color: "transparent"
  BackgroundEffect.blurRegion: BlurRegion {
    target: content
    inset: 0
  }
  mask: Region {
    item: root.shown ? content : null
  }

  Component.onDestruction: {
    Wallpapers.coveredOutput = "";
    Wallpapers.pickerOpen = false;
  }

  function col(i) {
    return i % cols;
  }

  function row(i) {
    return Math.floor(i / cols);
  }

  function focusOn(i, animate) {
    const x = col(i) * (tileW + gap) + tileW / 2;
    const y = row(i) * (tileH + gap) + tileH / 2;
    if (animate) {
      focusXSpring.target = x;
      focusYSpring.target = y;
    } else {
      focusXSpring.jump(x);
      focusYSpring.jump(y);
    }
  }

  function syncItems() {
    if (items.join("\n") !== Wallpapers.wallpapers.join("\n"))
      items = Wallpapers.wallpapers;
    backdropPath = Wallpapers.current;
  }

  function thumbsReady() {
    if (backdropImage.status === Image.Loading || tiles.count !== items.length)
      return false;
    for (let i = 0; i < tiles.count; i++) {
      if (!tiles.itemAt(i)?.thumbReady)
        return false;
    }
    return true;
  }

  function warmUp() {
    if (warmed || warming || phase !== "closed" || items.length === 0)
      return;
    if (!thumbsReady() && warmAttempts < 20) {
      warmAttempts++;
      warmRetry.restart();
      return;
    }
    startWarming();
  }

  function startWarming() {
    warming = true;
    content.opacity = 1;
    warmFrame.restart();
  }

  function stopWarming() {
    warmRetry.stop();
    warmFrame.stop();
    if (!warming)
      return;
    warming = false;
    content.opacity = 0;
  }

  function open() {
    if (phase !== "closed")
      return;
    stopWarming();
    syncItems();
    if (items.length === 0) {
      Wallpapers.pickerOpen = false;
      return;
    }
    targetScreen = Quickshell.screens.find(s => s.name === Niri.activeOutput) ?? null;
    originIndex = Math.max(0, items.indexOf(Wallpapers.current));
    anchorIndex = originIndex;
    selected = originIndex;
    preloadIndex = -1;
    randomIndex = -1;
    progressSpring.jump(0);
    content.opacity = 0;
    focusOn(originIndex, false);
    phase = "loading";
    loadTimeout.restart();
    tryStart(false);
  }

  function allReady() {
    if (backdropImage.status === Image.Loading)
      return false;
    for (let i = 0; i < tiles.count; i++) {
      const tile = tiles.itemAt(i);
      if (!tile || !tile.ready)
        return false;
    }
    return true;
  }

  function tryStart(force) {
    if (phase !== "loading" || warming || (!force && !allReady()))
      return;
    loadTimeout.stop();
    if (!warmed) {
      startWarming();
      return;
    }
    phase = "opening";
    Wallpapers.coveredOutput = targetScreen?.name ?? "";
    content.forceActiveFocus();
    fadeIn.start();
    progressSpring.target = 1;
  }

  function select(i) {
    if (i < 0 || i >= items.length)
      return;
    randomIndex = -1;
    show(i);
  }

  function show(i) {
    selected = i;
    focusOn(i, true);
    fullPreload.restart();
  }

  function move(dx, dy) {
    const c = col(selected) + dx;
    const r = row(selected) + dy;
    if (c < 0 || c >= cols || r < 0)
      return;
    select(r * cols + c);
  }

  function openRandom(path) {
    if (phase === "closing")
      return;
    Wallpapers.pickerOpen = true;
    if (phase === "closed" || randomIndex >= 0)
      return;
    randomIndex = items.indexOf(path);
    preloadIndex = randomIndex;
  }

  function walkToRandom() {
    if (selected === randomIndex)
      close(selected);
    else
      show(selected + Utility.gridStep(selected, randomIndex, cols));
  }

  function confirm() {
    if (!interactive)
      return;
    if (randomIndex >= 0)
      select(randomIndex);
    close(selected);
  }

  function cancel() {
    if (phase === "loading") {
      loadTimeout.stop();
      stopWarming();
      phase = "closed";
      Wallpapers.pickerOpen = false;
      return;
    }
    if (!interactive)
      return;
    select(originIndex);
    close(originIndex);
  }

  function close(index) {
    phase = "closing";
    Wallpapers.pickerOpen = false;
    anchorIndex = index;
    if (index !== originIndex)
      Wallpapers.set(items[index]);
    progressSpring.target = 0;
  }

  function maybeFadeOut() {
    if (phase !== "closing" || fadeOut.running || progress > Theme.pickerFadeOutAt)
      return;
    fadeIn.stop();
    fadeOut.start();
  }

  function finishClose() {
    phase = "closed";
    fullPreload.stop();
    preloadIndex = -1;
    Wallpapers.coveredOutput = "";
    progressSpring.jump(0);
    syncItems();
    Wallpapers.pickerOpen = false;
  }

  function handleKey(event) {
    if (!interactive)
      return;
    switch (event.key) {
    case Qt.Key_Escape:
      cancel();
      break;
    case Qt.Key_Return:
    case Qt.Key_Enter:
      confirm();
      break;
    case Qt.Key_Left:
    case Qt.Key_H:
      move(-1, 0);
      break;
    case Qt.Key_Right:
    case Qt.Key_L:
      move(1, 0);
      break;
    case Qt.Key_Up:
    case Qt.Key_K:
      move(0, -1);
      break;
    case Qt.Key_Down:
    case Qt.Key_J:
      move(0, 1);
      break;
    default:
      return;
    }
    event.accepted = true;
  }

  Component.onCompleted: syncItems()

  Spring {
    id: progressSpring
    onValueChanged: root.maybeFadeOut()
    onSettled: {
      if (root.phase === "opening" && target === 1)
        root.phase = "open";
      root.maybeFadeOut();
    }
  }

  Spring {
    id: focusXSpring
    epsilon: 0.01
  }

  Spring {
    id: focusYSpring
    epsilon: 0.01
  }

  Timer {
    interval: Theme.animPickerStep
    repeat: true
    triggeredOnStart: true
    running: root.interactive && root.randomIndex >= 0 && root.progress > Theme.pickerWalkAt
    onTriggered: root.walkToRandom()
  }

  Timer {
    id: loadTimeout
    interval: 1000
    onTriggered: root.tryStart(true)
  }

  Timer {
    id: fullPreload
    interval: 200
    onTriggered: root.preloadIndex = root.selected
  }

  NumberAnimation {
    id: fadeIn
    target: content
    property: "opacity"
    to: 1
    duration: Theme.animPickerFade
    easing.type: Theme.easeOut
  }

  NumberAnimation {
    id: fadeOut
    target: content
    property: "opacity"
    to: 0
    duration: Theme.animPickerFade
    easing.type: Theme.easeOut
    onFinished: root.finishClose()
  }

  Timer {
    id: preloadDelay
    interval: 6000
    running: true
    onTriggered: {
      if (root.phase !== "closed")
        return;
      root.syncItems();
      Qt.callLater(root.warmUp);
    }
  }

  Timer {
    id: warmRetry
    interval: 500
    onTriggered: root.warmUp()
  }

  Timer {
    id: warmFrame
    interval: 250
    onTriggered: {
      root.stopWarming();
      root.warmed = true;
      root.tryStart(true);
    }
  }

  Connections {
    target: Wallpapers

    function onWallpapersChanged() {
      if (root.phase === "closed" && !preloadDelay.running)
        root.syncItems();
    }

    function onThumbsChanged() {
      root.warmed = false;
    }

    function onCurrentChanged() {
      if (root.phase === "closed" && !preloadDelay.running)
        root.syncItems();
    }

    function onRandomPicked(path) {
      root.openRandom(path);
    }

    function onPickerOpenChanged() {
      if (Wallpapers.pickerOpen)
        root.open();
      else
        root.cancel();
    }
  }

  Item {
    id: content

    anchors.fill: parent
    anchors.leftMargin: root.warming ? root.width : 0
    anchors.rightMargin: root.warming ? -root.width : 0
    opacity: 0
    focus: true
    Keys.onPressed: event => root.handleKey(event)

    Item {
      anchors.fill: parent
      opacity: 1 - Theme.glass
      visible: opacity > 0

      Item {
        id: backdrop

        property string shownSource: ""

        function showLoaded() {
          if (backdropImage.status !== Image.Ready)
            return;
          shownSource = backdropImage.source.toString();
          if (backdropPrevious.source.toString() !== "")
            backdropFade.restart();
        }

        width: root.tileW
        height: root.tileH

        Image {
          id: backdropImage
          anchors.fill: parent
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          retainWhileLoading: true
          source: Wallpapers.thumbFor(root.backdropPath)
          sourceSize: Qt.size(width * Theme.pickerBlurScale, height * Theme.pickerBlurScale)
          onSourceChanged: {
            if (root.shown && backdrop.shownSource !== "" && backdrop.shownSource !== source.toString()) {
              backdropFade.stop();
              backdropPrevious.source = backdrop.shownSource;
              backdropPrevious.opacity = 1;
            }
            backdrop.showLoaded();
          }
          onStatusChanged: {
            backdrop.showLoaded();
            Qt.callLater(root.tryStart, false);
          }
        }

        Image {
          id: backdropPrevious
          anchors.fill: parent
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          sourceSize: backdropImage.sourceSize
          opacity: 0
        }

        NumberAnimation {
          id: backdropFade
          target: backdropPrevious
          property: "opacity"
          to: 0
          duration: Theme.animWallpaper
          easing.type: Theme.easeOut
          onFinished: backdropPrevious.source = ""
        }
      }

      Blur {
        width: backdrop.width
        height: backdrop.height
        source: backdrop
        levels: Theme.pickerBlurLevels
      }
    }

    Rectangle {
      anchors.fill: parent
      color: Theme.surface
      opacity: Theme.pickerDim
    }

    Item {
      transformOrigin: Item.TopLeft
      scale: root.zoom
      x: content.width / 2 - focusXSpring.value * root.zoom
      y: content.height / 2 - focusYSpring.value * root.zoom

      Repeater {
        id: tiles

        model: ScriptModel {
          values: root.items
        }

        delegate: Item {
          id: tile

          required property string modelData
          required property int index

          readonly property real radius: root.cornerRadius
          readonly property bool isSelected: index === root.selected
          readonly property bool isAnchor: index === root.anchorIndex
          readonly property bool needsFull: root.phase !== "closed" && (isAnchor || index === root.preloadIndex)
          readonly property bool thumbReady: done(thumb)
          readonly property bool ready: thumbReady && (!isAnchor || done(full))
          readonly property int distance: Math.abs(root.col(index) - root.col(root.anchorIndex)) + Math.abs(root.row(index) - root.row(root.anchorIndex))
          readonly property real revealAt: Math.min(distance * Theme.pickerStagger, 1 - Theme.pickerRevealWidth)
          readonly property var frame: WallpaperCrops.frameFor(tile.modelData, Qt.size(root.tileW * root.dpr, root.tileH * root.dpr))

          x: root.col(index) * (root.tileW + root.gap)
          y: root.row(index) * (root.tileH + root.gap)
          width: root.tileW
          height: root.tileH
          opacity: isAnchor || root.warming ? 1 : Math.max(0, Math.min(1, (root.progress - revealAt) / Theme.pickerRevealWidth))

          onReadyChanged: Qt.callLater(root.tryStart, false)

          function done(img) {
            return img.source != "" && (img.status === Image.Ready || img.status === Image.Error);
          }

          Image {
            id: thumb
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            retainWhileLoading: true
            mipmap: true
            source: Wallpapers.thumbFor(tile.modelData)
            sourceSize: Wallpapers.thumbSize
            visible: false
          }

          Image {
            id: full
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            mipmap: true
            source: tile.needsFull ? Paths.fileUrl(WallpaperPublish.fileFor(tile.modelData)) : ""
            sourceSize: tile.frame ? tile.frame.sourceSize : Qt.size(root.tileW * root.dpr, root.tileH * root.dpr)
            visible: false
          }

          ShaderEffect {
            readonly property Image image: full.status === Image.Ready ? full : thumb
            property Image source: image
            property size size: Qt.size(width, height)
            property real radius: tile.radius
            property vector4d uvRect: {
              if (image === full && tile.frame)
                return Qt.vector4d(tile.frame.x, tile.frame.y, tile.frame.w, tile.frame.h);
              const iw = image.implicitWidth;
              const ih = image.implicitHeight;
              if (iw <= 0 || ih <= 0 || width <= 0 || height <= 0)
                return Qt.vector4d(0, 0, 1, 1);
              const tileAspect = width / height;
              const imageAspect = iw / ih;
              if (imageAspect > tileAspect) {
                const sx = tileAspect / imageAspect;
                return Qt.vector4d((1 - sx) / 2, 0, sx, 1);
              }
              const sy = imageAspect / tileAspect;
              return Qt.vector4d(0, (1 - sy) / 2, 1, sy);
            }

            anchors.fill: parent
            visible: image.status === Image.Ready
            fragmentShader: Qt.resolvedUrl("../../shaders/roundedimage.frag.qsb")
          }

          Rectangle {
            anchors.fill: parent
            color: "transparent"
            radius: tile.radius
            border.width: Theme.pickerBorder / root.zoom
            border.color: Theme.text
            opacity: tile.isSelected && root.interactive && root.progress > 0.9 ? 1 : 0

            Behavior on opacity {
              NumberAnimation {
                duration: Theme.animHover
                easing.type: Theme.easeOut
              }
            }
          }

          MouseArea {
            anchors.fill: parent
            enabled: root.interactive
            onClicked: root.select(tile.index)
            onDoubleClicked: {
              root.select(tile.index);
              root.confirm();
            }
          }
        }
      }
    }
  }
}
