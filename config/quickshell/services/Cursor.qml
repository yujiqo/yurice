pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import qs.components

Singleton {
  id: root

  readonly property string kdlPath: Paths.cache + "/niri-cursor.kdl"
  readonly property var fallbackSizes: [24, 32, 48, 64, 96]
  readonly property string theme: Settings.cursorTheme
  readonly property var themes: scanned
  readonly property bool ready: scannedOnce
  readonly property var current: themes.find(entry => entry.id === theme) ?? null
  readonly property string themeName: current?.name ?? theme
  readonly property bool installed: current !== null
  readonly property var sizes: current?.sizes.length > 0 ? current.sizes : fallbackSizes
  readonly property int size: nearestSize(sizes, Settings.cursorSize)
  readonly property bool canShrink: sizes.indexOf(size) > 0
  readonly property bool canGrow: sizes.indexOf(size) < sizes.length - 1
  readonly property string kdl: Utility.cursorKdl(theme, size)

  property var scanned: []
  property bool scannedOnce: false

  function parseThemes(text) {
    const seen = {};
    const list = [];
    for (const line of (text ?? "").split("\n")) {
      const [id, name, scope, sizeList, path] = line.split("\t");
      if (!Utility.validCursorTheme(id) || seen[id])
        continue;
      seen[id] = true;
      list.push({
        id: id,
        name: (name ?? "").trim() || id,
        system: scope !== "user",
        sizes: parseSizes(sizeList),
        path: path ?? ""
      });
    }
    return list.sort((a, b) => a.name.localeCompare(b.name));
  }

  function parseSizes(text) {
    const values = (text ?? "").split(",").map(Number).filter(value => Number.isInteger(value) && value > 0);
    return [...new Set(values)].sort((a, b) => a - b);
  }

  function nearestSize(list, wanted) {
    return list.reduce((best, value) => Math.abs(value - wanted) < Math.abs(best - wanted) ? value : best, list[0]);
  }

  function nextSize(list, current, direction) {
    const index = list.indexOf(nearestSize(list, current));
    return list[Math.max(0, Math.min(list.length - 1, index + Math.sign(direction)))];
  }

  function refresh() {
    scan.running = true;
  }

  function setTheme(id) {
    if (!themes.some(entry => entry.id === id))
      return;
    Settings.set("cursorTheme", id === Utility.defaultCursorTheme ? undefined : id);
  }

  function setSize(direction) {
    const next = nextSize(sizes, size, direction);
    Settings.set("cursorSize", next === Utility.defaultCursorSize ? undefined : next);
  }

  function writeKdl() {
    if (kdlFile.text() !== kdl)
      kdlFile.setText(kdl);
  }

  function apply() {
    if (!ready)
      return;
    writeKdl();
    Quickshell.execDetached(["dconf", "write", "/org/gnome/desktop/interface/cursor-theme", `'${theme}'`]);
    Quickshell.execDetached(["dconf", "write", "/org/gnome/desktop/interface/cursor-size", String(size)]);
  }

  onKdlChanged: Qt.callLater(apply)
  onReadyChanged: apply()
  Component.onCompleted: refresh()

  Process {
    id: scan
    command: ["sh", Paths.scripts + "/cursor-themes.sh"]
    stdout: StdioCollector {
      onStreamFinished: {
        root.scanned = root.parseThemes(text);
        root.scannedOnce = true;
      }
    }
  }

  FileView {
    id: kdlFile
    path: root.kdlPath
    blockLoading: true
    blockWrites: true
    printErrors: false
  }
}
