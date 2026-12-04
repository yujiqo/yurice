pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  property int users: 0
  readonly property var request: state.request
  readonly property bool answerable: request !== null && ["confirm", "authorize", "service", "pin", "passkey"].includes(request.kind)

  readonly property var serviceNames: ({
      "0000110a": "audio",
      "0000110b": "audio",
      "0000110d": "audio",
      "0000110e": "media controls",
      "0000110c": "media controls",
      "0000111e": "phone calls",
      "00001108": "phone calls",
      "00001112": "phone calls",
      "0000111f": "phone calls",
      "00001105": "file transfer",
      "00001106": "file transfer",
      "00001115": "network",
      "00001116": "network",
      "00001117": "network",
      "00001124": "input",
      "00001812": "input",
      "0000112f": "contacts",
      "00001132": "messages"
    })

  function acquire() {
    users++;
    if (!proc.running)
      proc.running = true;
  }

  function release() {
    users = Math.max(0, users - 1);
    if (users > 0 || !proc.running)
      return;
    if (answerable)
      reject();
    state.request = null;
    proc.write("quit\n");
  }

  function serviceName(uuid) {
    return serviceNames[(uuid ?? "").toLowerCase().slice(0, 8)] ?? "a service";
  }

  function answer(text) {
    if (proc.running)
      proc.write(text + "\n");
    state.request = null;
  }

  function accept() {
    if (answerable)
      answer("yes");
  }

  function reject() {
    if (!answerable)
      return;
    answer(["pin", "passkey"].includes(request.kind) ? "" : "no");
  }

  function submit(text) {
    if (request && ["pin", "passkey"].includes(request.kind))
      answer(text);
  }

  function dismiss() {
    if (request && !answerable)
      state.request = null;
  }

  function parseAgent(buffer) {
    const clean = buffer.replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "\x1f").replace(/[\x01\x02\r]/g, "");
    const patterns = [[/Confirm passkey (\d+) \(yes\/no\):/, m => ({
              kind: "confirm",
              code: m[1].padStart(6, "0")
            })], [/Accept pairing \(yes\/no\):/, m => ({
              kind: "authorize"
            })], [/Authorize service (\S+) \(yes\/no\):/, m => ({
              kind: "service",
              service: m[1]
            })], [/Enter PIN code:/, m => ({
              kind: "pin"
            })], [/Enter passkey \(number in 0-999999\):/, m => ({
              kind: "passkey"
            })], [/\[agent\]\x1f* Passkey: \x1f(\d*)\x1f(\d*)\n/, m => ({
              kind: "showPasskey",
              code: m[1] + m[2],
              entered: m[1].length
            })], [/\[agent\]\x1f* Passkey: (\d+)\n/, m => ({
              kind: "showPasskey",
              code: m[1],
              entered: 0
            })], [/\[agent\]\x1f* PIN code: (\S+)\n/, m => ({
              kind: "showPin",
              code: m[1]
            })], [/Request canceled/, m => ({
              kind: "cancel"
            })]];
    const events = [];
    let rest = clean;
    while (true) {
      let best = null;
      for (const [pattern, make] of patterns) {
        const match = pattern.exec(rest);
        if (match && (!best || match.index < best.match.index))
          best = {
            match: match,
            make: make
          };
      }
      if (!best)
        break;
      events.push(best.make(best.match));
      rest = rest.slice(best.match.index + best.match[0].length);
    }
    return {
      events: events,
      rest: rest.slice(-256)
    };
  }

  function sameRequest(a, b) {
    return a !== null && b !== null && a.kind === b.kind && a.code === b.code && a.service === b.service && a.entered === b.entered;
  }

  function handle(event) {
    if (event.kind === "cancel") {
      state.request = null;
      return;
    }
    if (sameRequest(state.request, event))
      return;
    state.request = event;
  }

  QtObject {
    id: state
    property var request: null
    property string buffer: ""
  }

  Process {
    id: proc
    command: ["bluetoothctl", "--agent", "KeyboardDisplay"]
    stdinEnabled: true
    onRunningChanged: {
      state.buffer = "";
      if (running)
        write("default-agent\n");
      else {
        state.request = null;
        if (root.users > 0)
          running = true;
      }
    }
    stdout: SplitParser {
      splitMarker: ""
      onRead: data => {
        const parsed = root.parseAgent(state.buffer + data);
        state.buffer = parsed.rest;
        for (const event of parsed.events)
          root.handle(event);
      }
    }
  }
}
