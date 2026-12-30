pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import qs.components

Singleton {
  id: root

  readonly property string directory: Paths.custom + "/quickshell"
  property var values: parse(file.text())
  readonly property string wallpaperDirectory: Paths.expand(values.wallpaperDirectory || "~/Pictures/Wallpapers")
  readonly property string danbooruDirectory: Paths.expand(values.danbooruDirectory || "~/Pictures/Danbooru")
  readonly property string screenshotDirectory: Paths.expand(values.screenshotDirectory || "~/Pictures/Screenshots")
  readonly property string avatarPath: Paths.expand(values.avatar || Paths.custom + "/avatars/weeb.jpg")
  readonly property string normieAvatarPath: Paths.expand(values.normieAvatar || Paths.custom + "/avatars/normie.jpg")

  readonly property int idleScreenOff: values.idleScreenOff ?? 10
  readonly property int idleLockedScreenOff: values.idleLockedScreenOff ?? 1
  readonly property int idleLock: values.idleLock ?? 30
  readonly property int idleSuspend: values.idleSuspend ?? 5

  readonly property bool clock24h: values.clock24h ?? true
  readonly property bool clockSeconds: values.clockSeconds ?? false
  readonly property string shortTimeFormat: Utility.timeFormat(clock24h, false)
  readonly property string timeFormat: Utility.timeFormat(clock24h, clockSeconds)

  readonly property var hiddenIslands: Array.isArray(values.hiddenIslands) ? values.hiddenIslands : []
  readonly property var resourcesPill: Array.isArray(values.resourcesPill) ? values.resourcesPill : ["cpu", "gpu"]
  readonly property var dockApps: Array.isArray(values.dockApps) ? values.dockApps.filter(id => typeof id === "string" && id !== "") : []

  readonly property var weatherLocation: values.weatherLocation ?? null
  readonly property bool weatherFahrenheit: values.weatherFahrenheit ?? false
  readonly property bool syncTimeZone: values.syncTimeZone ?? true

  readonly property string animationPreset: values.animationPreset === "spring" ? "spring" : "easing"
  readonly property bool boxMode: values.boxMode === true
  readonly property bool transparentMode: values.transparentMode === true

  readonly property string cursorTheme: Utility.validCursorTheme(values.cursorTheme) ? values.cursorTheme : Utility.defaultCursorTheme
  readonly property int cursorSize: Number.isFinite(values.cursorSize) ? Math.round(Math.min(Utility.maxCursorSize, Math.max(Utility.minCursorSize, values.cursorSize))) : Utility.defaultCursorSize

  function parse(text) {
    if (text.trim() === "")
      return {};
    try {
      return JSON.parse(text);
    } catch (e) {
      console.warn("Settings: invalid settings.json:", e.message);
      return {};
    }
  }

  function set(key, value) {
    const next = Object.assign({}, values);
    next[key] = value;
    values = next;
    file.setText(JSON.stringify(next, null, 2) + "\n");
  }

  Component.onCompleted: {
    Quickshell.execDetached(["mkdir", "-p", directory]);
  }

  FileView {
    id: file
    path: root.directory + "/settings.json"
    blockLoading: true
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.values = root.parse(text())
  }
}
