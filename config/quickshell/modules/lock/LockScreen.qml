pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.theme
import qs.components
import qs.services

Scope {
  Variants {
    model: Quickshell.screens

    LockSnapshot {}
  }

  WlSessionLock {
    locked: SessionLock.sessionLocked
    onSecureChanged: SessionLock.setSecured(secure)

    WlSessionLockSurface {
      id: surface

      color: Theme.scrim

      LockSurface {
        id: face
        anchors.fill: parent
        imageSize: Utility.pixelSize(surface.screen)
        onReady: SessionLock.surfaceReady(surface.screen?.name)
        wallpaper: WallpaperPublish.displayFile
        wallpaperFrame: WallpaperCrops.frameFor(Wallpapers.current, Utility.pixelSize(surface.screen))
        snapshot: SessionLock.snapshots[surface.screen?.name] ?? ""
        reveal: SessionLock.reveal
        interactive: SessionLock.phase === "locked"
        primary: surface.screen?.name === SessionLock.promptOutput
        users: [
          {
            name: Session.userName,
            avatar: WeebMode.avatar
          }
        ]
        promptOpen: SessionLock.promptOpen
        mirrorLength: SessionLock.typedLength
        busy: SessionLock.authenticating
        error: SessionLock.error
        firmwareAvailable: Session.firmwareAvailable
        timeText: Qt.formatDateTime(Clock.date, Clock.timeFormat)
        dateText: Qt.formatDateTime(Clock.date, "dddd, d MMMM")
        batteryAvailable: Battery.available
        batteryPercent: Battery.percent
        batteryPlugged: Battery.plugged
        batteryColor: Battery.glyphColor
        capsLock: CapsLock.active
        layoutName: Niri.currentLayout
        dateExtras: [
          Icon {
            visible: Weather.ready
            text: Weather.current.icon
            color: Theme.clock
            size: Theme.menuIconSize
          },
          Label {
            visible: Weather.ready
            text: Math.round(Weather.temperature) + Weather.temperatureUnit
            color: Theme.clock
            pixelSize: Theme.lockDateSize
          }
        ]
        extras: LockMedia {
          backdrop: face.backdrop
        }
        onPromptRequested: SessionLock.openPrompt(surface.screen?.name)
        onPromptDismissed: SessionLock.closePrompt()
        onSubmitted: password => SessionLock.submit(password)
        onTyped: length => SessionLock.setTypedLength(length)
        onPowerRequested: action => Session.power(action)
      }
    }
  }
}
