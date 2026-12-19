pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

MenuList {
  add: Transition {
    NumberAnimation {
      property: "opacity"
      from: 0
      to: 1
      duration: Theme.animFadeIn
      easing.type: Theme.easeOut
      easing.overshoot: Theme.easeOvershoot
    }
    NumberAnimation {
      property: "scale"
      from: Theme.enterScale
      to: 1
      duration: Theme.animFadeIn
      easing.type: Theme.easeOut
      easing.overshoot: Theme.easeOvershoot
    }
  }
  remove: Transition {
    NumberAnimation {
      property: "opacity"
      to: 0
      duration: Theme.animRemove
      easing.type: Theme.easeIn
    }
    NumberAnimation {
      property: "scale"
      to: Theme.enterScale
      duration: Theme.animRemove
      easing.type: Theme.easeIn
    }
  }
  displaced: Transition {
    NumberAnimation {
      properties: "y"
      duration: Theme.animMove
      easing.type: Theme.easeOut
      easing.overshoot: Theme.easeOvershoot
    }
    NumberAnimation {
      properties: "opacity,scale"
      to: 1
      duration: Theme.animMove
    }
  }
  move: Transition {
    NumberAnimation {
      properties: "y"
      duration: Theme.animMove
      easing.type: Theme.easeOut
      easing.overshoot: Theme.easeOvershoot
    }
  }
}
