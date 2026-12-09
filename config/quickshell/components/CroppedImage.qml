pragma ComponentBehavior: Bound
import QtQuick

Item {
  id: root

  property var frame: null
  property size pixelSize: Qt.size(0, 0)
  property alias source: image.source
  readonly property alias status: image.status

  clip: true

  Image {
    id: image
    x: root.frame ? -root.frame.x * width : 0
    y: root.frame ? -root.frame.y * height : 0
    width: root.frame ? root.width / root.frame.w : root.width
    height: root.frame ? root.height / root.frame.h : root.height
    fillMode: root.frame ? Image.Stretch : Image.PreserveAspectCrop
    sourceSize: root.frame ? root.frame.sourceSize : root.pixelSize
    asynchronous: true
    cache: true
    retainWhileLoading: true
    smooth: true
  }
}
