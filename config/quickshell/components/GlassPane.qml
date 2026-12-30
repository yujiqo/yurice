pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

ShaderEffect {
  id: root

  property Item backdrop: null
  property real radius: 0
  readonly property bool shown: Theme.blurred && backdrop !== null
  readonly property rect area: shown ? Utility.areaIn(root, backdrop.parent) : Qt.rect(0, 0, 0, 0)
  property Item source: backdrop
  property size size: Qt.size(width, height)
  property vector4d uvRect: shown && backdrop.width > 0 && backdrop.height > 0 ? Qt.vector4d(area.x / backdrop.width, area.y / backdrop.height, area.width / backdrop.width, area.height / backdrop.height) : Qt.vector4d(0, 0, 1, 1)

  anchors.fill: parent
  z: -1
  visible: shown
  opacity: Theme.glass
  fragmentShader: Qt.resolvedUrl("../shaders/roundedimage.frag.qsb")
}
