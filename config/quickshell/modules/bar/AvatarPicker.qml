pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  readonly property bool cropping: AvatarEditor.file !== ""

  spacing: 10

  Item {
    width: parent.width
    height: 48

    IconButton {
      id: backButton
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      icon: "arrow_back"
      onClicked: root.cropping && !AvatarEditor.saving ? AvatarEditor.back() : AvatarEditor.close()
    }

    Avatar {
      id: current
      anchors.left: backButton.right
      anchors.leftMargin: 8
      anchors.verticalCenter: parent.verticalCenter
      width: 36
      height: 36
      path: AvatarEditor.target
      iconSize: 20
    }

    Column {
      anchors.left: current.right
      anchors.leftMargin: 12
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      spacing: 2

      Label {
        width: parent.width
        text: WeebMode.labelFor(AvatarEditor.mode) + " picture"
        pixelSize: Theme.menuTitleSize
      }

      Label {
        width: parent.width
        text: root.cropping ? Paths.baseName(AvatarEditor.file) : "Pick an image"
        color: Theme.textVariant
        pixelSize: Theme.menuSubtitleSize
      }
    }
  }

  TabTransition {
    id: transition
    current: root.cropping ? "crop" : "browse"
    order: ["browse", "crop"]
  }

  Item {
    width: parent.width
    height: transition.shown === "crop" ? cropper.implicitHeight : browser.implicitHeight

    AvatarBrowser {
      id: browser
      width: parent.width
      visible: transition.shown === "browse"
      opacity: transition.fade
      transform: Translate {
        x: transition.slide
      }
    }

    AvatarCropper {
      id: cropper
      width: parent.width
      visible: transition.shown === "crop"
      opacity: transition.fade
      transform: Translate {
        x: transition.slide
      }
    }
  }
}
