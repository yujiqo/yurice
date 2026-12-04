pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Networking as NM
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  property string askingFor: ""
  property string detailsFor: ""
  property bool joiningOther: false
  readonly property bool keepOpen: askingFor !== "" || joiningOther || Network.joiningSsid !== ""

  spacing: Theme.menuGap

  property bool scanning: true
  property int scanBaseline: 0
  property var networks: []

  function startScan() {
    scanBaseline = networks.length;
    scanning = true;
    scanTimeout.restart();
  }

  readonly property bool holdOrder: askingFor !== "" || joiningOther || Network.joiningSsid !== "" || networks.some(n => n?.stateChanging ?? false)

  onHoldOrderChanged: {
    if (!holdOrder)
      refreshSoon.start();
  }

  function refreshNetworks() {
    const fresh = Network.listNetworks();
    const next = holdOrder && networks.length > 0 ? networks.filter(n => fresh.includes(n)) : fresh;
    if (!Utility.sameItems(networks, next))
      networks = next;
  }

  function reveal(item) {
    if (!item)
      return;
    const top = item.y;
    const bottom = item.y + item.height;
    let target = list.contentY;
    if (bottom > target + list.height)
      target = bottom - list.height;
    if (top < target)
      target = top;
    const lowest = list.originY + Math.max(0, list.contentHeight - list.height);
    list.contentY = Math.max(list.originY, Math.min(lowest, target));
  }

  onNetworksChanged: {
    if (scanning && networks.length > scanBaseline)
      scanning = false;
  }

  Component.onCompleted: {
    Network.setScanning(true);
    Network.recheck();
    refreshNetworks();
    startScan();
  }
  Component.onDestruction: Network.setScanning(false)

  Timer {
    id: refreshSoon
    interval: 250
    onTriggered: root.refreshNetworks()
  }

  Timer {
    interval: 1000
    running: true
    repeat: true
    onTriggered: root.refreshNetworks()
  }

  Connections {
    target: Network
    function onWifiNetworksChanged() {
      refreshSoon.start();
    }
    function onWifiEnabledChanged() {
      if (Network.wifiEnabled)
        root.startScan();
    }
  }

  Timer {
    id: scanTimeout
    interval: 6000
    onTriggered: root.scanning = false
  }

  Item {
    width: parent.width
    height: 44

    Text {
      anchors.left: parent.left
      anchors.leftMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      text: "Wi-Fi"
      color: Theme.text
      font.family: Theme.labelFont
      font.pixelSize: Theme.menuHeaderSize
    }

    Spinner {
      anchors.right: wifiSwitch.left
      anchors.rightMargin: 10
      anchors.verticalCenter: parent.verticalCenter
      visible: Network.wifiEnabled && (root.scanning || root.networks.length === 0)
    }

    Switch {
      id: wifiSwitch
      anchors.right: parent.right
      anchors.rightMargin: 8
      anchors.verticalCenter: parent.verticalCenter
      visible: !Network.hardwareBlocked
      checked: Network.wifiEnabled
      onToggled: Network.setWifiEnabled(!Network.wifiEnabled)
    }
  }

  Collapse {
    width: parent.width
    shown: Network.portal

    MenuItem {
      width: parent.width
      icon: "captive_portal"
      title: Network.wifi ? `Sign in to ${Network.wifiSsid}` : "Sign in to the network"
      subtitle: "Opens the login page in your browser"
      active: true
      onClicked: Network.openPortal()
    }
  }

  MenuItem {
    width: parent.width
    visible: Network.wiredDevice !== null
    icon: "settings_ethernet"
    title: "Ethernet"
    subtitle: {
      const device = Network.wiredDevice;
      if (!device)
        return "";
      if (device.connected)
        return Network.portal ? "Sign-in required" : Network.limited ? "Connected, no internet" : "Connected";
      if (device.state === NM.ConnectionState.Connecting)
        return "Connecting…";
      return device.hasLink ? "Cable plugged in" : "Cable unplugged";
    }
    active: Network.ethernet
    onClicked: Network.toggleWired()
  }

  Rectangle {
    width: parent.width - 24
    x: 12
    height: 1
    visible: Network.wiredDevice !== null && Network.wifiEnabled
    color: Theme.divider
  }

  Collapse {
    width: parent.width
    shown: !Network.wifiEnabled

    EmptyState {
      text: Network.hardwareBlocked ? "Wi-Fi is off with the hardware switch" : Network.wifiDevice ? "Wi-Fi is off" : "No Wi-Fi adapter"
    }
  }

  Collapse {
    width: parent.width
    shown: Network.wifiEnabled

    LiveList {
      id: list

      model: ScriptModel {
        values: root.networks
      }

      delegate: WifiNetworkItem {
        id: row

        required property var modelData

        width: list.width
        network: modelData
        asking: root.askingFor !== "" && root.askingFor === (modelData?.name ?? "")
        showingDetails: root.detailsFor !== "" && root.detailsFor === (modelData?.name ?? "")
        onHeightChanged: {
          if (row.asking || row.showingDetails)
            Qt.callLater(root.reveal, row);
        }
        onAskRequested: open => {
          if (open) {
            root.joiningOther = false;
            root.askingFor = row.name;
          } else if (root.askingFor === row.name) {
            root.askingFor = "";
          }
        }
        onDetailsRequested: open => root.detailsFor = open ? row.name : ""
      }

      footer: Column {
        id: footer

        width: list.width
        topPadding: Theme.menuGap
        onHeightChanged: {
          if (root.joiningOther)
            Qt.callLater(root.reveal, footer);
        }

        MenuItem {
          width: parent.width
          icon: root.joiningOther ? "close" : "add"
          iconColor: Theme.textVariant
          title: "Join other network…"
          subtitle: "Hidden networks"
          onClicked: {
            root.askingFor = "";
            root.joiningOther = !root.joiningOther;
          }
        }

        Collapse {
          id: otherCollapse
          width: parent.width
          leading: Theme.menuGap
          smoothResize: true
          shown: root.joiningOther
          onShownChanged: {
            if (shown && otherForm.item) {
              otherForm.item.reset();
              otherForm.item.focusInput();
            }
          }

          Loader {
            id: otherForm
            width: parent.width
            active: otherCollapse.visible
            onLoaded: item.focusInput()

            sourceComponent: WifiHiddenForm {
              onCanceled: root.joiningOther = false
            }
          }
        }
      }
    }
  }
}
