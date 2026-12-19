pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Island {
  id: root

  readonly property real avatarSize: Theme.pillHeight - 6

  panels: ({
      user: userPanel
    })
  panelWidth: AvatarEditor.active || Displays.editing ? 560 : 380
  Behavior on panelWidth {
    NumberAnimation {
      duration: Theme.animMove
      easing.type: Theme.easeOut
      easing.overshoot: Theme.easeOvershoot
    }
  }
  padding: (Theme.pillHeight - avatarSize) / 2
  spacing: 0
  clickable: true
  onClicked: request("user")

  Component {
    id: userPanel

    UserPanel {}
  }

  Item {
    width: root.avatarSize
    height: Theme.pillHeight

    Avatar {
      anchors.centerIn: parent
      width: root.avatarSize
      height: root.avatarSize
      path: WeebMode.avatar
      iconSize: Theme.iconSize - 2
    }
  }

  Item {
    width: Theme.pillIconGap + 2
    height: 1
  }

  Label {
    anchors.verticalCenter: parent.verticalCenter
    text: Session.userName
  }

  Reveal {
    shown: root.expanded && SystemInfo.loaded
    leading: 0

    Label {
      text: ` · up ${SystemInfo.uptime}`
      color: Theme.textVariant
    }
  }

  Item {
    width: Theme.pillPadding - root.padding
    height: 1
  }

  Component.onCompleted: SystemInfo.refresh()
}
