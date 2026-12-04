pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  property string kind: "psk"
  readonly property bool needsPassword: kind === "psk" || kind === "sae" || kind === "wep"
  property string problem: ""
  property string error: ""
  readonly property bool busy: Network.joiningSsid !== "" && Network.joiningSsid === ssid.text.trim()

  signal canceled

  function focusInput() {
    ssid.focusInput();
  }

  function reset() {
    ssid.text = "";
    password.text = "";
    problem = "";
    error = "";
    enterprise.reset();
  }

  function join(extra) {
    const name = ssid.text.trim();
    if (name === "") {
      problem = "Enter the network name";
      ssid.focusInput();
      return;
    }
    const options = Object.assign({
      ssid: name,
      kind: kind,
      hidden: true
    }, extra ?? {});
    if (kind !== "enterprise") {
      const invalid = kind === "open" ? "" : Network.validateSecret(kind, password.text);
      if (invalid !== "") {
        problem = invalid;
        password.focusInput();
        return;
      }
      options.secret = password.text;
    }
    problem = "";
    error = "";
    Network.joinNetwork(options);
  }

  width: parent ? parent.width : implicitWidth
  spacing: Theme.menuGap

  Connections {
    target: Network
    function onJoinFinished(name, message) {
      if (name !== ssid.text.trim())
        return;
      root.error = message;
      if (message === "")
        root.canceled();
    }
  }

  TextField {
    id: ssid
    width: parent.width
    leadingIcon: "wifi"
    placeholder: "Network name"
    onAccepted: {
      if (root.needsPassword)
        password.focusInput();
      else if (root.kind === "enterprise")
        enterprise.focusInput();
      else
        root.join();
    }
    onCanceled: root.canceled()
  }

  ChipChoice {
    options: [
      {
        value: "psk",
        label: "WPA/WPA2"
      },
      {
        value: "sae",
        label: "WPA3"
      },
      {
        value: "enterprise",
        label: "Enterprise"
      },
      {
        value: "wep",
        label: "WEP"
      },
      {
        value: "open",
        label: "None"
      }
    ]
    current: root.kind
    onSelected: value => {
      root.kind = value;
      root.problem = "";
    }
  }

  Collapse {
    width: parent.width
    shown: root.needsPassword

    PasswordField {
      id: password
      width: parent.width
      placeholder: root.kind === "wep" ? "WEP key" : "Password"
      navigable: true
      onAccepted: root.join()
      onCanceled: root.canceled()
    }
  }

  Collapse {
    width: parent.width
    shown: root.kind === "enterprise"
    smoothResize: true

    WifiEnterpriseForm {
      id: enterprise
      busy: root.busy
      error: root.error
      onSubmitted: options => root.join(options)
      onCanceled: root.canceled()
    }
  }

  FormMessage {
    text: root.problem || (root.kind !== "enterprise" ? root.error : "")
  }

  Collapse {
    width: parent.width
    shown: root.kind !== "enterprise"

    Row {
      anchors.right: parent.right
      spacing: 8

      Chip {
        text: "Cancel"
        onClicked: root.canceled()
      }

      Chip {
        icon: "login"
        text: root.busy ? "Joining…" : "Join"
        selected: true
        available: !root.busy
        onClicked: root.join()
      }
    }
  }
}
