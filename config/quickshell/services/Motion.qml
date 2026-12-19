pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import qs.components
import qs.theme

Singleton {
  id: root

  readonly property string kdlPath: Paths.cache + "/niri-animations.kdl"
  readonly property var springAnimations: ["workspace-switch", "window-open", "horizontal-view-movement", "window-movement", "window-resize", "overview-open-close"]
  readonly property string preset: Settings.animationPreset
  readonly property string kdl: kdlFor(preset)

  function kdlFor(preset) {
    if (preset !== "spring")
      return "animations {\n}\n";
    const spring = `spring damping-ratio=${Theme.bouncyDamping} stiffness=${Theme.springStiffness} epsilon=${Theme.springEpsilon}`;
    return `animations {\n${springAnimations.map(name => `  ${name} {\n    ${spring}\n  }\n`).join("")}}\n`;
  }

  function set(value) {
    Settings.set("animationPreset", value === "spring" ? value : undefined);
  }

  function apply() {
    if (kdlFile.text() !== kdl)
      kdlFile.setText(kdl);
  }

  onKdlChanged: apply()

  Binding {
    target: Theme
    property: "animationPreset"
    value: root.preset
  }

  FileView {
    id: kdlFile
    path: root.kdlPath
    blockLoading: true
    blockWrites: true
    printErrors: false
  }
}
