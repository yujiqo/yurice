pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import QtQuick
import qs.theme

Singleton {
  id: root

  readonly property bool active: Settings.transparentMode

  function set(value) {
    Settings.set("transparentMode", value === "transparent" ? true : undefined);
  }

  function apply() {
    Theme.transparent = active;
    Theme.glassAnimated = true;
  }

  onActiveChanged: apply()
}
