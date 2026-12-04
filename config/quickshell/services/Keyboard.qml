pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import QtQuick

Singleton {
  id: root

  property int lastCapsState: -1
  readonly property string layoutName: Niri.layoutNames.length > 1 ? shortName(Niri.layoutNames[Niri.layoutIndex] ?? "") : ""

  function watch() {
    CapsLock.watch();
  }

  function shortName(name) {
    return name.slice(0, 2).toUpperCase();
  }

  Connections {
    target: Niri
    function onLayoutSwitched(index) {
      const name = Niri.layoutNames[index] ?? "";
      Notifications.notifyLocal("layout", "keyboard", name, "Layout " + root.shortName(name));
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
