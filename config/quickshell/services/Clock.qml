pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import QtQuick
import qs.theme

Singleton {
  id: root

  property date date: new Date()
  property string timeFormat: ""
  property string shortTimeFormat: ""
  property bool clock24h: true
  property real fade: 1

  function applyFormat() {
    timeFormat = Settings.timeFormat;
    shortTimeFormat = Settings.shortTimeFormat;
    clock24h = Settings.clock24h;
  }

  Connections {
    target: Settings
    function onTimeFormatChanged() {
      swap.restart();
    }
  }

  SequentialAnimation {
    id: swap

    NumberAnimation {
      target: root
      property: "fade"
      to: 0
      duration: Theme.animFadeOut
      easing.type: Easing.InQuad
    }
    ScriptAction {
      script: {
        root.applyFormat();
        root.tick();
      }
    }
    NumberAnimation {
      target: root
      property: "fade"
      to: 1
      duration: Theme.animFadeIn
      easing.type: Easing.OutQuad
    }
  }

  function refresh() {
    swap.restart();
  }

  function tick() {
    date = new Date();
  }

  Component.onCompleted: applyFormat()

  SystemClock {
    id: clock
    precision: Settings.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    onDateChanged: root.tick()
  }

  Timer {
    property real lastCheck: Date.now()

    interval: 2000
    running: true
    repeat: true
    onTriggered: {
      const now = Date.now();
      if (Math.abs(now - lastCheck - interval) > interval) {
        clock.enabled = false;
        clock.enabled = true;
        root.tick();
      }
      lastCheck = now;
    }
  }
}
