pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Island {
  id: root

  readonly property var player: Media.active
  readonly property bool present: player !== null
  readonly property bool playing: player?.isPlaying ?? false

  panels: ({
      media: mediaPanel
    })
  panelWidth: Theme.mediaPanelWidth
  clickable: true
  onClicked: request("media")
  padding: (Theme.pillHeight - Theme.equalizerSize) / 2
  spacing: 0
  Component {
    id: mediaPanel

    MediaPanel {}
  }

  Item {
    width: Theme.equalizerSize
    height: Theme.pillHeight

    EqualizerBars {
      anchors.centerIn: parent
      playing: root.playing
    }
  }

  Reveal {
    shown: root.expanded && root.present
    leading: Theme.pillSegmentGap

    Label {
      readonly property string artist: root.player?.trackArtist || "Unknown"
      readonly property string title: root.player?.trackTitle || ""
      text: title ? `${artist} — ${title}` : artist
      maxWidth: 300
    }
  }
}
