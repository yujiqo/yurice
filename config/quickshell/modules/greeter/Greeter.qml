pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.modules.lock

Scope {
  Component.onCompleted: CapsLock.watch()

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: window

      required property ShellScreen modelData
      screen: modelData

      anchors {
        top: true
        bottom: true
        left: true
        right: true
      }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "yurice-greeter"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      color: Theme.scrim

      LockSurface {
        anchors.fill: parent
        imageSize: Utility.pixelSize(window.modelData)
        wallpaper: GreeterSession.wallpaper
        reveal: GreeterSession.reveal
        interactive: GreeterSession.phase === "ready"
        primary: window.modelData.name === GreeterSession.promptOutput
        users: GreeterSession.profiles
        selected: GreeterSession.selected
        promptOpen: GreeterSession.promptOpen
        mirrorLength: GreeterSession.typedLength
        placeholder: GreeterSession.placeholder
        busy: GreeterSession.authenticating
        error: GreeterSession.error
        firmwareAvailable: Session.firmwareAvailable
        timeText: Qt.formatDateTime(Clock.date, GreeterSession.timeFormat)
        dateText: Qt.formatDateTime(Clock.date, "dddd, d MMMM")
        batteryAvailable: Battery.available
        batteryPercent: Battery.percent
        batteryPlugged: Battery.plugged
        batteryColor: Battery.glyphColor
        capsLock: CapsLock.active
        layoutName: Niri.currentLayout
        onReady: GreeterSession.surfaceReady(window.modelData.name)
        onPromptRequested: GreeterSession.openPrompt(window.modelData.name)
        onPromptDismissed: GreeterSession.closePrompt()
        onSubmitted: password => GreeterSession.submit(password)
        onTyped: length => GreeterSession.setTypedLength(length)
        onPowerRequested: action => Session.power(action)
        onUserSelected: index => GreeterSession.selectUser(index)
      }
    }
  }
}
