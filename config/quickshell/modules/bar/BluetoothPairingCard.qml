pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Rectangle {
  id: root

  property string deviceName: ""
  readonly property var live: BluetoothAgent.request
  property var request: null
  property string shownName: ""
  readonly property string kind: request?.kind ?? ""
  readonly property string who: shownName || "A device"

  property bool fresh: true

  onLiveChanged: {
    if (!live) {
      fresh = true;
      return;
    }
    if (fresh) {
      fresh = false;
      shownName = deviceName;
      input.text = "";
      problem = "";
      Qt.callLater(focusFirst);
    }
    request = live;
  }
  onDeviceNameChanged: {
    if (live && deviceName !== "")
      shownName = deviceName;
  }
  readonly property bool asksYesNo: kind === "confirm" || kind === "authorize" || kind === "service"
  readonly property bool asksInput: kind === "pin" || kind === "passkey"
  readonly property bool shows: kind === "showPasskey" || kind === "showPin"
  property string problem: ""

  signal cancelPairing

  function spaced(code) {
    return code.length === 6 ? `${code.slice(0, 3)} ${code.slice(3)}` : code;
  }

  function focusFirst() {
    if (asksInput)
      input.focusInput();
    else if (asksYesNo)
      acceptChip.forceActiveFocus();
    else if (shows)
      cancelChip.forceActiveFocus();
  }

  function submitInput() {
    const value = input.text.trim();
    if (kind === "passkey" && !/^\d{1,6}$/.test(value)) {
      problem = "Enter up to 6 digits";
      return;
    }
    if (kind === "pin" && !/^[\x20-\x7e]{1,16}$/.test(value)) {
      problem = "Enter 1 to 16 characters";
      return;
    }
    problem = "";
    BluetoothAgent.submit(value);
  }

  function cancel() {
    if (BluetoothAgent.answerable)
      BluetoothAgent.reject();
    else
      BluetoothAgent.dismiss();
    cancelPairing();
  }

  onKindChanged: {
    input.text = "";
    problem = "";
    Qt.callLater(focusFirst);
  }

  width: parent ? parent.width : implicitWidth
  implicitHeight: content.implicitHeight + 28
  radius: Theme.corner(Theme.menuItemRadius)
  color: Theme.surfaceContainerHigh

  Keys.onEscapePressed: cancel()

  Column {
    id: content
    anchors.centerIn: parent
    width: parent.width - 28
    spacing: 10

    Row {
      spacing: 10

      Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: root.kind === "service" ? "shield_lock" : "bluetooth_searching"
        color: Theme.primary
        size: Theme.menuIconSize
      }

      Label {
        anchors.verticalCenter: parent.verticalCenter
        maxWidth: content.width - 40
        text: root.kind === "service" || root.kind === "authorize" ? `${root.who} wants to connect` : `Pair with ${root.who}`
        pixelSize: Theme.menuTitleSize
      }
    }

    Text {
      width: parent.width
      wrapMode: Text.WordWrap
      color: Theme.textVariant
      font.family: Theme.labelFont
      font.pixelSize: Theme.menuSubtitleSize
      text: {
        switch (root.kind) {
        case "confirm":
          return "Check that this code matches the one on the device.";
        case "authorize":
          return "Allow this device to pair?";
        case "service":
          return `Allow it to use ${BluetoothAgent.serviceName(root.request?.service)}?`;
        case "pin":
          return "Enter the PIN for the device. Older devices often use 0000 or 1234.";
        case "passkey":
          return "Enter the 6-digit code shown on the device.";
        case "showPasskey":
          return "Type this code on the device, then press Enter.";
        case "showPin":
          return "Enter this PIN on the device.";
        default:
          return "";
        }
      }
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      visible: root.kind === "confirm" || root.shows
      textFormat: Text.StyledText
      color: Theme.text
      font.family: Theme.labelFont
      font.pixelSize: Theme.menuHeaderSize + 8
      font.letterSpacing: 3
      text: {
        const code = root.request?.code ?? "";
        const entered = root.request?.entered ?? 0;
        if (root.kind !== "showPasskey" || entered === 0)
          return root.spaced(code);
        return `<font color="${Theme.primary}">${code.slice(0, entered)}</font>${code.slice(entered)}`;
      }
    }

    TextField {
      id: input
      width: parent.width
      visible: root.asksInput
      leadingIcon: root.kind === "pin" ? "pin" : "dialpad"
      placeholder: root.kind === "pin" ? "PIN" : "Code"
      onAccepted: root.submitInput()
      onCanceled: root.cancel()
    }

    FormMessage {
      text: root.problem
    }

    Row {
      anchors.right: parent.right
      spacing: 8

      Chip {
        id: cancelChip
        text: root.asksYesNo ? "Deny" : "Cancel"
        onClicked: root.cancel()
      }

      Chip {
        id: acceptChip
        visible: root.asksYesNo || root.asksInput
        icon: "check"
        text: root.kind === "confirm" || root.asksInput ? "Pair" : "Allow"
        selected: true
        onClicked: root.asksInput ? root.submitInput() : BluetoothAgent.accept()
      }
    }
  }
}
