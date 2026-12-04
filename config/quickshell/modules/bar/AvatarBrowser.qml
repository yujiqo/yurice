pragma ComponentBehavior: Bound
import QtQuick
import Qt.labs.folderlistmodel
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  readonly property int columns: 5

  spacing: 8

  Row {
    width: parent.width
    spacing: 4

    IconButton {
      anchors.verticalCenter: parent.verticalCenter
      icon: "arrow_upward"
      opacity: AvatarEditor.folder !== "/" ? 1 : 0.4
      onClicked: AvatarEditor.parentFolder()
    }

    IconButton {
      anchors.verticalCenter: parent.verticalCenter
      icon: "home"
      onClicked: AvatarEditor.navigate(Paths.home)
    }

    TextField {
      width: parent.width - 72
      implicitHeight: 40
      leadingIcon: "folder"
      escapeLeaves: true
      text: Paths.display(AvatarEditor.folder)
      onAccepted: text => {
        const value = text.trim();
        if (value.startsWith("/") || value.startsWith("~"))
          AvatarEditor.navigate(Paths.expand(value));
        blur();
      }
      onInputActiveFocusChanged: {
        if (!inputActiveFocus)
          text = Qt.binding(() => Paths.display(AvatarEditor.folder));
      }
    }
  }

  TabTransition {
    id: transition
    current: AvatarEditor.folder
    rank: folder => folder.split("/").filter(part => part !== "").length
    ready: files.status === FolderListModel.Ready
    onShownChanged: grid.positionViewAtBeginning()
  }

  Item {
    width: parent.width
    height: 380
    clip: true

    GridView {
      id: grid
      anchors.fill: parent
      cellWidth: Math.floor(width / root.columns)
      cellHeight: cellWidth
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      opacity: transition.fade
      transform: Translate {
        x: transition.slide
      }
      model: FolderListModel {
        id: files
        folder: Paths.fileUrl(transition.shown)
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.gif", "*.bmp"]
        caseSensitive: false
        showDirsFirst: true
        showDotAndDotDot: false
        sortField: FolderListModel.Name
      }

      delegate: Item {
        id: cell

        required property string fileName
        required property string filePath
        required property bool fileIsDir

        width: grid.cellWidth
        height: grid.cellHeight

        ImageTile {
          anchors.fill: parent
          visible: !cell.fileIsDir
          source: cell.fileIsDir ? "" : Paths.fileUrl(cell.filePath)
          onClicked: AvatarEditor.pick(cell.filePath)
        }

        Rectangle {
          id: folderTile

          signal clicked

          anchors.fill: parent
          anchors.margins: 3
          visible: cell.fileIsDir
          activeFocusOnTab: true
          onClicked: AvatarEditor.navigate(cell.filePath)
          radius: Theme.menuItemRadius - 2
          color: folderMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
          scale: folderMouse.pressed ? Theme.pressScale : 1

          Behavior on color {
            ColorAnimation {
              duration: Theme.animHover
            }
          }

          Behavior on scale {
            NumberAnimation {
              duration: Theme.animMove
              easing.type: Theme.easeOut
            }
          }

          Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -8
            text: "folder"
            color: Theme.primary
            size: 30
          }

          Text {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 6
            horizontalAlignment: Text.AlignHCenter
            text: cell.fileName
            elide: Text.ElideMiddle
            color: Theme.text
            font.family: Theme.labelFont
            font.pixelSize: Theme.menuSubtitleSize - 2
          }

          MouseArea {
            id: folderMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: folderTile.clicked()
          }

          FocusRing {}
        }
      }
    }

    Text {
      anchors.centerIn: parent
      visible: files.status === FolderListModel.Ready && files.count === 0
      opacity: transition.fade
      text: "No images or folders here"
      color: Theme.textVariant
      font.family: Theme.labelFont
      font.pixelSize: Theme.menuSubtitleSize
    }
  }

  Scrollbar {
    flickable: grid
  }
}
