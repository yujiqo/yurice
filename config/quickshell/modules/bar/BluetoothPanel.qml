pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool powered: adapter?.enabled ?? false
  readonly property var allDevices: adapter?.devices.values ?? []
  property var known: []
  property var available: []

  function refreshDevices() {
    const devices = allDevices.filter(d => !d.blocked);
    const nextKnown = devices.filter(d => d.paired || d.bonded).sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name));
    const nextAvailable = devices.filter(d => !d.paired && !d.bonded && d.deviceName !== "").sort((a, b) => a.name.localeCompare(b.name));
    if (!Utility.sameItems(known, nextKnown))
      known = nextKnown;
    if (!Utility.sameItems(available, nextAvailable))
      available = nextAvailable;
  }

  onAllDevicesChanged: refreshSoon.start()
  Component.onCompleted: {
    refreshDevices();
    Rfkill.refresh();
  }

  Timer {
    id: refreshSoon
    interval: 250
    onTriggered: root.refreshDevices()
  }

  Timer {
    interval: 1000
    running: true
    repeat: true
    onTriggered: root.refreshDevices()
  }

  function iconFor(device) {
    const icon = device.icon;
    if (icon.includes("headset") || icon.includes("headphone"))
      return "headphones";
    if (icon.includes("audio") || icon.includes("speaker"))
      return "speaker";
    if (icon.includes("mouse"))
      return "mouse";
    if (icon.includes("keyboard"))
      return "keyboard";
    if (icon.includes("gaming"))
      return "sports_esports";
    if (icon.includes("phone"))
      return "smartphone";
    if (icon.includes("computer"))
      return "computer";
    if (icon.includes("display") || icon.includes("video"))
      return "tv";
    return "bluetooth";
  }

  property string pendingAddress: ""

  onKnownChanged: {
    const device = known.find(d => d.address === pendingAddress);
    if (device && device.paired) {
      pendingAddress = "";
      device.trusted = true;
      device.connect();
    }
  }

  property bool discoveryRequested: false

  function setDiscovering(on) {
    const want = on && powered;
    if (want === discoveryRequested)
      return;
    discoveryRequested = want;
    if (adapter && adapter.enabled)
      adapter.discovering = want;
  }

  spacing: Theme.menuGap

  property bool started: false

  Timer {
    interval: Theme.panelSettle
    running: true
    onTriggered: {
      BluetoothAgent.acquire();
      root.started = true;
      root.setDiscovering(true);
    }
  }

  Component.onDestruction: {
    if (!started)
      return;
    setDiscovering(false);
    if (adapter?.discoverable)
      adapter.discoverable = false;
    BluetoothAgent.release();
  }

  onPoweredChanged: {
    if (started)
      setDiscovering(powered);
  }

  readonly property bool blocked: adapter?.state === BluetoothAdapterState.Blocked || Rfkill.bluetoothSoftBlocked || Rfkill.bluetoothHardBlocked
  readonly property var pairingDevice: allDevices.find(d => d.pairing) ?? allDevices.find(d => d.address === pendingAddress) ?? null
  readonly property bool keepOpen: BluetoothAgent.request !== null

  onAdapterChanged: Rfkill.refresh()

  Connections {
    target: root.adapter
    function onStateChanged() {
      Rfkill.refresh();
    }
  }

  Connections {
    target: BluetoothAgent
    function onRequestChanged() {
      const request = BluetoothAgent.request;
      if (request?.kind === "service" && root.pendingAddress !== "")
        BluetoothAgent.accept();
    }
  }

  function setVisible(on) {
    if (!adapter)
      return;
    if (on)
      adapter.pairable = true;
    adapter.discoverable = on;
  }

  component DeviceItem: MenuItem {
    id: item

    required property var modelData
    readonly property var device: modelData ?? null
    readonly property int deviceState: device?.state ?? BluetoothDeviceState.Disconnected
    readonly property bool connected: device?.connected ?? false
    readonly property bool pairing: device?.pairing ?? false
    readonly property bool known: (device?.paired ?? false) || (device?.bonded ?? false)
    readonly property bool busy: pairing || deviceState === BluetoothDeviceState.Connecting || deviceState === BluetoothDeviceState.Disconnecting
    property bool failed: false
    property bool connectFailed: false
    property bool wasConnecting: false

    width: ListView.view ? ListView.view.width : 0
    icon: device ? root.iconFor(device) : "bluetooth"
    title: device ? (device.name || device.deviceName || device.address) : ""
    active: connected
    subtitle: {
      if (!device)
        return "";
      if (pairing)
        return "Pairing…";
      if (deviceState === BluetoothDeviceState.Connecting)
        return "Connecting…";
      if (deviceState === BluetoothDeviceState.Disconnecting)
        return "Disconnecting…";
      if (failed)
        return "Pairing failed, try again";
      if (connectFailed)
        return "Couldn't connect, is it on and nearby?";
      if (connected)
        return device.batteryAvailable ? `Connected · ${Math.round(device.battery * 100)}%` : "Connected";
      if (known)
        return "Paired";
      return "Tap to pair";
    }

    onClicked: {
      if (!device)
        return;
      failed = false;
      connectFailed = false;
      if (pairing) {
        root.pendingAddress = "";
        device.cancelPair();
      } else if (connected) {
        device.disconnect();
      } else if (known) {
        device.connect();
      } else {
        root.pendingAddress = device.address;
        device.pair();
      }
    }

    Connections {
      target: item.device
      function onPairingChanged() {
        if (!item.pairing && !item.device.paired && root.pendingAddress === item.device.address)
          item.failed = true;
      }
      function onStateChanged() {
        const state = item.deviceState;
        if (state === BluetoothDeviceState.Connecting) {
          item.wasConnecting = true;
          item.connectFailed = false;
        } else {
          if (item.wasConnecting && state === BluetoothDeviceState.Disconnected && !item.pairing)
            item.connectFailed = true;
          item.wasConnecting = false;
        }
      }
    }

    Reveal {
      anchors.verticalCenter: parent.verticalCenter
      leading: 0
      implicitHeight: 32
      shown: item.busy

      Spinner {
        tint: item.connected ? Theme.textOnPrimary : Theme.primary
      }
    }

    Reveal {
      anchors.verticalCenter: parent.verticalCenter
      leading: 0
      implicitHeight: 32
      shown: item.known && !item.busy

      IconButton {
        icon: "delete"
        iconColor: item.connected ? Theme.textOnPrimary : Theme.textVariant
        onAccent: item.connected
        onClicked: item.device?.forget()
      }
    }
  }

  Item {
    width: parent.width
    height: 44

    Text {
      anchors.left: parent.left
      anchors.leftMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      text: "Bluetooth"
      color: Theme.text
      font.family: Theme.labelFont
      font.pixelSize: Theme.menuHeaderSize
    }

    Spinner {
      anchors.right: btSwitch.left
      anchors.rightMargin: 10
      anchors.verticalCenter: parent.verticalCenter
      visible: root.adapter?.discovering ?? false
    }

    Switch {
      id: btSwitch
      anchors.right: parent.right
      anchors.rightMargin: 8
      anchors.verticalCenter: parent.verticalCenter
      visible: root.adapter !== null && !root.blocked
      checked: root.powered
      onToggled: root.adapter.enabled = !root.adapter.enabled
    }
  }

  Collapse {
    width: parent.width
    shown: BluetoothAgent.request !== null
    smoothResize: true

    BluetoothPairingCard {
      deviceName: root.pairingDevice ? (root.pairingDevice.name || root.pairingDevice.deviceName || root.pairingDevice.address) : ""
      onCancelPairing: {
        root.pairingDevice?.cancelPair();
        root.pendingAddress = "";
      }
    }
  }

  Collapse {
    width: parent.width
    shown: !root.powered

    EmptyState {
      text: {
        if (Rfkill.bluetoothHardBlocked)
          return "Bluetooth is off with the hardware switch";
        if (root.blocked)
          return "Bluetooth is blocked, airplane mode may be on";
        return root.adapter ? "Bluetooth is off" : "No Bluetooth adapter";
      }
    }
  }

  Collapse {
    width: parent.width
    shown: Rfkill.bluetoothSoftBlocked && !Rfkill.bluetoothHardBlocked

    MenuItem {
      width: parent.width
      icon: "airplanemode_inactive"
      title: "Unblock Bluetooth"
      subtitle: "Turns off the radio block for Bluetooth"
      onClicked: Rfkill.unblock("bluetooth")
    }
  }

  Collapse {
    width: parent.width
    shown: root.powered

    Item {
      width: parent.width
      height: scroller.height

      Flickable {
        id: scroller
        width: parent.width
        height: Math.min(contentHeight, Theme.menuListMaxHeight)
        clip: true
        contentHeight: sections.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        Column {
          id: sections
          width: parent.width
          spacing: Theme.menuGap

          Collapse {
            width: parent.width
            shown: root.known.length > 0

            SectionTitle {
              title: "My devices"
            }
          }

          LiveList {
            height: contentHeight
            visible: contentHeight > 0
            interactive: false
            model: ScriptModel {
              values: root.known
            }
            delegate: DeviceItem {}
          }

          SectionTitle {
            title: "Available devices"
          }

          LiveList {
            height: contentHeight
            visible: contentHeight > 0
            interactive: false
            model: ScriptModel {
              values: root.available
            }
            delegate: DeviceItem {}
          }

          Collapse {
            width: parent.width
            shown: root.available.length === 0

            EmptyState {
              text: "Searching…"
              font.pixelSize: Theme.menuSubtitleSize
            }
          }

          SwitchRow {
            icon: "visibility"
            label: `Visible as ${root.adapter?.name ?? "this computer"}`
            checked: root.adapter?.discoverable ?? false
            onToggled: root.setVisible(!root.adapter.discoverable)
          }
        }
      }

      Scrollbar {
        flickable: scroller
      }
    }
  }
}
