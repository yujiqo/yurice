pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import qs.theme

Singleton {
  id: root

  property bool isOpen: false
  property string output: ""
  property bool leaving: false
  property var leaveCommand: []
  property real outro: 0
  property bool firmwareAvailable: false
  readonly property string userName: Quickshell.env("USER")

  function open() {
    output = Niri.activeOutput;
    isOpen = true;
  }

  function close() {
    isOpen = false;
  }

  function toggle() {
    if (isOpen)
      close();
    else
      open();
  }

  readonly property var sleepActions: ["suspend", "hibernate", "hybrid-sleep", "suspend-then-hibernate"]

  function run(action, args) {
    close();
    const start = () => {
      runner.command = ["systemctl", action].concat(args ?? []);
      runner.running = true;
    };
    if (sleepActions.includes(action))
      Caffeine.release(start);
    else
      start();
  }

  function power(action) {
    if (action === "firmware")
      run("reboot", ["--firmware-setup"]);
    else
      run(action);
  }

  function leave(action) {
    close();
    if (leaving)
      return;
    leaveCommand = action === "logout" ? ["niri", "msg", "action", "quit", "--skip-confirmation"] : ["systemctl", action];
    leaving = true;
    outroAnim.start();
  }

  NumberAnimation {
    id: outroAnim
    target: root
    property: "outro"
    to: 1
    duration: Theme.animLock
    easing.type: Theme.easeInOut
    onFinished: leaver.running = true
  }

  Process {
    id: leaver
    command: root.leaveCommand
    onExited: code => {
      if (code === 0)
        return;
      root.leaving = false;
      root.outro = 0;
    }
  }

  Process {
    running: true
    command: ["test", "-d", "/sys/firmware/efi"]
    onExited: code => root.firmwareAvailable = code === 0
  }

  Process {
    id: runner
    onExited: code => {
      if (code !== 0)
        Caffeine.resume();
    }
  }

  IpcHandler {
    target: "power"

    function toggle(): void {
      root.toggle();
    }
    function open(): void {
      root.open();
    }
    function close(): void {
      root.close();
    }
  }
}
