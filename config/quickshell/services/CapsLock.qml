pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  property string ledPath: ""
  property int state: -1
  readonly property bool available: state !== -1
  readonly property bool active: state === 1

  function watch() {
    if (ledPath === "")
      finder.running = true;
  }

  Process {
    id: finder
    command: ["sh", "-c", "ls -d /sys/class/leds/*::capslock 2>/dev/null | head -n 1"]
    stdout: StdioCollector {
      onStreamFinished: {
        const dir = text.trim();
        if (dir !== "")
          root.ledPath = dir + "/brightness";
      }
    }
  }

  FileView {
    id: ledFile
    path: root.ledPath
    printErrors: false
    onLoaded: root.state = parseInt(text().trim()) > 0 ? 1 : 0
  }

  Timer {
    interval: 150
    repeat: true
    running: root.ledPath !== ""
    onTriggered: ledFile.reload()
  }
}
