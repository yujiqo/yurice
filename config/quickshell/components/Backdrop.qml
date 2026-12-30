pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

ShaderEffectSource {
  id: root

  property Item target

  sourceItem: Theme.blurred && target ? blur : null
  visible: false

  ShaderEffectSource {
    id: copy
    anchors.fill: parent
    sourceItem: Theme.blurred ? root.target : null
    visible: false
  }

  Blur {
    id: blur
    anchors.fill: parent
    source: copy
    levels: Theme.glassBlurLevels
    visible: false
  }
}
