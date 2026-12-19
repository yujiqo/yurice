pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  property real maxHeight: Theme.dropdownMaxHeight - Theme.panelPadding * 2
  readonly property bool keepOpen: false

  Component.onCompleted: forceActiveFocus()

  EmptyState {
    height: 56
    visible: Wallpapers.wallpapers.length === 0
    text: Wallpapers.hideUnsafe ? `No safe wallpapers yet, mark some in ${WeebMode.primaryLabel} mode` : "No wallpapers in " + Paths.display(Wallpapers.directory)
  }

  GridView {
    id: grid

    readonly property int columns: 2

    width: parent.width
    height: Math.min(contentHeight, root.maxHeight)
    visible: Wallpapers.wallpapers.length > 0
    clip: true
    cellWidth: width / columns
    cellHeight: Theme.libraryThumbHeight
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    keyNavigationEnabled: true
    Keys.onPressed: event => {
      const before = currentIndex;
      switch (event.key) {
      case Qt.Key_H:
        moveCurrentIndexLeft();
        break;
      case Qt.Key_L:
        moveCurrentIndexRight();
        break;
      case Qt.Key_K:
        moveCurrentIndexUp();
        break;
      case Qt.Key_J:
        moveCurrentIndexDown();
        break;
      default:
        return;
      }
      event.accepted = currentIndex !== before;
    }
    model: ScriptModel {
      values: Wallpapers.wallpapers
    }

    remove: Transition {
      NumberAnimation {
        property: "opacity"
        to: 0
        duration: Theme.animMove
        easing.type: Theme.easeOut
        easing.overshoot: Theme.easeOvershoot
      }
      NumberAnimation {
        property: "scale"
        to: 0.6
        duration: Theme.animMove
        easing.type: Theme.easeOut
        easing.overshoot: Theme.easeOvershoot
      }
    }

    add: Transition {
      NumberAnimation {
        property: "opacity"
        from: 0
        to: 1
        duration: Theme.animMove
        easing.type: Theme.easeOut
        easing.overshoot: Theme.easeOvershoot
      }
      NumberAnimation {
        property: "scale"
        from: 0.6
        to: 1
        duration: Theme.animMove
        easing.type: Theme.easePop
      }
    }

    displaced: Transition {
      NumberAnimation {
        properties: "x,y"
        duration: Theme.animSlide
        easing.type: Theme.easeOut
        easing.overshoot: Theme.easeOvershoot
      }
      NumberAnimation {
        properties: "opacity,scale"
        to: 1
        duration: Theme.animMove
      }
    }

    delegate: ImageTile {
      id: tile

      required property string modelData
      required property int index
      readonly property bool upscaling: WallpaperTools.active === modelData
      readonly property bool canUpscale: Wallpapers.canUpscale(modelData)
      readonly property bool working: WallpaperTools.isBusy(modelData)
      readonly property bool showActions: hovered || activeFocus || actions.engaged

      width: grid.cellWidth
      height: grid.cellHeight
      source: Wallpapers.thumbFor(modelData)
      resolution: Wallpapers.resolutionOf(modelData)
      resolutionColor: canUpscale ? Theme.warn : Theme.text
      showResolution: showActions && !working
      checked: Wallpapers.current === modelData
      badged: Wallpapers.isSafe(modelData)
      dimmed: working
      onClicked: Wallpapers.set(modelData)
      onRightClicked: Wallpapers.toggleSafe(modelData)
      onActiveFocusChanged: {
        if (activeFocus)
          grid.currentIndex = index;
      }

      Text {
        anchors.centerIn: parent
        visible: tile.upscaling
        text: Math.floor(WallpaperTools.progress * 100) + "%"
        color: Theme.text
        font.family: Theme.labelFont
        font.pixelSize: Theme.menuTitleSize + 2
        font.bold: true
      }

      Column {
        anchors.centerIn: parent
        visible: tile.working && !tile.upscaling
        spacing: 2

        Icon {
          anchors.horizontalCenter: parent.horizontalCenter
          text: "schedule"
          color: Theme.text
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: "Queued"
          color: Theme.text
          font.family: Theme.labelFont
          font.pixelSize: 12
        }
      }

      Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 8
        height: 4
        radius: Theme.corner(2)
        color: Qt.alpha(Theme.surface, 0.7)
        visible: tile.upscaling

        Rectangle {
          width: parent.width * WallpaperTools.progress
          height: parent.height
          radius: parent.radius
          color: Theme.primary

          Behavior on width {
            NumberAnimation {
              duration: Theme.animMove
              easing.type: Theme.easeOut
              easing.overshoot: Theme.easeOvershoot
            }
          }
        }
      }

      Column {
        id: actions

        readonly property bool engaged: crop.engaged || upscale.engaged || safe.engaged || trash.engaged

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.rightMargin: 6
        spacing: 4
        opacity: tile.showActions ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
          NumberAnimation {
            duration: Theme.animHover
          }
        }

        ActionButton {
          id: crop
          icon: "crop"
          text: "Crop"
          onClicked: {
            Panels.close();
            WallpaperCrops.editing = tile.modelData;
          }
        }

        ActionButton {
          id: upscale
          icon: "auto_awesome"
          text: tile.upscaling ? "Upscaling…" : tile.working ? "Queued" : tile.canUpscale ? "Upscale" : "Already sharp"
          available: tile.canUpscale && !tile.working
          onClicked: WallpaperTools.upscale(tile.modelData)
        }

        ActionButton {
          id: safe
          icon: "verified_user"
          text: tile.badged ? "Unmark safe" : "Mark safe"
          onClicked: Wallpapers.toggleSafe(tile.modelData)
        }

        ActionButton {
          id: trash
          icon: "delete"
          text: "Delete"
          available: !tile.working
          onClicked: WallpaperTools.trash(tile.modelData)
        }
      }
    }
  }

  component ActionButton: Rectangle {
    id: button

    property string icon: ""
    property string text: ""
    property bool available: true
    readonly property bool engaged: mouse.containsMouse || activeFocus
    signal clicked

    anchors.right: parent?.right
    activeFocusOnTab: available
    width: engaged ? label.implicitWidth + height + 4 : height
    height: 28
    radius: Theme.corner(height / 2)
    clip: true
    color: mouse.containsMouse && available ? Theme.surfaceContainerHighest : Qt.alpha(Theme.surface, 0.8)

    Behavior on width {
      NumberAnimation {
        duration: Theme.animHover
        easing.type: Theme.easeOut
        easing.overshoot: Theme.easeOvershoot
      }
    }
    Behavior on color {
      ColorAnimation {
        duration: Theme.animHover
      }
    }

    Text {
      id: label
      anchors.right: glyph.left
      anchors.verticalCenter: parent.verticalCenter
      text: button.text
      color: button.available ? Theme.text : Theme.textVariant
      opacity: button.engaged ? 1 : 0
      font.family: Theme.labelFont
      font.pixelSize: 12
    }

    Icon {
      id: glyph
      anchors.right: parent.right
      anchors.rightMargin: (button.height - size) / 2
      anchors.verticalCenter: parent.verticalCenter
      text: button.icon
      color: button.available ? Theme.text : Theme.textVariant
      size: 16
    }

    FocusRing {}

    MouseArea {
      id: mouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: button.available ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: {
        if (button.available)
          button.clicked();
      }
    }
  }

  Scrollbar {
    flickable: grid
  }
}
