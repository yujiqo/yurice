pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

ListView {
  id: root

  property bool followCurrent: false

  function step(delta) {
    currentIndex = Math.max(0, Math.min(count - 1, currentIndex + delta));
  }

  width: parent.width
  height: Math.min(contentHeight, Theme.menuListMaxHeight)
  clip: true
  spacing: Theme.menuGap
  boundsBehavior: Flickable.StopAtBounds
  interactive: contentHeight > height
  highlightFollowsCurrentItem: followCurrent
  highlightMoveDuration: Theme.animResize
  highlightMoveVelocity: -1
  function keepInBounds() {
    const lowest = originY + Math.max(0, contentHeight - height);
    if (contentY > lowest && !moving)
      contentY = lowest;
  }

  onContentHeightChanged: keepInBounds()
  onHeightChanged: keepInBounds()

  Scrollbar {
    flickable: root
  }
}
