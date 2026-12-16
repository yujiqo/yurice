pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import QtQuick
import qs.theme

Singleton {
  id: root

  property string phase: "idle"
  property real reveal: 0
  property bool secured: false
  property bool promptOpen: false
  property string promptOutput: ""
  property int typedLength: 0
  property bool authenticating: false
  property string error: ""
  property var snapshots: ({})
  property var readySurfaces: ({})
  property string pendingPassword: ""
  property bool suspendPending: false
  property bool preparingForSleep: false

  readonly property bool sessionLocked: phase === "locking" || phase === "locked" || phase === "unlocking"

  function lock() {
    if (phase !== "idle")
      return;
    marker.setText("locked");
    const overlayOpen = Wallpapers.pickerOpen || Panels.isOpen || Session.isOpen || Launcher.isOpen;
    Wallpapers.pickerOpen = false;
    Panels.close();
    Session.close();
    Launcher.close();
    phase = "settling";
    settleLimit.restart();
    if (overlayOpen)
      settleDelay.restart();
    else
      Qt.callLater(proceed);
  }

  function proceed(force) {
    if (phase !== "settling")
      return;
    if (!force && (settleDelay.running || Displays.outputsSettling))
      return;
    settleLimit.stop();
    if (preparingForSleep)
      engage();
    else
      startCapture();
  }

  function startCapture() {
    snapshots = {};
    phase = "capturing";
    captureTimeout.restart();
  }

  function lockAndSuspend() {
    suspendPending = true;
    lock();
  }

  function trySuspend() {
    if (!suspendPending || phase !== "locked" || !secured)
      return;
    suspendPending = false;
    Session.run("suspend");
  }

  onPhaseChanged: {
    trySuspend();
    if (phase === "locked")
      Qt.callLater(prepareAuth);
  }
  onSecuredChanged: trySuspend()

  function powerOffMonitors() {
    Quickshell.execDetached(["niri", "msg", "action", "power-off-monitors"]);
  }

  function handleSleepSignal(line) {
    if (line === "b true") {
      preparingForSleep = true;
      Displays.holdOutputs();
      if (phase === "capturing") {
        captureTimeout.stop();
        phase = "settling";
        settleLimit.restart();
      }
      lock();
      if (revealAnim.running)
        startReveal();
    } else if (line === "b false") {
      preparingForSleep = false;
    }
  }

  function snapshotReady(output, url) {
    if (phase !== "capturing")
      return;
    const next = Object.assign({}, snapshots);
    next[output] = url;
    snapshots = next;
    if (Quickshell.screens.every(screen => snapshots[screen.name]))
      engage();
  }

  function engage() {
    if (phase !== "capturing" && phase !== "settling")
      return;
    captureTimeout.stop();
    reveal = 0;
    readySurfaces = {};
    phase = "locking";
    readyTimeout.restart();
    tryReveal();
  }

  function setSecured(on) {
    secured = on;
    tryReveal();
  }

  function surfaceReady(output) {
    const next = Object.assign({}, readySurfaces);
    next[output] = true;
    readySurfaces = next;
    tryReveal();
  }

  function tryReveal() {
    if (secured && Quickshell.screens.every(screen => readySurfaces[screen.name]))
      startReveal();
  }

  function startReveal() {
    if (phase !== "locking")
      return;
    if (preparingForSleep) {
      readyTimeout.stop();
      revealAnim.stop();
      reveal = 1;
      phase = "locked";
      return;
    }
    if (revealAnim.running)
      return;
    readyTimeout.stop();
    revealAnim.to = 1;
    revealAnim.start();
  }

  function setTypedLength(length) {
    typedLength = length;
  }

  function openPrompt(output) {
    if (phase !== "locked" || authenticating)
      return;
    promptOutput = output;
    promptOpen = true;
  }

  function closePrompt() {
    if (authenticating)
      return;
    promptOpen = false;
    error = "";
  }

  function prepareAuth() {
    if (phase !== "locked" || pam.active)
      return;
    pam.start();
  }

  function submit(password) {
    if (phase !== "locked" || authenticating)
      return;
    error = "";
    authenticating = true;
    pendingPassword = password;
    authTimeout.restart();
    if (pam.responseRequired)
      pam.respond(password);
    else if (!pam.active && !pam.start())
      failAuth("Can't check the password right now");
  }

  function failAuth(message) {
    authTimeout.stop();
    pendingPassword = "";
    authenticating = false;
    error = message;
    Qt.callLater(prepareAuth);
  }

  function beginUnlock() {
    authTimeout.stop();
    pendingPassword = "";
    authenticating = false;
    error = "";
    promptOpen = false;
    phase = "unlocking";
    revealAnim.stop();
    revealAnim.to = 0;
    revealAnim.start();
  }

  function finishUnlock() {
    pam.abort();
    marker.setText("");
    suspendPending = false;
    phase = "idle";
    snapshots = {};
    if (preparingForSleep)
      lock();
  }

  NumberAnimation {
    id: revealAnim
    target: root
    property: "reveal"
    duration: Theme.animLock
    easing.type: Theme.easeInOut
    onFinished: {
      if (root.phase === "locking")
        root.phase = "locked";
      else if (root.phase === "unlocking")
        root.finishUnlock();
    }
  }

  Timer {
    id: settleDelay
    interval: Theme.animLockSettle
    onTriggered: root.proceed()
  }

  Timer {
    id: settleLimit
    interval: 2000
    onTriggered: root.proceed(true)
  }

  Connections {
    target: Displays
    function onOutputsSettled() {
      root.proceed();
    }
  }

  Timer {
    id: captureTimeout
    interval: 500
    onTriggered: root.engage()
  }

  Timer {
    id: authTimeout
    interval: 30000
    onTriggered: {
      pam.abort();
      root.failAuth("Can't check the password right now");
    }
  }

  Timer {
    id: readyTimeout
    interval: 1500
    onTriggered: root.startReveal()
  }

  PamContext {
    id: pam
    config: "login"
    onPamMessage: {
      if (responseRequired && root.authenticating)
        respond(root.pendingPassword);
    }
    onCompleted: result => {
      if (!root.authenticating)
        return;
      if (result === PamResult.Success)
        root.beginUnlock();
      else
        root.failAuth("Wrong password");
    }
    onError: {
      if (root.authenticating)
        root.failAuth("Can't check the password right now");
    }
  }

  FileView {
    id: marker
    path: `${Quickshell.env("XDG_RUNTIME_DIR")}/yurice-locked-${Quickshell.env("WAYLAND_DISPLAY")}`
    blockLoading: true
    blockWrites: true
    printErrors: false
  }

  Process {
    running: !(root.preparingForSleep && root.secured && root.phase === "locked")
    command: ["systemd-inhibit", "--what=sleep", "--mode=delay", "--who=yurice", "--why=Lock the screen before sleep", "sleep", "infinity"]
  }

  Process {
    id: sleepWatch
    running: true
    command: ["busctl", "--system", "--timeout=1d", "wait", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "PrepareForSleep"]
    stdout: SplitParser {
      onRead: line => root.handleSleepSignal(line.trim())
    }
    onExited: code => {
      if (code === 0)
        running = true;
      else
        sleepWatchRetry.restart();
    }
  }

  Timer {
    id: sleepWatchRetry
    interval: 1000
    onTriggered: sleepWatch.running = true
  }

  Timer {
    id: relockDelay
    interval: 6000
    onTriggered: {
      root.reveal = 1;
      root.phase = "locked";
    }
  }

  Timer {
    interval: 8000
    running: root.sessionLocked && !root.secured
    onTriggered: Quickshell.execDetached(["sh", Paths.scripts + "/recover-session.sh", "-p", Quickshell.shellDir])
  }

  Component.onCompleted: {
    if (marker.text().trim() === "locked") {
      phase = "relocking";
      relockDelay.start();
    }
  }

  IdleMonitor {
    enabled: root.phase === "idle" && Settings.idleScreenOff > 0 && !Caffeine.active
    timeout: Math.max(1, Settings.idleScreenOff) * 60
    onIsIdleChanged: {
      if (isIdle)
        Qt.callLater(root.powerOffMonitors);
    }
  }

  IdleMonitor {
    enabled: root.phase === "idle" && Settings.idleLock > 0 && !Caffeine.active
    timeout: Math.max(1, Settings.idleLock) * 60
    onIsIdleChanged: {
      if (isIdle)
        Qt.callLater(root.lock);
    }
  }

  IdleMonitor {
    enabled: root.phase === "locked" && root.secured && Settings.idleLockedScreenOff > 0 && !Caffeine.active
    timeout: Math.max(1, Settings.idleLockedScreenOff) * 60
    onIsIdleChanged: {
      if (isIdle)
        Qt.callLater(root.powerOffMonitors);
    }
  }

  IdleMonitor {
    enabled: root.phase === "locked" && root.secured && Settings.idleSuspend > 0 && !Caffeine.active
    timeout: Math.max(1, Settings.idleSuspend) * 60
    onIsIdleChanged: {
      if (isIdle)
        Qt.callLater(() => Session.run("suspend"));
    }
  }

  IpcHandler {
    target: "lock"

    function lock(): void {
      root.lock();
    }
    function isLocked(): bool {
      return root.sessionLocked;
    }
  }
}
