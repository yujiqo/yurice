pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Item {
  id: root

  property var sources: []
  property string fallbackText: ""
  property string fallbackIcon: ""
  property color fallbackColor: Theme.primary
  property real size: Theme.trayIconSize
  property int attempt: 0
  readonly property bool failed: attempt >= sources.length

  implicitWidth: size
  implicitHeight: size

  readonly property string sourceKey: sources.join("\n")

  onSourceKeyChanged: attempt = 0

  Image {
    anchors.fill: parent
    source: root.failed ? "" : root.sources[root.attempt]
    sourceSize.width: root.size * 2
    sourceSize.height: root.size * 2
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    smooth: true
    mipmap: true
    visible: !root.failed
    onStatusChanged: {
      if (status === Image.Error)
        root.attempt++;
    }
  }

  Icon {
    anchors.centerIn: parent
    visible: root.failed && root.fallbackIcon !== ""
    text: root.fallbackIcon
    color: root.fallbackColor
    size: root.size
  }

  Text {
    anchors.centerIn: parent
    visible: root.failed && root.fallbackIcon === ""
    text: root.fallbackText.charAt(0).toUpperCase()
    color: root.fallbackColor
    font.family: Theme.labelFont
    font.pixelSize: root.size * 0.75
    font.bold: true
  }
}
