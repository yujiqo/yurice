pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  property string current: ""
  property bool available: false
  readonly property string target: Weather.timeZone
  readonly property bool wanted: Settings.syncTimeZone && available && isValidName(target) && target !== current

  onCurrentChanged: {
    Date.timeZoneUpdated();
    Clock.refresh();
  }
  onWantedChanged: apply()

  function isValidName(zone) {
    return typeof zone === "string" && /^[A-Za-z_]+(\/[A-Za-z0-9_+-]+)*$/.test(zone);
  }

  function apply() {
    if (!wanted || setter.running)
      return;
    setter.command = ["timedatectl", "set-timezone", target];
    setter.running = true;
  }

  function refresh() {
    if (!reader.running)
      reader.running = true;
  }

  Process {
    id: reader
    command: ["timedatectl", "show", "-p", "Timezone", "--value"]
    stdout: StdioCollector {
      onStreamFinished: {
        const zone = text.trim();
        if (root.isValidName(zone)) {
          root.available = true;
          root.current = zone;
        }
      }
    }
  }

  Process {
    id: setter
    onExited: root.refresh()
  }

  Component.onCompleted: refresh()
}
