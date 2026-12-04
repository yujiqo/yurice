pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  readonly property var info: Network.details

  width: parent ? parent.width : implicitWidth

  Component.onCompleted: Network.loadDetails()

  Collapse {
    width: parent.width
    shown: root.info === null && Network.detailsChecked && !Network.detailsLoading

    EmptyState {
      height: 38
      text: "No details"
      font.pixelSize: Theme.menuSubtitleSize
    }
  }

  Collapse {
    width: parent.width
    shown: root.info !== null

    Column {
      width: parent.width

      InfoRow {
        width: parent.width
        visible: root.info !== null
        icon: "lan"
        label: "IP address"
        value: root.info?.ip4.join(", ") || "None"
      }

      InfoRow {
        width: parent.width
        visible: (root.info?.ip6.length ?? 0) > 0
        icon: "public"
        label: "IPv6"
        value: root.info?.ip6[0] ?? ""
      }

      InfoRow {
        width: parent.width
        visible: (root.info?.gateway ?? "") !== ""
        icon: "router"
        label: "Gateway"
        value: root.info?.gateway ?? ""
      }

      InfoRow {
        width: parent.width
        visible: (root.info?.dns.length ?? 0) > 0
        icon: "dns"
        label: "DNS"
        value: root.info?.dns.join(", ") ?? ""
      }

      InfoRow {
        width: parent.width
        visible: (root.info?.frequency ?? 0) > 0
        icon: "wifi"
        label: "Band"
        value: root.info ? `${Network.bandOf(root.info.frequency)} · ${root.info.frequency} MHz` : ""
      }

      InfoRow {
        width: parent.width
        visible: (root.info?.rate ?? "") !== ""
        icon: "speed"
        label: "Link speed"
        value: root.info?.rate ?? ""
      }

      InfoRow {
        width: parent.width
        visible: root.info !== null
        icon: "lock"
        label: "Security"
        value: root.info?.security || "Open"
      }

      SwitchRow {
        visible: (root.info?.uuid ?? "") !== ""
        icon: "autorenew"
        label: "Connect automatically"
        checked: root.info?.autoconnect ?? false
        onToggled: Network.setAutoconnect(!root.info.autoconnect)
      }
    }
  }
}
