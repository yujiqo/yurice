pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import QtQuick
import qs.theme
import qs.components

Singleton {
  id: root

  readonly property var sessionCommand: ["sh", Paths.scripts + "/start-session.sh"].concat((Quickshell.env("YURICE_SESSION") || "niri-session").split(" "))

  property string phase: "waiting"
  property real reveal: 0
  property bool promptOpen: false
  property string promptOutput: ""
  property int typedLength: 0
  property string placeholder: "Password"
  property bool authenticating: false
  property string error: ""
  property string pendingPassword: ""
  property bool passwordSent: false
  property bool cursorPending: false
  property int selected: Math.max(0, users.indexOf(lastUser.text().trim()))
  property var readySurfaces: ({})

  readonly property var users: {
    const list = [];
    for (const line of passwd.text().split("\n")) {
      const fields = line.split(":");
      const uid = parseInt(fields[2]);
      if (fields.length < 7 || uid < 1000 || uid >= 60000 || /(nologin|false)$/.test(fields[6]))
        continue;
      list.push(fields[0]);
    }
    return list.sort();
  }
  readonly property var profiles: users.map(name => ({
        name: name,
        avatar: `${Paths.shared}/users/${name}/avatar.jpg`
      }))
  readonly property string userName: users[selected] ?? ""
  readonly property string userDir: `${Paths.shared}/users/${userName}`
  readonly property string wallpaper: userName === "" ? "" : `${userDir}/wallpaper.jpg`
  readonly property var clockSettings: parseJson(clockFile.text())
  readonly property string timeFormat: Utility.timeFormat(clockSettings.clock24h ?? true, clockSettings.clockSeconds ?? false)
  readonly property var cursorSettings: parseJson(cursorFile.text())
  readonly property string cursorKdl: Utility.cursorKdl(cursorSettings.theme, cursorSettings.size)
  readonly property var shape: parseJson(shapeFile.text())
  readonly property bool boxMode: shape.boxMode === true
  readonly property bool transparentMode: shape.transparentMode === true
  readonly property string animationPreset: parseJson(motionFile.text()).animationPreset === "spring" ? "spring" : "easing"

  onCursorKdlChanged: Qt.callLater(writeCursor)
  onBoxModeChanged: Theme.boxy = boxMode
  onTransparentModeChanged: Theme.transparent = transparentMode
  onAnimationPresetChanged: Theme.animationPreset = animationPreset

  function writeCursor() {
    if (cursorLinker.running) {
      cursorPending = true;
      return;
    }
    cursorLinker.command = ["sh", Paths.scripts + "/greeter-cursor.sh", `${userDir}/icons`, `${Paths.shared}/greeter/icons`];
    cursorLinker.running = true;
  }

  function parseJson(text) {
    try {
      const parsed = JSON.parse(text);
      return parsed && typeof parsed === "object" ? parsed : {};
    } catch (e) {
      return {};
    }
  }

  onUserDirChanged: {
    Theme.paletteFile = `${userDir}/colors.json`;
    Qt.callLater(writeCursor);
  }
  Component.onCompleted: {
    Theme.paletteFile = `${userDir}/colors.json`;
    Theme.boxy = boxMode;
    Theme.roundnessAnimated = true;
    Theme.transparent = transparentMode;
    Theme.glassAnimated = true;
    Theme.animationPreset = animationPreset;
    readyTimeout.start();
    writeCursor();
  }

  function surfaceReady(output) {
    const next = Object.assign({}, readySurfaces);
    next[output] = true;
    readySurfaces = next;
    if (Quickshell.screens.every(screen => readySurfaces[screen.name]))
      show();
  }

  function show() {
    if (phase !== "waiting")
      return;
    readyTimeout.stop();
    phase = "showing";
    animate(1);
  }

  function animate(to) {
    revealAnim.stop();
    revealAnim.to = to;
    revealAnim.start();
  }

  function setTypedLength(length) {
    typedLength = length;
  }

  function openPrompt(output) {
    if (phase !== "ready" || authenticating)
      return;
    promptOutput = output;
    promptOpen = true;
  }

  function closePrompt() {
    if (authenticating)
      return;
    promptOpen = false;
    error = "";
    placeholder = "Password";
    if (Greetd.state !== GreetdState.Inactive)
      Greetd.cancelSession();
  }

  function selectUser(index) {
    if (phase !== "ready" || authenticating || index === selected || index < 0 || index >= users.length)
      return;
    closePrompt();
    selected = index;
  }

  function submit(password) {
    if (phase !== "ready" || authenticating)
      return;
    error = "";
    authenticating = true;
    pendingPassword = password;
    if (Greetd.state === GreetdState.Authenticating) {
      respond();
      return;
    }
    passwordSent = false;
    Greetd.createSession(userName);
  }

  function respond() {
    const value = pendingPassword;
    pendingPassword = "";
    passwordSent = true;
    Greetd.respond(value);
  }

  function failAuth(message) {
    pendingPassword = "";
    authenticating = false;
    placeholder = "Password";
    error = message;
  }

  Connections {
    target: Greetd
    function onAuthMessage(message, isError, responseRequired, echoResponse) {
      if (!responseRequired) {
        if (isError)
          root.error = message;
        Greetd.respond("");
        return;
      }
      if (!root.passwordSent) {
        root.respond();
        return;
      }
      root.authenticating = false;
      root.placeholder = message.trim() || "Password";
    }
    function onAuthFailure(message) {
      if (Greetd.state !== GreetdState.Inactive)
        Greetd.cancelSession();
      root.failAuth("Wrong password");
    }
    function onError(message) {
      console.warn("GreeterSession: greetd error:", message);
      root.failAuth(root.passwordSent ? "Wrong password" : "Can't log in right now");
    }
    function onReadyToLaunch() {
      lastUser.setText(root.userName);
      root.authenticating = false;
      root.promptOpen = false;
      root.phase = "leaving";
      root.animate(0);
    }
  }

  NumberAnimation {
    id: revealAnim
    target: root
    property: "reveal"
    duration: Theme.animLock
    easing.type: Theme.easeInOut
    onFinished: {
      if (root.phase === "showing") {
        root.phase = "ready";
      } else if (root.phase === "leaving") {
        Greetd.launch(root.sessionCommand);
      }
    }
  }

  Timer {
    id: readyTimeout
    interval: 2000
    onTriggered: root.show()
  }

  FileView {
    id: passwd
    path: Quickshell.env("YURICE_PASSWD") || "/etc/passwd"
    blockLoading: true
    printErrors: false
  }

  FileView {
    id: clockFile
    path: root.userName === "" ? "" : `${root.userDir}/clock.json`
    blockLoading: true
    printErrors: false
  }

  FileView {
    id: shapeFile
    path: root.userName === "" ? "" : `${root.userDir}/shape.json`
    blockLoading: true
    printErrors: false
  }

  FileView {
    id: motionFile
    path: root.userName === "" ? "" : `${root.userDir}/motion.json`
    blockLoading: true
    printErrors: false
  }

  FileView {
    id: cursorFile
    path: root.userName === "" ? "" : `${root.userDir}/cursor.json`
    blockLoading: true
    printErrors: false
  }

  Process {
    id: cursorLinker
    onExited: {
      if (root.cursorPending) {
        root.cursorPending = false;
        root.writeCursor();
        return;
      }
      if (greeterCursor.text() !== root.cursorKdl)
        greeterCursor.setText(root.cursorKdl);
    }
  }

  FileView {
    id: greeterCursor
    path: `${Paths.shared}/greeter/cursor.kdl`
    blockLoading: true
    blockWrites: true
    printErrors: false
  }

  FileView {
    id: lastUser
    path: `${Paths.shared}/greeter/last-user`
    blockLoading: true
    blockWrites: true
    printErrors: false
  }
}
