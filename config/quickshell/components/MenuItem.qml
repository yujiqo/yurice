pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Rectangle {
  id: root

  property string icon: ""
  property color iconColor: Theme.primary
  property color accent: Theme.primary
  readonly property color activeContent: Theme.textOnPrimary
  property string title: ""
  property string subtitle: ""
  property bool smoothSubtitle: false
  property string lastSubtitle: ""
  property bool active: false
  property Component leading: null
  default property alias trailing: trailingRow.data

  signal clicked

  onSubtitleChanged: {
    if (subtitle !== "")
      lastSubtitle = subtitle;
  }

  activeFocusOnTab: true
  implicitHeight: Theme.menuItemHeight
  radius: Theme.corner(Theme.menuItemRadius)
  color: active ? accent : hover.hovered ? Theme.surfaceContainerHigh : Qt.alpha(Theme.surfaceContainerHigh, 0)

  Behavior on color {
    ColorAnimation {
      duration: Theme.animHover
    }
  }

  FocusRing {}

  HoverHandler {
    id: hover
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }

  Item {
    id: lead
    anchors.left: parent.left
    anchors.leftMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    width: root.leading ? leadLoader.width : iconText.implicitWidth
    height: root.leading ? leadLoader.height : iconText.implicitHeight

    Icon {
      id: iconText
      visible: !root.leading
      text: root.icon
      color: root.active ? root.activeContent : root.iconColor
      size: Theme.menuIconSize
    }

    Loader {
      id: leadLoader
      sourceComponent: root.leading
    }
  }

  Column {
    anchors.left: lead.right
    anchors.leftMargin: 12
    anchors.right: trailingRow.left
    anchors.rightMargin: 8
    anchors.verticalCenter: parent.verticalCenter

    Label {
      width: parent.width
      text: root.title
      color: root.active ? root.activeContent : Theme.text
      pixelSize: Theme.menuTitleSize
    }

    Label {
      readonly property bool shown: root.subtitle !== ""

      width: parent.width
      height: shown ? implicitHeight : 0
      visible: height > 0
      clip: root.smoothSubtitle
      smooth: root.smoothSubtitle
      text: shown || !root.smoothSubtitle ? root.subtitle : root.lastSubtitle
      color: root.active ? root.activeContent : Theme.textVariant
      opacity: !shown ? 0 : root.active ? 0.8 : 1
      pixelSize: Theme.menuSubtitleSize

      Behavior on height {
        enabled: root.smoothSubtitle
        NumberAnimation {
          duration: Theme.animMove
          easing.type: Theme.easeOut
        }
      }

      Behavior on opacity {
        enabled: root.smoothSubtitle
        NumberAnimation {
          duration: Theme.animMove
          easing.type: Theme.easeOut
        }
      }
    }
  }

  Row {
    id: trailingRow
    anchors.right: parent.right
    anchors.rightMargin: 8
    anchors.verticalCenter: parent.verticalCenter
    spacing: 4
  }
}
