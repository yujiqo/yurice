pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import qs.theme

Singleton {
  id: root

  readonly property string kdlPath: Paths.cache + "/niri-corners.kdl"
  readonly property string nvimBorderPath: Paths.cache + "/nvim-border"
  readonly property bool active: Settings.boxMode
  readonly property string kdl: kdlFor(active)
  readonly property string nvimBorder: active ? "single\n" : "rounded\n"

  function kdlFor(active) {
    return active ? "window-rule {\n  geometry-corner-radius 0\n}\n" : "window-rule {\n}\n";
  }

  function set(value) {
    Settings.set("boxMode", value === "box" ? true : undefined);
  }

  function apply() {
    if (kdlFile.text() !== kdl)
      kdlFile.setText(kdl);
    if (nvimBorderFile.text() !== nvimBorder) {
      nvimBorderFile.setText(nvimBorder);
      Quickshell.execDetached(["pkill", "-USR1", "-x", "nvim"]);
    }
  }

  onKdlChanged: apply()
  onNvimBorderChanged: apply()
  Component.onCompleted: Theme.roundnessAnimated = true

  Binding {
    target: Theme
    property: "boxy"
    value: root.active
  }

  FileView {
    id: kdlFile
    path: root.kdlPath
    blockLoading: true
    blockWrites: true
    printErrors: false
  }

  FileView {
    id: nvimBorderFile
    path: root.nvimBorderPath
    blockLoading: true
    blockWrites: true
    printErrors: false
  }
}
