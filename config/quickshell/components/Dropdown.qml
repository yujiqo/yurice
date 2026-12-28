pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Column {
  id: root

  property bool expanded: false
  property string emptyText: ""
  property alias icon: head.icon
  property alias leading: head.leading
  property alias title: head.title
  property alias subtitle: head.subtitle
  default property alias options: optionColumn.data

  signal opening

  width: parent.width

  MenuItem {
    id: head

    x: 4
    width: parent.width - 8
    onClicked: {
      if (!root.expanded)
        root.opening();
      root.expanded = !root.expanded;
    }

    Icon {
      anchors.verticalCenter: parent.verticalCenter
      text: "expand_more"
      color: Theme.textVariant
      size: Theme.menuIconSize
      rotation: root.expanded ? 180 : 0

      Behavior on rotation {
        NumberAnimation {
          duration: Theme.animMove
          easing.type: Theme.easeOut
          easing.overshoot: Theme.easeOvershoot
        }
      }
    }
  }

  Collapse {
    width: parent.width
    shown: root.expanded
    leading: 2

    Item {
      width: parent.width
      height: optionColumn.implicitHeight

      Rectangle {
        x: 28
        y: 4
        width: 2
        height: parent.height - 8
        radius: Theme.corner(1)
        color: Theme.divider
      }

      Column {
        id: optionColumn

        x: 36
        width: parent.width - 40
        spacing: 2

        Text {
          visible: root.emptyText !== ""
          leftPadding: 16
          topPadding: 6
          bottomPadding: 6
          text: root.emptyText
          color: Theme.textVariant
          font.family: Theme.labelFont
          font.pixelSize: Theme.menuSubtitleSize
        }
      }
    }
  }
}
