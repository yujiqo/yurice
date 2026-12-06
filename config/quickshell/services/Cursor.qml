pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import qs.components

Singleton {
  id: root

  readonly property string kdlPath: Paths.cache + "/niri-cursor.kdl"
  readonly property string previewDir: Paths.cache + "/cursor-previews"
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
  readonly property string userIcons: (Quickshell.env("XDG_DATA_HOME") || Paths.home + "/.local/share") + "/icons"
  readonly property var sharedIconDirs: ["/usr/share/icons/", "/usr/local/share/icons/", "/run/current-system/sw/share/icons/"]
  readonly property string greeterSource: current !== null && theme !== Utility.defaultCursorTheme && !sharedIconDirs.some(dir => current.path.startsWith(dir)) ? current.path : ""
  readonly property bool browsing: browserOpen
  readonly property string browseFolder: folder
  readonly property bool installing: installer.running
  readonly property string installError: lastError
  readonly property bool renaming: renamer.running
  readonly property string renameError: lastRenameError

  property var scanned: []
  property bool scannedOnce: false
  property bool rescan: false
  property int previewRevision: 0
  property bool previewsPending: false
  property string selectAfterScan: ""
  property bool browserOpen: false
  property string folder: Paths.home
  property bool folderChosen: false
  property string lastError: ""
  property string lastRenameError: ""
  property var pendingRename: null

  signal renamed(string from, string to)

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

  function renderPreviews() {
    if (previews.running) {
      previewsPending = true;
      return;
    }
    previews.command = ["sh", Paths.scripts + "/cursor-preview.sh", previewDir].concat(themes.map(entry => entry.path).filter(path => path !== ""));
    previews.running = true;
  }

  function refresh() {
    if (scan.running) {
      rescan = true;
      return;
    }
    scan.running = true;
  }

  function previewUrl(id) {
    return previewRevision > 0 ? `${Paths.fileUrl(`${previewDir}/${id}.png`)}?v=${previewRevision}` : "";
  }

  function removable(entry) {
    const path = entry?.path ?? "";
    return path.startsWith(userIcons + "/") || path.startsWith(Paths.home + "/.icons/");
  }

  function openBrowser() {
    lastError = "";
    browserOpen = true;
    if (!folderChosen)
      downloads.running = true;
  }

  function closeBrowser() {
    browserOpen = false;
    lastError = "";
  }

  function navigate(path) {
    folderChosen = true;
    folder = path.length > 1 ? path.replace(/\/+$/, "") : path;
    lastError = "";
  }

  function install(path) {
    if (installer.running)
      return;
    lastError = "";
    installer.command = ["sh", Paths.scripts + "/install-cursor.sh", path, userIcons];
    installer.running = true;
  }

  function renameProblem(id, name) {
    const value = (name ?? "").trim();
    if (value === "")
      return "Enter a name";
    if (!Utility.validCursorTheme(value))
      return "Names can't contain quotes, slashes or backslashes";
    if (value !== id && themes.some(item => item.id === value))
      return "Another theme already has this name";
    return "";
  }

  function clearRenameError() {
    lastRenameError = "";
  }

  function rename(id, name) {
    const entry = themes.find(item => item.id === id);
    const value = (name ?? "").trim();
    if (!removable(entry) || renamer.running)
      return;
    lastRenameError = renameProblem(id, value);
    if (lastRenameError !== "")
      return;
    if (value === id) {
      renamed(id, id);
      return;
    }
    pendingRename = {
      from: id,
      to: value
    };
    renamer.command = ["sh", Paths.scripts + "/rename-cursor.sh", entry.path, value];
    renamer.running = true;
  }

  function remove(id) {
    const entry = themes.find(item => item.id === id);
    if (!removable(entry) || remover.running)
      return;
    if (id === theme)
      Settings.set("cursorTheme", undefined);
    remover.command = ["sh", Paths.scripts + "/trash.sh", entry.path, entry.path];
    remover.running = true;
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
    Quickshell.execDetached(["dconf", "write", "/org/gnome/desktop/interface/cursor-theme", `'${theme.replace(/'/g, "\\'")}'`]);
    Quickshell.execDetached(["dconf", "write", "/org/gnome/desktop/interface/cursor-size", String(size)]);
  }

  onKdlChanged: Qt.callLater(apply)
  onReadyChanged: apply()
  Component.onCompleted: refresh()

  Process {
    id: scan
    command: ["sh", Paths.scripts + "/cursor-themes.sh"]
    onExited: {
      if (!root.rescan)
        return;
      root.rescan = false;
      running = true;
    }
    stdout: StdioCollector {
      onStreamFinished: {
        root.scanned = root.parseThemes(text);
        root.scannedOnce = true;
        root.renderPreviews();
        if (root.selectAfterScan !== "") {
          root.setTheme(root.selectAfterScan);
          root.selectAfterScan = "";
        }
      }
    }
  }

  Process {
    id: previews
    onExited: {
      root.previewRevision++;
      if (!root.previewsPending)
        return;
      root.previewsPending = false;
      root.renderPreviews();
    }
  }

  Process {
    id: downloads
    command: ["test", "-d", Paths.home + "/Downloads"]
    onExited: code => {
      if (!root.folderChosen)
        root.folder = code === 0 ? Paths.home + "/Downloads" : Paths.home;
    }
  }

  Process {
    id: installer
    stdout: StdioCollector {
      id: installOutput
    }
    onExited: code => {
      if (code !== 0) {
        root.lastError = code === 3 ? "No cursor theme found here" : "Couldn't unpack this";
        return;
      }
      root.selectAfterScan = installOutput.text.split("\n").find(line => line !== "") ?? "";
      root.closeBrowser();
      root.refresh();
    }
  }

  Process {
    id: renamer
    onExited: code => {
      const rename = root.pendingRename;
      root.pendingRename = null;
      if (code !== 0) {
        root.lastRenameError = code === 3 ? "Another theme already has this name" : "Couldn't rename this theme";
        return;
      }
      if (rename.from === root.theme)
        root.selectAfterScan = rename.to;
      root.renamed(rename.from, rename.to);
      root.refresh();
    }
  }

  Process {
    id: remover
    onExited: root.refresh()
  }

  FileView {
    id: kdlFile
    path: root.kdlPath
    blockLoading: true
    blockWrites: true
    printErrors: false
  }
}
