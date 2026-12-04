pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Bluetooth
import qs.theme
import qs.components
import qs.services

Island {
  id: root

  panels: ({
      wifi: wifiPanel,
      bluetooth: bluetoothPanel
    })
  spacing: 0

  readonly property var networkSegments: {
    const result = [];
    const problem = Network.portal ? "Sign in" : Network.limited ? "No internet" : "";
    const ethernetProblem = problem !== "" && !Network.wifi;
    if (Network.ethernet)
      result.push(ethernetProblem ? Utility.seg(Network.portal ? "captive_portal" : "settings_ethernet", `Wired · ${problem}`, Theme.warn) : Utility.seg("settings_ethernet", "Wired", Theme.ethernet));
    if (Network.wifi)
      result.push(problem !== "" ? Utility.seg(Network.portal ? "captive_portal" : "signal_wifi_bad", `${Network.wifiSsid} · ${problem}`, Theme.warn) : Utility.seg(Network.signalIcon(Network.wifiSignal), Network.wifiSsid, Theme.wifi));
    if (result.length === 0)
      result.push(Utility.seg("wifi_off", "Offline", Theme.off));
    return result;
  }

  readonly property var bluetoothSegment: {
    const adapter = Bluetooth.defaultAdapter;
    if (adapter?.state === BluetoothAdapterState.Blocked)
      return Utility.seg("bluetooth_disabled", "Blocked", Theme.off);
    if (!adapter || !adapter.enabled)
      return Utility.seg("bluetooth_disabled", "Off", Theme.off);
    const connected = Bluetooth.devices.values.filter(d => d.connected);
    if (connected.length === 0)
      return Utility.seg("bluetooth", "Not connected", Theme.bluetooth);
    const name = connected[0].name || connected[0].deviceName;
    const extra = connected.length > 1 ? ` +${connected.length - 1}` : "";
    return Utility.seg("bluetooth_connected", name + extra, Theme.bluetooth);
  }

  Repeater {
    model: root.networkSegments

    Row {
      id: network

      required property var modelData
      required property int index

      Item {
        width: network.index > 0 ? Theme.pillSegmentGap : 0
        height: 1
      }

      Segment {
        icon: network.modelData.icon
        label: network.modelData.label
        color: network.modelData.color
        showLabel: root.expanded
        clickable: true
        onClicked: root.request("wifi")
        onPressedChanged: root.held = pressed
      }
    }
  }

  Component {
    id: wifiPanel

    WifiPanel {}
  }

  Component {
    id: bluetoothPanel

    BluetoothPanel {}
  }

  Divider {
    shown: root.expanded
  }

  Segment {
    icon: root.bluetoothSegment.icon
    label: root.bluetoothSegment.label
    color: root.bluetoothSegment.color
    showLabel: root.expanded
    clickable: true
    onClicked: root.request("bluetooth")
    onPressedChanged: root.held = pressed
  }
}
