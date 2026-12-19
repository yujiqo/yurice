pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Item {
  id: root

  property string current: ""
  property var order: []
  property var rank: key => root.order.indexOf(key)
  property bool animate: true
  property bool ready: true
  property bool vertical: false
  property string shown: ""
  property real fade: 1
  property real slide: 0
  property int direction: 1
  property bool waiting: false
  readonly property bool running: leave.running || enter.running || waiting
  readonly property real slideX: vertical ? 0 : slide
  readonly property real slideY: vertical ? slide : 0

  visible: false

  Component.onCompleted: shown = current

  function snap() {
    leave.stop();
    enter.stop();
    readyLimit.stop();
    waiting = false;
    shown = current;
    fade = 1;
    slide = 0;
  }

  function swap() {
    shown = current;
    slide = direction * Theme.slideDistance;
    Qt.callLater(enterWhenReady);
  }

  function enterWhenReady() {
    if (leave.running)
      return;
    if (ready) {
      startEnter();
    } else {
      waiting = true;
      readyLimit.restart();
    }
  }

  function startEnter() {
    waiting = false;
    readyLimit.stop();
    enter.restart();
  }

  onReadyChanged: {
    if (ready && waiting)
      startEnter();
  }

  onCurrentChanged: {
    if (shown === "" || !animate) {
      snap();
      return;
    }
    if (current === shown && !running)
      return;
    direction = rank(current) >= rank(shown) ? 1 : -1;
    enter.stop();
    readyLimit.stop();
    waiting = false;
    leave.restart();
  }

  Timer {
    id: readyLimit
    interval: Theme.transitionReadyLimit
    onTriggered: root.startEnter()
  }

  ParallelAnimation {
    id: leave

    onFinished: root.swap()

    NumberAnimation {
      target: root
      property: "fade"
      to: 0
      duration: Theme.animPress
      easing.type: Theme.easeIn
    }
    NumberAnimation {
      target: root
      property: "slide"
      to: -root.direction * Theme.slideDistance / 2
      duration: Theme.animPress
      easing.type: Theme.easeIn
    }
  }

  ParallelAnimation {
    id: enter

    NumberAnimation {
      target: root
      property: "fade"
      to: 1
      duration: Theme.animMove
      easing.type: Theme.easeOut
      easing.overshoot: Theme.easeOvershoot
    }
    NumberAnimation {
      target: root
      property: "slide"
      to: 0
      duration: Theme.animSlide
      easing.type: Theme.easeOut
      easing.overshoot: Theme.easeOvershoot
    }
  }
}
