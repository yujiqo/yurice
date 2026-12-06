pragma ComponentBehavior: Bound
import QtQuick
import Qt.labs.folderlistmodel
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  spacing: 8

  Item {
    width: parent.width
    height: 48

    IconButton {
      id: backButton
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      icon: "arrow_back"
      onClicked: Cursor.closeBrowser()
    }

    Column {
      anchors.left: backButton.right
      anchors.leftMargin: 8
      anchors.right: busy.left
      anchors.verticalCenter: parent.verticalCenter
      spacing: 2

      Label {
        width: parent.width
        text: "Add a cursor theme"
        pixelSize: Theme.menuTitleSize
      }

      Label {
        width: parent.width
        text: Cursor.installing ? "Installing…" : Cursor.installError !== "" ? Cursor.installError : "Pick an archive or a theme folder"
        color: Cursor.installError !== "" && !Cursor.installing ? Theme.error : Theme.textVariant
        pixelSize: Theme.menuSubtitleSize
      }
    }

    Spinner {
      id: busy
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      visible: Cursor.installing
    }
  }

  FolderBar {
    folder: Cursor.browseFolder
    onNavigate: path => Cursor.navigate(path)
  }

  MenuItem {
    width: parent.width
    icon: "download_done"
    title: "Install from this folder"
    subtitle: Paths.display(Cursor.browseFolder)
    onClicked: Cursor.install(Cursor.browseFolder)
  }

  TabTransition {
    id: transition
    current: Cursor.browseFolder
    rank: folder => folder.split("/").filter(part => part !== "").length
    ready: files.status === FolderListModel.Ready
    onShownChanged: list.positionViewAtBeginning()
  }

  Item {
    width: parent.width
    height: 320
    clip: true

    ListView {
      id: list
      anchors.fill: parent
      spacing: 2
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      opacity: transition.fade
      transform: Translate {
        x: transition.slide
      }
      model: FolderListModel {
        id: files
        folder: Paths.fileUrl(transition.shown)
        nameFilters: ["*.tar.gz", "*.tgz", "*.tar.xz", "*.txz", "*.tar.bz2", "*.tar.zst", "*.zip"]
        caseSensitive: false
        showDirsFirst: true
        showDotAndDotDot: false
        sortField: FolderListModel.Name
      }

      delegate: MenuItem {
        required property string fileName
        required property string filePath
        required property bool fileIsDir

        width: ListView.view.width
        icon: fileIsDir ? "folder" : "folder_zip"
        title: fileName
        onClicked: fileIsDir ? Cursor.navigate(filePath) : Cursor.install(filePath)
      }
    }

    Text {
      anchors.centerIn: parent
      visible: files.status === FolderListModel.Ready && files.count === 0
      opacity: transition.fade
      text: "No folders or archives here"
      color: Theme.textVariant
      font.family: Theme.labelFont
      font.pixelSize: Theme.menuSubtitleSize
    }
  }

  Scrollbar {
    flickable: list
  }
}
