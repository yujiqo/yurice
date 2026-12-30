pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Item {
  id: root

  property Item backdrop: null

  readonly property var player: Media.active
  readonly property bool playing: player?.isPlaying ?? false
  readonly property string trackText: [player?.trackTitle || "", player?.trackArtist || ""].filter(part => part !== "").join(" · ") || player?.identity || ""
  property string shownText: ""

  onTrackTextChanged: {
    if (player)
      shownText = trackText;
  }
  Component.onCompleted: shownText = trackText

  implicitWidth: pill.width
  implicitHeight: pill.height
  visible: appear.present

  Spring {
    id: appear
    target: root.player ? 1 : 0
    Component.onCompleted: snap()
  }

  Rectangle {
    id: pill
    y: (1 - appear.progress) * Theme.slideDistance
    opacity: appear.progress
    width: content.implicitWidth + Theme.lockPillHeight / 2
    height: Theme.lockPillHeight
    radius: Theme.corner(height / 2)
    color: Theme.panelSurface
    clip: true

    GlassPane {
      backdrop: root.backdrop
      radius: pill.radius
    }

    Behavior on width {
      NumberAnimation {
        duration: Theme.animMove
        easing.type: Theme.easeOut
        easing.overshoot: Theme.easeOvershoot
      }
    }

    Row {
      id: content
      anchors.centerIn: parent
      spacing: Theme.pillSegmentGap

      EqualizerBars {
        anchors.verticalCenter: parent.verticalCenter
        playing: root.playing
      }

      Label {
        anchors.verticalCenter: parent.verticalCenter
        text: root.shownText
        maxWidth: Theme.lockMediaLabelWidth
        pixelSize: Theme.menuSubtitleSize + 1
      }

      Row {
        anchors.verticalCenter: parent.verticalCenter

        IconButton {
          activeFocusOnTab: false
          icon: "skip_previous"
          opacity: root.player?.canGoPrevious ? 1 : 0.4
          onClicked: root.player?.previous()
        }

        IconButton {
          activeFocusOnTab: false
          icon: root.playing ? "pause" : "play_arrow"
          onClicked: root.player?.togglePlaying()
        }

        IconButton {
          activeFocusOnTab: false
          icon: "skip_next"
          opacity: root.player?.canGoNext ? 1 : 0.4
          onClicked: root.player?.next()
        }
      }
    }
  }
}
