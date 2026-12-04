pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import QtQuick

Singleton {
  id: root

  property int lastCapsState: -1

  function watch() {
    CapsLock.watch();
  }

  Connections {
    target: Niri
    function onLayoutSwitched(index) {
      const name = Niri.layoutNames[index] ?? "";
      Notifications.notifyLocal("layout", "keyboard", name, "Layout " + Niri.shortLayoutName(name));
    }
  }

  Connections {
    target: CapsLock
    function onStateChanged() {
      if (root.lastCapsState !== -1)
        Notifications.notifyLocal("caps", "keyboard_capslock", CapsLock.active ? "Caps Lock on" : "Caps Lock off");
      root.lastCapsState = CapsLock.state;
    }
  }
}
