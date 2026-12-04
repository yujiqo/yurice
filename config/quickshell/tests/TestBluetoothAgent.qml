pragma ComponentBehavior: Bound
import QtQuick
import qs.services

QtObject {
  readonly property string esc: "\x1b"
  readonly property string agent: `${esc}[0;91m[agent]${esc}[0m `
  readonly property string shell: `${esc}[0;94m[bluetoothctl]> ${esc}[0m\r${esc}[K\r`

  function kinds(parsed) {
    return parsed.events.map(e => e.kind);
  }

  function test_confirm(t) {
    const parsed = BluetoothAgent.parseAgent(`${shell}Request confirmation\n${agent}Confirm passkey 012345 (yes/no): `);
    t.eq(parsed.events, [
      {
        kind: "confirm",
        code: "012345"
      }
    ]);
  }

  function test_prompts(t) {
    t.eq(kinds(BluetoothAgent.parseAgent(`${agent}Accept pairing (yes/no): `)), ["authorize"]);
    t.eq(kinds(BluetoothAgent.parseAgent(`${agent}Enter PIN code: `)), ["pin"]);
    t.eq(kinds(BluetoothAgent.parseAgent(`${agent}Enter passkey (number in 0-999999): `)), ["passkey"]);
    const service = BluetoothAgent.parseAgent(`${agent}Authorize service 0000110a-0000-1000-8000-00805f9b34fb (yes/no): `);
    t.eq(service.events[0].service, "0000110a-0000-1000-8000-00805f9b34fb");
    t.eq(BluetoothAgent.serviceName(service.events[0].service), "audio");
    t.eq(BluetoothAgent.serviceName("deadbeef-0000"), "a service");
  }

  function test_displayPasskey(t) {
    const none = BluetoothAgent.parseAgent(`${agent}Passkey: ${esc}[1;30m${esc}[1;37m123456\n${esc}[0m`);
    t.eq(none.events, [
      {
        kind: "showPasskey",
        code: "123456",
        entered: 0
      }
    ]);
    const some = BluetoothAgent.parseAgent(`${agent}Passkey: ${esc}[1;30m123${esc}[1;37m456\n${esc}[0m`);
    t.eq(some.events[0].entered, 3);
    t.eq(some.events[0].code, "123456");
  }

  function test_displayPin(t) {
    const parsed = BluetoothAgent.parseAgent(`${agent}PIN code: 0000\n`);
    t.eq(parsed.events, [
      {
        kind: "showPin",
        code: "0000"
      }
    ]);
  }

  function test_splitChunks(t) {
    const first = BluetoothAgent.parseAgent(`${agent}Confirm pass`);
    t.eq(first.events, []);
    const second = BluetoothAgent.parseAgent(first.rest + "key 654321 (yes/no): ");
    t.eq(kinds(second), ["confirm"]);
  }

  function test_manyAndCancel(t) {
    const parsed = BluetoothAgent.parseAgent(`${agent}Enter PIN code: Request canceled\n${shell}${agent}Accept pairing (yes/no): `);
    t.eq(kinds(parsed), ["pin", "cancel", "authorize"]);
  }

  function test_ignoresShellNoise(t) {
    const parsed = BluetoothAgent.parseAgent(`${shell}[${esc}[0;92mNEW${esc}[0m] Device AA:BB:CC:DD:EE:FF Phone\n${shell}Agent registered\n`);
    t.eq(parsed.events, []);
  }
}
