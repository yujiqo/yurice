pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
  id: root

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property bool ready: !!sink?.audio
  readonly property bool muted: sink?.audio?.muted ?? false
  readonly property real volume: sink?.audio?.volume ?? 0
  readonly property int percent: Math.round((sink?.audio?.volume ?? 0) * 100)

  readonly property var source: Pipewire.defaultAudioSource
  readonly property var sinks: devices(Pipewire.nodes.values, true)
  readonly property var sources: devices(Pipewire.nodes.values, false)

  readonly property bool wiredHeadphones: {
    const props = sink?.properties ?? {};
    if (String(props["device.api"] ?? "") !== "alsa")
      return false;
    const icon = String(props["device.icon_name"] ?? props["device.icon-name"] ?? "").toLowerCase();
    const name = String(props["node.nick"] ?? sink?.nickname ?? sink?.name ?? "").toLowerCase();
    return icon === "audio-headphones" || name.includes("headphone");
  }

  function devices(nodes, isSink) {
    return nodes.filter(node => node?.audio && !node.isStream && node.isSink === isSink).sort((a, b) => deviceName(a).localeCompare(deviceName(b)) || a.name.localeCompare(b.name));
  }

  function deviceName(node) {
    return node?.nickname || node?.description || node?.name || "";
  }

  function deviceDetail(node) {
    const description = node?.description ?? "";
    return description === deviceName(node) ? "" : description;
  }

  function setSink(node) {
    Pipewire.preferredDefaultAudioSink = node;
  }

  function setSource(node) {
    Pipewire.preferredDefaultAudioSource = node;
  }

  function toggleMute() {
    if (ready)
      sink.audio.muted = !sink.audio.muted;
  }

  function setVolume(value) {
    if (ready) {
      const v = Math.max(0, Math.min(1, value));
      sink.audio.muted = v < 0.005;
      sink.audio.volume = v;
    }
  }

  function changeVolume(delta) {
    if (ready)
      sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + delta));
  }

  PwObjectTracker {
    objects: [root.sink]
  }
}
