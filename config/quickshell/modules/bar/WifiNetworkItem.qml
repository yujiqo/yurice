pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Networking as NM
import qs.theme
import qs.components
import qs.services

Column {
  id: entry

  property var network: null
  property bool asking: false
  property bool showingDetails: false
  property string error: ""

  readonly property string name: network?.name ?? ""
  readonly property string kind: network ? Network.authKind(network.security) : "open"
  readonly property bool secured: kind !== "open"
  readonly property bool connected: network?.connected ?? false
  readonly property bool known: network?.known ?? false
  readonly property bool joining: Network.joiningSsid !== "" && Network.joiningSsid === name
  readonly property bool busy: (network?.stateChanging ?? false) || joining

  signal askRequested(bool open)
  signal detailsRequested(bool open)

  function failureText(reason) {
    switch (reason) {
    case NM.ConnectionFailReason.NoSecrets:
      return kind === "enterprise" ? "Wrong username or password" : "Wrong password";
    case NM.ConnectionFailReason.WifiAuthTimeout:
      return "Timed out, check the password";
    case NM.ConnectionFailReason.WifiNetworkLost:
      return "Network out of range";
    default:
      return "Couldn't connect";
    }
  }

  function submitSecret(secret) {
    const invalid = Network.validateSecret(kind, secret);
    if (invalid !== "") {
      error = invalid;
      return;
    }
    error = "";
    askRequested(false);
    Network.connectWith(network, secret);
  }

  function activate() {
    if (!network)
      return;
    error = "";
    if (connected)
      network.disconnect();
    else if (kind === "unsupported" && !known)
      error = "Needs certificate sign-in, which isn't supported yet";
    else if (known || !secured)
      network.connect();
    else
      askRequested(!asking);
  }

  width: parent ? parent.width : implicitWidth

  Connections {
    target: entry.network
    function onConnectionFailed(reason) {
      entry.error = entry.failureText(reason);
      const askAgain = reason === NM.ConnectionFailReason.NoSecrets || reason === NM.ConnectionFailReason.WifiAuthTimeout;
      if (entry.secured && entry.kind !== "unsupported" && askAgain)
        entry.askRequested(true);
    }
    function onConnectedChanged() {
      if (entry.connected)
        entry.error = "";
      else
        entry.detailsRequested(false);
    }
  }

  Connections {
    target: Network
    function onJoinFinished(ssid, message) {
      if (ssid !== entry.name)
        return;
      entry.error = message;
      if (message !== "")
        entry.askRequested(true);
    }
  }

  MenuItem {
    width: parent.width
    icon: Network.signalIcon(Network.percentOf(entry.network?.signalStrength ?? 0))
    title: entry.name
    active: entry.connected
    subtitle: {
      const n = entry.network;
      if (!n)
        return "";
      if (n.connected) {
        if (Network.portal)
          return "Sign-in required";
        if (Network.limited)
          return "Connected, no internet";
        return "Connected";
      }
      if (entry.joining || n.state === NM.ConnectionState.Connecting)
        return "Connecting…";
      if (n.state === NM.ConnectionState.Disconnecting)
        return "Disconnecting…";
      if (entry.error !== "")
        return entry.error;
      if (n.known)
        return "Saved";
      switch (entry.kind) {
      case "open":
        return "Open";
      case "enterprise":
        return "Enterprise";
      case "wep":
        return "Secured (WEP, outdated)";
      default:
        return "Secured";
      }
    }
    onClicked: entry.activate()

    Reveal {
      anchors.verticalCenter: parent.verticalCenter
      leading: 0
      implicitHeight: 32
      shown: entry.busy

      Spinner {
        tint: entry.connected ? Theme.textOnPrimary : Theme.primary
      }
    }

    Reveal {
      anchors.verticalCenter: parent.verticalCenter
      leading: 0
      implicitHeight: 32
      shown: entry.secured && !entry.known && !entry.busy

      Icon {
        text: entry.kind === "enterprise" ? "badge" : "lock"
        width: 32
        height: 32
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: Theme.textVariant
      }
    }

    Reveal {
      anchors.verticalCenter: parent.verticalCenter
      leading: 0
      implicitHeight: 32
      shown: entry.connected && !entry.busy

      IconButton {
        icon: entry.showingDetails ? "expand_less" : "info"
        iconColor: Theme.textOnPrimary
        onAccent: true
        onClicked: entry.detailsRequested(!entry.showingDetails)
      }
    }

    Reveal {
      anchors.verticalCenter: parent.verticalCenter
      leading: 0
      implicitHeight: 32
      shown: entry.known && !entry.busy

      IconButton {
        icon: "delete"
        iconColor: entry.connected ? Theme.textOnPrimary : Theme.textVariant
        onAccent: entry.connected
        onClicked: entry.network?.forget()
      }
    }
  }

  Collapse {
    id: detailsCollapse
    width: parent.width
    leading: Theme.menuGap
    smoothResize: true
    shown: entry.showingDetails && entry.connected

    Loader {
      width: parent.width
      active: detailsCollapse.visible
      sourceComponent: WifiDetails {}
    }
  }

  Collapse {
    id: collapse
    width: parent.width
    leading: Theme.menuGap
    smoothResize: true
    shown: entry.asking
    onShownChanged: {
      if (shown && form.item) {
        form.item.reset();
        form.item.focusInput();
      }
    }

    Loader {
      id: form
      width: parent.width
      active: collapse.visible
      sourceComponent: entry.kind === "enterprise" ? enterpriseForm : secretForm
      onLoaded: item.focusInput()
    }
  }

  Component {
    id: secretForm

    Column {
      spacing: Theme.menuGap

      function focusInput() {
        field.focusInput();
      }

      function reset() {
        field.text = "";
      }

      PasswordField {
        id: field
        width: parent.width
        placeholder: entry.kind === "wep" ? "WEP key" : "Password"
        navigable: true
        onAccepted: secret => entry.submitSecret(secret)
        onCanceled: entry.askRequested(false)
      }

      FormMessage {
        text: entry.asking ? entry.error : ""
      }
    }
  }

  Component {
    id: enterpriseForm

    WifiEnterpriseForm {
      busy: entry.joining
      error: entry.asking ? entry.error : ""
      onCanceled: entry.askRequested(false)
      onSubmitted: options => {
        entry.error = "";
        entry.askRequested(false);
        Network.joinNetwork(Object.assign({
          ssid: entry.name
        }, options));
      }
    }
  }
}
