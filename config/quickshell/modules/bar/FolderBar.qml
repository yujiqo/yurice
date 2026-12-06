pragma ComponentBehavior: Bound
import QtQuick
import qs.components
import qs.services

Row {
  id: root

  property string folder: ""

  signal navigate(string path)

  width: parent.width
  spacing: 4

  IconButton {
    anchors.verticalCenter: parent.verticalCenter
    icon: "arrow_upward"
    opacity: root.folder !== "/" ? 1 : 0.4
    onClicked: root.navigate(Paths.dirName(root.folder) || "/")
  }

  IconButton {
    anchors.verticalCenter: parent.verticalCenter
    icon: "home"
    onClicked: root.navigate(Paths.home)
  }

  TextField {
    width: parent.width - 72
    implicitHeight: 40
    leadingIcon: "folder"
    escapeLeaves: true
    text: Paths.display(root.folder)
    onAccepted: text => {
      const value = text.trim();
      if (value.startsWith("/") || value.startsWith("~"))
        root.navigate(Paths.expand(value));
      blur();
    }
    onInputActiveFocusChanged: {
      if (!inputActiveFocus)
        text = Qt.binding(() => Paths.display(root.folder));
    }
  }
}
