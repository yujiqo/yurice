pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Rectangle {
  id: root

  property alias text: input.text
  property string placeholder: "Password"
  property bool reveal: false
  property bool navigable: false
  property alias trailing: trailingRow.data

  signal accepted(string text)
  signal canceled

  function focusInput() {
    input.forceActiveFocus();
  }

  function keyActivate() {
    focusInput();
  }

  activeFocusOnTab: navigable
  implicitHeight: 46
  radius: Theme.corner(Theme.menuItemRadius)
  color: Theme.surfaceContainerHigh
  border.width: 2
  border.color: input.activeFocus ? Theme.primary : root.activeFocus ? Theme.focusRing : "transparent"

  Behavior on border.color {
    ColorAnimation {
      duration: Theme.animHover
    }
  }

  Text {
    anchors.fill: input
    verticalAlignment: Text.AlignVCenter
    text: root.placeholder
    visible: input.text === ""
    color: Theme.textVariant
    font.family: Theme.labelFont
    font.pixelSize: Theme.menuTitleSize
  }

  TextInput {
    id: input
    anchors.fill: parent
    anchors.leftMargin: 14
    anchors.rightMargin: 44 + trailingRow.width
    verticalAlignment: TextInput.AlignVCenter
    echoMode: root.reveal ? TextInput.Normal : TextInput.Password
    color: Theme.text
    selectionColor: Theme.primary
    selectedTextColor: Theme.textOnPrimary
    font.family: Theme.labelFont
    font.pixelSize: Theme.menuTitleSize
    clip: true
    activeFocusOnTab: false
    onAccepted: root.accepted(text)
    Keys.onEscapePressed: root.canceled()
    Keys.onPressed: event => {
      if (!root.navigable && (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab))
        event.accepted = true;
    }
  }

  Row {
    id: trailingRow
    anchors.right: revealButton.left
    anchors.verticalCenter: parent.verticalCenter
  }

  IconButton {
    id: revealButton
    anchors.right: parent.right
    anchors.rightMargin: 8
    anchors.verticalCenter: parent.verticalCenter
    activeFocusOnTab: root.navigable
    icon: root.reveal ? "visibility_off" : "visibility"
    onClicked: root.reveal = !root.reveal
  }
}
