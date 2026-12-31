pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

NumberAnimation {
  id: root

  function destination(flickable) {
    return running && target === flickable ? to : flickable.contentY;
  }

  function scrollTo(flickable, y) {
    const lowest = flickable.originY + Math.max(0, flickable.contentHeight - flickable.height);
    const next = Math.max(flickable.originY, Math.min(lowest, y));
    if (next === destination(flickable))
      return;
    stop();
    target = flickable;
    to = next;
    start();
  }

  function scrollBy(flickable, dy) {
    scrollTo(flickable, destination(flickable) + dy);
  }

  function reveal(flickable, top, height) {
    const y = destination(flickable);
    if (top < y)
      scrollTo(flickable, top);
    else if (top + height > y + flickable.height)
      scrollTo(flickable, Math.min(top, top + height - flickable.height));
  }

  property: "contentY"
  duration: Theme.animResize
  easing.type: Theme.easeOut
}
