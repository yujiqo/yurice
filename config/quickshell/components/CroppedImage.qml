pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Item {
  id: root

  property var frame: null
  property size pixelSize: Qt.size(0, 0)
  property alias source: image.source
  readonly property alias status: image.status

  property bool settled: false
  property var placedFrame: null
  property size placedSize: Qt.size(0, 0)
  property size placedPixelSize: Qt.size(0, 0)
  property rect shown: Qt.rect(0, 0, 0, 0)
  property rect target: Qt.rect(0, 0, 0, 0)
  property size decodeSize: frame ? frame.sourceSize : pixelSize

  function targetRect() {
    if (frame) {
      const w = width / frame.w;
      const h = height / frame.h;
      return Qt.rect(-frame.x * w, -frame.y * h, w, h);
    }
    const iw = image.implicitWidth;
    const ih = image.implicitHeight;
    const scale = iw > 0 && ih > 0 ? Math.max(width / iw, height / ih) : 0;
    const w = scale > 0 ? iw * scale : width;
    const h = scale > 0 ? ih * scale : height;
    return Qt.rect((width - w) / 2, (height - h) / 2, w, h);
  }

  function sameRect(a, b) {
    return Math.abs(a.x - b.x) < 0.5 && Math.abs(a.y - b.y) < 0.5 && Math.abs(a.width - b.width) < 0.5 && Math.abs(a.height - b.height) < 0.5;
  }

  function place() {
    const sizeForgotten = placedFrame !== null && frame === null;
    const sameSize = placedSize.width === width && placedSize.height === height && placedPixelSize.width === pixelSize.width && placedPixelSize.height === pixelSize.height;
    const animate = settled && placedFrame !== null && frame !== null && sameSize;
    placedFrame = frame;
    placedSize = Qt.size(width, height);
    placedPixelSize = pixelSize;
    if (sizeForgotten)
      return;
    const next = targetRect();
    if (!animate) {
      move.stop();
      target = next;
      shown = next;
      decodeSize = frame ? frame.sourceSize : pixelSize;
      return;
    }
    if (sameRect(next, target))
      return;
    target = next;
    move.from = shown;
    move.to = next;
    move.restart();
  }

  clip: true
  onSourceChanged: {
    settled = false;
    placedFrame = null;
    place();
  }
  onFrameChanged: place()
  onWidthChanged: place()
  onHeightChanged: place()
  onPixelSizeChanged: place()
  Component.onCompleted: place()

  PropertyAnimation {
    id: move
    target: root
    property: "shown"
    duration: Theme.animWallpaper
    easing.type: Theme.easeInOut
    onFinished: root.decodeSize = root.frame ? root.frame.sourceSize : root.pixelSize
  }

  Image {
    id: image
    x: root.shown.x
    y: root.shown.y
    width: root.shown.width
    height: root.shown.height
    fillMode: Image.PreserveAspectCrop
    sourceSize: root.decodeSize
    asynchronous: true
    cache: true
    retainWhileLoading: true
    smooth: true
    onImplicitWidthChanged: root.place()
    onImplicitHeightChanged: root.place()
    onStatusChanged: {
      if (status === Image.Ready)
        Qt.callLater(() => root.settled = image.status === Image.Ready);
    }
  }
}
