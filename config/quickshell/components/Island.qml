pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.services

Rectangle {
  id: root

  default property alias content: row.data
  readonly property bool hovered: hover.hovered
  readonly property bool expanded: hovered || open
  property real padding: Theme.pillPadding
  property real spacing: Theme.pillSegmentGap
  property bool clickable: false
  property bool held: false

  property var host: null
  property var panels: ({})
  readonly property var panelNames: Object.keys(panels)
  property string current: host?.dropdown ?? ""
  property bool open: panelNames.includes(current)
  property bool hold: false
  property real panelWidth: Theme.panelWidth
  property string panelKey: current
  property Component panel: panels[panelKey] ?? null
  property string lastPanelKey: ""
  property bool reopening: false
  property int pendingStep: 0
  readonly property Component shownPanel: panels[switcher.shown] ?? null
  readonly property real progress: openSpring.progress
  readonly property bool holding: hold || (panelLoader.item?.keepOpen ?? false) || (open && Panels.isOpen)
  readonly property real compactWidth: row.implicitWidth + padding * 2
  readonly property real openWidth: Math.max(compactWidth, panelWidth)
  property Item backdrop: null
  readonly property BlurRegion blur: BlurRegion {
    target: root
    radius: root.radius
    offsetY: root.host?.hideOffset ?? 0
  }

  signal clicked(var mouse)
  signal request(string name)
  signal dismissed

  onRequest: name => root.host?.request(name)
  onDismissed: {
    if (root.host)
      root.host.dropdown = "";
  }

  function navTargets(node, found) {
    for (const child of node.children) {
      if (!child.visible || !child.enabled || child.opacity <= 0)
        continue;
      if (child.activeFocusOnTab)
        found.push(child);
      navTargets(child, found);
    }
    return found;
  }

  function focusedItem() {
    const item = panelArea.Window.activeFocusItem;
    for (let p = item; p; p = p.parent) {
      if (p === panelLoader)
        return item;
    }
    return null;
  }

  function centerOf(item) {
    return item.mapToItem(panelArea, item.width / 2, item.height / 2);
  }

  function scrollerOf(item) {
    for (let p = item.parent; p && p !== panelArea; p = p.parent) {
      if (p.contentItem !== undefined && p.contentY !== undefined && p.interactive)
        return p;
    }
    return null;
  }

  function reveal(item) {
    const scroller = scrollerOf(item);
    if (!scroller)
      return;
    scroll.reveal(scroller, item.mapToItem(scroller.contentItem, 0, 0).y, item.height);
  }

  function focusOn(item) {
    pendingStep = 0;
    item.forceActiveFocus();
    reveal(item);
  }

  function moveFocus(dx, dy, canScroll) {
    const targets = navTargets(panelLoader, []);
    const from = focusedItem();
    if (!from || !from.activeFocusOnTab && !(from instanceof TextInput)) {
      if (targets.length > 0)
        focusOn(targets[0]);
      return targets.length > 0;
    }
    const origin = centerOf(from);
    let best = null;
    let bestScore = Infinity;
    for (const target of targets) {
      if (target === from)
        continue;
      const center = centerOf(target);
      if ((center.x - origin.x) * dx + (center.y - origin.y) * dy < 2)
        continue;
      const box = target.mapToItem(panelArea, 0, 0);
      const gapX = Math.max(0, box.x - origin.x, origin.x - box.x - target.width);
      const gapY = Math.max(0, box.y - origin.y, origin.y - box.y - target.height);
      const score = gapX * Math.abs(dx) + gapY * Math.abs(dy) + (gapX * Math.abs(dy) + gapY * Math.abs(dx)) * 3;
      if (score < bestScore) {
        best = target;
        bestScore = score;
      }
    }
    if (best) {
      focusOn(best);
      return true;
    }
    const scroller = scrollerOf(from);
    if (scroller && dy !== 0 && canScroll) {
      scroll.scrollBy(scroller, dy * from.height);
      pendingStep = scroll.running ? dy : 0;
    }
    return false;
  }

  function cycleFocus(delta) {
    const targets = navTargets(panelLoader, []);
    if (targets.length === 0)
      return false;
    const index = targets.indexOf(focusedItem());
    focusOn(targets[index < 0 ? 0 : (index + delta + targets.length) % targets.length]);
    return true;
  }

  function activateFocused() {
    const item = focusedItem();
    if (!item || !item.activeFocusOnTab)
      return false;
    if (item.keyActivate)
      item.keyActivate();
    else if (item.clicked)
      item.clicked();
    else
      return false;
    return true;
  }

  function handleNavKey(event) {
    if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
      return false;
    let dx = 0;
    let dy = 0;
    switch (event.key) {
    case Qt.Key_H:
    case Qt.Key_Left:
      dx = -1;
      break;
    case Qt.Key_L:
    case Qt.Key_Right:
      dx = 1;
      break;
    case Qt.Key_K:
    case Qt.Key_Up:
      dy = -1;
      break;
    case Qt.Key_J:
    case Qt.Key_Down:
      dy = 1;
      break;
    case Qt.Key_Tab:
      return cycleFocus(1);
    case Qt.Key_Backtab:
      return cycleFocus(-1);
    case Qt.Key_Return:
    case Qt.Key_Enter:
    case Qt.Key_Space:
      return activateFocused();
    default:
      return false;
    }
    const item = focusedItem();
    if (dx !== 0 && item?.keyAdjust) {
      item.keyAdjust(dx);
      return true;
    }
    moveFocus(dx, dy, true);
    return true;
  }

  implicitWidth: compactWidth + (openWidth - compactWidth) * openSpring.value
  implicitHeight: Theme.pillHeight + panelHeight.value * openSpring.value
  radius: Theme.corner(Theme.pillHeight / 2 + (Theme.panelRadius - Theme.pillHeight / 2) * progress)
  color: Theme.panelSurface
  clip: true
  transformOrigin: Item.Top
  scale: mouse.pressed || held ? (open ? Theme.pressScaleLarge : Theme.pressScale) : 1

  onPanelChanged: {
    if (panel)
      lastPanelKey = panelKey;
  }

  TabTransition {
    id: switcher
    current: root.lastPanelKey
    order: root.panelNames
    animate: root.open && root.progress > 0.5
  }

  onOpenChanged: {
    if (!open)
      return;
    if (openSpring.value > 0) {
      reopening = true;
      reopening = false;
    }
    panelArea.forceActiveFocus();
  }

  Behavior on scale {
    NumberAnimation {
      duration: Theme.animPress
    }
  }

  Spring {
    id: openSpring
    target: root.open && root.shownPanel ? 1 : 0
  }

  Spring {
    id: panelHeight
    target: panelLoader.item ? panelLoader.item.implicitHeight + Theme.panelPadding : 0
    onTargetChanged: {
      if (openSpring.value < 0.01)
        snap();
    }
  }

  GlassPane {
    backdrop: root.backdrop
    radius: root.radius
  }

  MouseArea {
    id: mouse
    width: parent.width
    height: Theme.pillHeight
    enabled: root.clickable
    hoverEnabled: root.clickable
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    onClicked: event => root.clicked(event)
  }

  HoverHighlight {
    x: row.x - root.padding + 3
    y: 3
    width: root.compactWidth - 6
    active: root.clickable && mouse.containsMouse
  }

  Row {
    id: row
    x: (root.width - row.implicitWidth) / 2
    height: Theme.pillHeight
    spacing: root.spacing
  }

  Item {
    id: panelArea
    objectName: "panelArea"
    x: Theme.panelPadding
    y: Theme.pillHeight
    width: root.openWidth - Theme.panelPadding * 2
    height: panelLoader.height
    opacity: Math.max(0, root.progress * 2 - 1) * switcher.fade
    focus: true
    transform: Translate {
      x: switcher.slide
    }
    Keys.onPressed: event => event.accepted = root.handleNavKey(event)
    Keys.onEscapePressed: root.dismissed()

    Loader {
      id: panelLoader
      width: parent.width
      active: !root.reopening && (root.open || openSpring.value > 0)
      sourceComponent: root.shownPanel
      focus: true
    }
  }

  SmoothScroll {
    id: scroll
    onFinished: {
      const dy = root.pendingStep;
      root.pendingStep = 0;
      if (dy !== 0 && root.focusedItem())
        root.moveFocus(0, dy, false);
    }
  }

  HoverHandler {
    id: hover
  }

  Timer {
    interval: Theme.closeGrace
    running: root.open && !root.hovered && !root.holding
    onTriggered: root.dismissed()
  }
}
