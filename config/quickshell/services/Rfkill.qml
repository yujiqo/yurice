pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  readonly property bool ready: state.ready
  readonly property bool bluetoothSoftBlocked: state.blocks.bluetooth?.soft ?? false
  readonly property bool bluetoothHardBlocked: state.blocks.bluetooth?.hard ?? false
  readonly property bool wifiSoftBlocked: state.blocks.wlan?.soft ?? false
  readonly property bool wifiHardBlocked: state.blocks.wlan?.hard ?? false

  function parseRfkill(text) {
    let devices = [];
    try {
      devices = JSON.parse(text)?.rfkilldevices ?? [];
    } catch (e) {
      return {};
    }
    const blocks = {};
    for (const device of devices) {
      const entry = blocks[device.type] ?? {
        soft: false,
        hard: false
      };
      blocks[device.type] = {
        soft: entry.soft || device.soft === "blocked",
        hard: entry.hard || device.hard === "blocked"
      };
    }
    return blocks;
  }

  function refresh() {
    if (!listProc.running)
      listProc.running = true;
  }

  function unblock(type) {
    unblockProc.command = ["rfkill", "unblock", type];
    unblockProc.running = true;
  }

  QtObject {
    id: state
    property var blocks: ({})
    property bool ready: false
  }

  Process {
    id: listProc
    command: ["rfkill", "-J"]
    stdout: StdioCollector {
      onStreamFinished: {
        state.blocks = root.parseRfkill(this.text);
        state.ready = this.text.trim() !== "";
      }
    }
  }

  Process {
    id: unblockProc
    onExited: root.refresh()
  }
}
