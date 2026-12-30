pragma ComponentBehavior: Bound
import Quickshell
import QtQuick
import qs.theme

Region {
  id: root

  required property Item target
  property real offsetY: 0
  property int inset: Theme.blurInset
  readonly property rect area: Theme.blurred && Utility.shownOpacity(target) >= 0.5 ? insetArea(Utility.areaIn(target, null)) : Qt.rect(0, 0, 0, 0)

  function insetArea(rect) {
    const x = Math.round(rect.x) + inset;
    const y = Math.round(rect.y + offsetY) + inset;
    const width = Math.round(rect.x + rect.width) - inset - x;
    const height = Math.round(rect.y + rect.height + offsetY) - inset - y;
    return Qt.rect(x, y, Math.max(0, width), Math.max(0, height));
  }

  x: area.x
  y: area.y
  width: area.width
  height: area.height
}
