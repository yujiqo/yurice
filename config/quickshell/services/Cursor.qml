pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import qs.components

Singleton {
  id: root

  readonly property string kdlPath: Paths.cache + "/niri-cursor.kdl"
  readonly property var sizes: [12, 15, 18, 24, 32, 40, 48]
  readonly property string theme: Settings.cursorTheme
  readonly property int size: Settings.cursorSize
  readonly property var themes: scanned
  readonly property bool ready: scannedOnce
  readonly property var current: themes.find(entry => entry.id === theme) ?? null
  readonly property string themeName: current?.name ?? theme
  readonly property bool installed: current !== null
  readonly property bool canShrink: size > sizes[0]
  readonly property bool canGrow: size < sizes[sizes.length - 1]
  readonly property string kdl: Utility.cursorKdl(theme, size)

  property var scanned: []
  property bool scannedOnce: false

  function parseThemes(text) {
    const seen = {};
    const list = [];
    for (const line of (text ?? "").split("\n")) {
      const [id, name, scope] = line.split("\t");
      if (!Utility.validCursorTheme(id) || seen[id])
        continue;
      seen[id] = true;
      list.push({
        id: id,
        name: (name ?? "").trim() || id,
        system: scope !== "user"
      });
    }
    return list.sort((a, b) => a.name.localeCompare(b.name));
  }

  function nextSize(current, direction) {
    if (direction > 0)
      return sizes.find(step => step > current) ?? sizes[sizes.length - 1];
    const lower = sizes.filter(step => step < current);
    return lower.length > 0 ? lower[lower.length - 1] : sizes[0];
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
    const next = nextSize(size, direction);
    Settings.set("cursorSize", next === Utility.defaultCursorSize ? undefined : next);
  }

  function writeKdl() {
    if (kdlFile.text() !== kdl)
      kdlFile.setText(kdl);
  }

  function apply() {
    writeKdl();
    Quickshell.execDetached(["dconf", "write", "/org/gnome/desktop/interface/cursor-theme", `'${theme}'`]);
    Quickshell.execDetached(["dconf", "write", "/org/gnome/desktop/interface/cursor-size", String(size)]);
  }

  onKdlChanged: Qt.callLater(apply)
  Component.onCompleted: refresh()

  Process {
    id: scan
    command: ["sh", Paths.scripts + "/cursor-themes.sh"]
    stdout: StdioCollector {
      onStreamFinished: {
        root.scanned = root.parseThemes(text);
        root.scannedOnce = true;
        root.writeKdl();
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
