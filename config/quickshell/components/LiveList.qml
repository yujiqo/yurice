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
    }
    NumberAnimation {
      property: "scale"
      from: 0.95
      to: 1
      duration: Theme.animFadeIn
      easing.type: Theme.easeOut
    }
  }
  remove: Transition {
    NumberAnimation {
      property: "opacity"
      to: 0
      duration: Theme.animRemove
      easing.type: Easing.InCubic
    }
    NumberAnimation {
      property: "scale"
      to: 0.95
      duration: Theme.animRemove
      easing.type: Easing.InCubic
    }
  }
  displaced: Transition {
    NumberAnimation {
      properties: "y"
      duration: Theme.animMove
      easing.type: Theme.easeOut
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
    }
  }
}
