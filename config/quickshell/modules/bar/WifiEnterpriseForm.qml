pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components

Column {
  id: root

  property string error: ""
  property bool busy: false
  property string eap: "peap"
  property string phase2: "mschapv2"
  property bool skipValidation: false
  property bool advanced: false
  property string problem: ""

  signal submitted(var options)
  signal canceled

  readonly property var phase2Options: eap === "ttls" ? [
    {
      value: "pap",
      label: "PAP"
    },
    {
      value: "mschapv2",
      label: "MSCHAPv2"
    },
    {
      value: "mschap",
      label: "MSCHAP"
    }
  ] : [
    {
      value: "mschapv2",
      label: "MSCHAPv2"
    },
    {
      value: "gtc",
      label: "GTC"
    }
  ]

  function focusInput() {
    identity.focusInput();
  }

  function reset() {
    password.text = "";
    problem = "";
  }

  function submit() {
    const user = identity.text.trim();
    const ca = caCert.text.trim();
    const suffix = domain.text.trim();
    if (user === "") {
      problem = "Enter your username";
      identity.focusInput();
      return;
    }
    if (password.text === "") {
      problem = "Enter your password";
      password.focusInput();
      return;
    }
    if (ca === "" && suffix === "" && !skipValidation) {
      problem = "Add a certificate or domain under Advanced, or skip the certificate check";
      return;
    }
    problem = "";
    submitted({
      kind: "enterprise",
      eap: eap,
      phase2: phase2,
      identity: user,
      secret: password.text,
      anonymousIdentity: anonymous.text.trim(),
      caCert: ca,
      domain: suffix
    });
  }

  width: parent ? parent.width : implicitWidth
  spacing: Theme.menuGap

  TextField {
    id: identity
    width: parent.width
    leadingIcon: "person"
    placeholder: "Username"
    onAccepted: password.focusInput()
    onCanceled: root.canceled()
    onNavigate: delta => {
      if (delta > 0)
        password.focusInput();
    }
  }

  PasswordField {
    id: password
    width: parent.width
    navigable: true
    onAccepted: root.submit()
    onCanceled: root.canceled()
  }

  ChipChoice {
    options: [
      {
        value: "peap",
        label: "PEAP"
      },
      {
        value: "ttls",
        label: "TTLS"
      }
    ]
    current: root.eap
    onSelected: value => {
      root.eap = value;
      root.phase2 = value === "ttls" ? "pap" : "mschapv2";
    }
  }

  ChipChoice {
    options: root.phase2Options
    current: root.phase2
    onSelected: value => root.phase2 = value
  }

  SwitchRow {
    icon: "gpp_maybe"
    label: "Skip certificate check"
    checked: root.skipValidation
    onToggled: root.skipValidation = !root.skipValidation
  }

  MenuItem {
    width: parent.width
    implicitHeight: 40
    icon: root.advanced ? "expand_less" : "expand_more"
    iconColor: Theme.textVariant
    title: "Advanced"
    onClicked: root.advanced = !root.advanced
  }

  Collapse {
    width: parent.width
    shown: root.advanced

    Column {
      width: parent.width
      spacing: Theme.menuGap

      TextField {
        id: anonymous
        width: parent.width
        leadingIcon: "badge"
        placeholder: "Anonymous identity"
        escapeLeaves: true
      }

      TextField {
        id: caCert
        width: parent.width
        leadingIcon: "verified_user"
        placeholder: "CA certificate file"
        escapeLeaves: true
      }

      TextField {
        id: domain
        width: parent.width
        leadingIcon: "domain"
        placeholder: "Server domain, like example.edu"
        escapeLeaves: true
      }
    }
  }

  FormMessage {
    text: root.problem || root.error
  }

  Row {
    anchors.right: parent.right
    spacing: 8

    Chip {
      text: "Cancel"
      onClicked: root.canceled()
    }

    Chip {
      icon: "login"
      text: root.busy ? "Connecting…" : "Connect"
      selected: true
      available: !root.busy
      onClicked: root.submit()
    }
  }
}
