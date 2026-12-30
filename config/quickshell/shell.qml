//@ pragma Env QSG_RENDER_LOOP=basic
pragma ComponentBehavior: Bound
import Quickshell
import QtQuick
import qs.services
import qs.modules.bar
import qs.modules.wallpaper
import qs.modules.lock
import qs.modules.screenshot

ShellRoot {
  settings.watchFiles: !SessionLock.sessionLocked

  Component.onCompleted: {
    Keyboard.watch();
    WallpaperPublish.schedule();
    TimeZone.refresh();
    Cursor.apply();
    Motion.apply();
    BoxMode.apply();
    TransparentMode.apply();
  }

  Connections {
    target: Quickshell

    function onReloadCompleted() {
      Quickshell.inhibitReloadPopup();
    }

    function onReloadFailed() {
      Quickshell.inhibitReloadPopup();
    }
  }

  Variants {
    model: Quickshell.screens

    Wallpaper {}
  }

  LazyLoader {
    active: !Displays.outputsSettling

    WallpaperPicker {}
  }

  LazyLoader {
    active: !Displays.outputsSettling

    WallpaperEditor {}
  }

  LockScreen {}

  SessionIntro {}

  SessionOutro {}

  Variants {
    model: Quickshell.screens

    ScreenshotOverlay {}
  }

  Variants {
    model: Quickshell.screens

    DisplayConfirm {}
  }

  Variants {
    model: Quickshell.screens

    Bar {}
  }
}
