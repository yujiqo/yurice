pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  property string paletteFile: Quickshell.env("HOME") + "/.cache/yurice/colors.json"
  property string animationPreset: "easing"
  readonly property bool bouncy: animationPreset === "spring"
  property bool boxy: false
  property bool roundnessAnimated: false
  property real roundness: boxy ? 0 : 1

  Behavior on roundness {
    enabled: root.roundnessAnimated
    NumberAnimation {
      duration: root.animSlide
      easing.type: root.easeInOut
    }
  }

  function corner(radius) {
    return radius * roundness;
  }

  property bool transparent: false
  property bool glassAnimated: false
  property real glass: transparent ? 1 : 0
  readonly property bool blurred: glass > 0

  Behavior on glass {
    enabled: root.glassAnimated
    NumberAnimation {
      duration: root.animSlide
      easing.type: root.easeInOut
    }
  }

  function glassy(solid, opacity) {
    return Qt.alpha(solid, 1 - (1 - opacity) * glass);
  }

  function reloadPalette() {
    paletteView.reload();
  }

  // --- Accent palette ---
  readonly property color clock: tertiary
  readonly property color music: tertiary
  readonly property color wifi: primary
  readonly property color ethernet: primary
  readonly property color bluetooth: primary
  readonly property color off: outline
  readonly property color volume: secondary
  readonly property color brightness: secondary
  readonly property color good: shown.good
  readonly property color charging: good
  readonly property color warn: error
  readonly property color bad: shown.bad
  readonly property color balanced: secondary
  readonly property color weather: primary
  readonly property color wallpaper: secondary
  readonly property color resources: primary

  // --- Surfaces / text ---
  readonly property color surface: shown.surface
  readonly property color surfaceHover: shown.surfaceContainerHigh
  readonly property color divider: shown.outlineVariant
  readonly property color text: shown.text
  readonly property color textVariant: shown.textVariant
  readonly property color surfaceContainer: shown.surfaceContainer
  readonly property color surfaceContainerHigh: shown.surfaceContainerHigh
  readonly property color surfaceContainerHighest: shown.surfaceContainerHighest
  readonly property color outline: shown.outline
  readonly property real panelGlassOpacity: 0.8
  readonly property real cardGlassOpacity: 0.4
  readonly property int blurInset: 1
  readonly property int glassBlurLevels: 5
  readonly property color panelSurface: glassy(surface, panelGlassOpacity)
  readonly property color panelSurfaceHover: glassy(surfaceHover, panelGlassOpacity)
  readonly property color cardSurface: glassy(surfaceContainer, cardGlassOpacity)

  // --- Material roles ---
  readonly property color primary: shown.primary
  readonly property color textOnPrimary: shown.textOnPrimary
  readonly property color hoverOnPrimary: Qt.alpha(textOnPrimary, 0.18)
  readonly property color primaryContainer: shown.primaryContainer
  readonly property color textOnPrimaryContainer: shown.textOnPrimaryContainer
  readonly property color secondary: shown.secondary
  readonly property color secondaryContainer: shown.secondaryContainer
  readonly property color textOnSecondaryContainer: shown.textOnSecondaryContainer
  readonly property color tertiary: shown.tertiary
  readonly property color error: shown.error

  // --- Workspace dots ---
  readonly property color wsActive: primary
  readonly property color wsUrgent: error
  readonly property color wsOccupied: outline
  readonly property color wsEmpty: surfaceContainerHighest
  readonly property color scrim: "black"

  QtObject {
    id: shown
    property bool animated: false
    property color surface: palette.surface || "#040e0d"
    property color surfaceContainer: palette.surfaceContainer || "#0a1a18"
    property color surfaceContainerHigh: palette.surfaceContainerHigh || "#0d1f1d"
    property color surfaceContainerHighest: palette.surfaceContainerHighest || "#2a3634"
    property color text: palette.onSurface || "#f5e2c5"
    property color textVariant: palette.onSurfaceVariant || "#bec9c6"
    property color outline: palette.outline || "#5c6664"
    property color outlineVariant: palette.outlineVariant || "#3a4a48"
    property color primary: palette.primary || "#80d5cb"
    property color textOnPrimary: palette.onPrimary || "#003733"
    property color primaryContainer: palette.primaryContainer || "#00504a"
    property color textOnPrimaryContainer: palette.onPrimaryContainer || "#9cf2e7"
    property color secondary: palette.secondary || "#b1ccc7"
    property color secondaryContainer: palette.secondaryContainer || "#324b48"
    property color textOnSecondaryContainer: palette.onSecondaryContainer || "#cce8e3"
    property color tertiary: palette.tertiary || "#adcae6"
    property color error: palette.error || "#ffb4ab"
    property color good: palette.good || "#7bd88f"
    property color bad: palette.bad || "#ff6b6b"

    Behavior on surface {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on surfaceContainer {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on surfaceContainerHigh {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on surfaceContainerHighest {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on text {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on textVariant {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on outline {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on outlineVariant {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on primary {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on textOnPrimary {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on primaryContainer {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on textOnPrimaryContainer {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on secondary {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on secondaryContainer {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on textOnSecondaryContainer {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on tertiary {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on error {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on good {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }

    Behavior on bad {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }
  }

  FileView {
    id: paletteView
    path: root.paletteFile
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: shown.animated = true

    JsonAdapter {
      id: palette
      property string surface
      property string surfaceContainer
      property string surfaceContainerHigh
      property string surfaceContainerHighest
      property string onSurface
      property string outline
      property string outlineVariant
      property string primary
      property string onPrimary
      property string primaryContainer
      property string onPrimaryContainer
      property string secondary
      property string secondaryContainer
      property string onSecondaryContainer
      property string tertiary
      property string onSurfaceVariant
      property string error
      property string good
      property string bad
    }
  }

  // --- Metrics ---
  readonly property int barHeight: 30
  readonly property int barMarginTop: 10
  readonly property int barMargin: 10
  readonly property int barGap: 5
  readonly property int pillHeight: 30
  readonly property int pillPadding: 10
  readonly property int pillSegmentGap: 8
  readonly property int pillIconGap: 5
  readonly property int batteryWidth: 18
  readonly property int batteryHeight: 11
  readonly property int batteryBorder: 2
  readonly property int batteryCapGap: 1
  readonly property int batteryCapWidth: 2
  readonly property int batteryCapHeight: 5
  readonly property int batteryBoltSize: 15
  readonly property int batteryLow: 20
  readonly property var resourceLimits: ({
      cpu: [80, 95],
      gpu: [80, 95],
      ram: [80, 90],
      swap: [50, 80],
      disk: [90, 95]
    })
  readonly property int resourcePoll: 2000
  readonly property int resourceDiskPoll: 30000
  readonly property int resourceHistory: 60
  readonly property int sparklineHeight: 36
  readonly property int sparklineStroke: 2
  readonly property real sparklineFill: 0.18
  readonly property int coreBarsHeight: 24
  readonly property int coreBarGap: 2
  readonly property int meterHeight: 8
  readonly property int wsDot: 12
  readonly property int wsDotActive: 28
  readonly property int wsGap: 6
  readonly property int trayIconSize: 18
  readonly property int trayIconGap: 4
  readonly property int trayMenuIconSize: 26
  readonly property int trayMenuItemHeight: 42
  readonly property int dockCell: 52
  readonly property int dockIconSize: 34
  readonly property int dockGap: 6
  readonly property int dockMaxWidth: 760
  readonly property int dockDot: 5
  readonly property int dockDotActive: 14
  readonly property real pickerScale: 0.3
  readonly property int pickerGap: 24
  readonly property int pickerRadius: 14
  readonly property int pickerBorder: 3
  readonly property int cropEditorMargin: 48
  readonly property real cropDim: 0.6
  readonly property int panelWidth: 360
  readonly property int toastWidth: 380
  readonly property int toastAreaHeight: 420
  readonly property int panelRadius: 22
  readonly property int panelPadding: 10
  readonly property int dropdownMaxHeight: 520
  readonly property int userPanelMaxHeight: 780
  readonly property int menuListMaxHeight: 372
  readonly property int menuItemHeight: 54
  readonly property int menuItemRadius: 14
  readonly property int menuGap: 4
  readonly property int menuIconSize: 22
  readonly property int menuHeaderSize: 20
  readonly property int mediaPanelWidth: 340
  readonly property int searchPanelWidth: 520
  readonly property int launcherWidth: 560
  readonly property int discSize: 220
  readonly property int thumbHeight: 110
  readonly property int libraryThumbHeight: 150
  readonly property int menuTitleSize: 17
  readonly property int menuSubtitleSize: 14
  readonly property int closeGrace: 400
  readonly property int animSlide: 300
  readonly property int slideDistance: 40
  readonly property int lockClockSize: 96
  readonly property int lockDateSize: 22
  readonly property int lockEdgeMargin: 24
  readonly property int lockPillHeight: 44
  readonly property real lockClockTop: 0.1
  readonly property int lockClockShadowOffset: 3
  readonly property int lockClockShadowBlur: 3
  readonly property real lockWallpaperDim: 0.35
  readonly property real lockUserIdleScale: 0.6
  readonly property real lockUserRowScale: 0.45
  readonly property int lockUserGap: 16
  readonly property int lockUserWidth: 340
  readonly property int lockUserSpacing: 14
  readonly property int lockAvatarSize: 128
  readonly property int lockNameHeight: 40
  readonly property int lockHintHeight: 34
  readonly property int lockMediaLabelWidth: 260
  readonly property int equalizerSize: 14
  readonly property real equalizerGap: 2.5
  readonly property int equalizerBarWidth: 3
  readonly property int equalizerRest: 4
  readonly property int equalizerPeriod: 280
  readonly property int equalizerPeriodStep: 110

  // --- Fonts ---
  readonly property string iconFont: "Material Symbols Sharp"
  readonly property int iconSize: 20
  readonly property string labelFont: "Agave Nerd Font"
  readonly property int labelSize: 18

  // --- Animation ---
  readonly property int animPress: 100
  readonly property int animHover: 120
  readonly property int animResize: 150
  readonly property int animColor: 200
  readonly property int animTheme: 800
  readonly property int animFadeOut: 180
  readonly property int animFadeIn: 250
  readonly property int animRemove: 200
  readonly property int animMove: 250
  readonly property int animWallpaper: 800
  readonly property int animLock: 550
  readonly property int animLockSettle: 450
  readonly property int animSpin: 900
  readonly property real lockZoom: 0.25
  readonly property int animPickerFade: 200
  readonly property int animPickerStep: 100
  readonly property int panelSettle: 450
  readonly property int barPeek: 2000
  readonly property int typingSettle: 300
  readonly property real animSlowdown: 1.7
  readonly property real springStiffness: bouncy ? bouncyStiffness : 800
  readonly property real springDamping: bouncy ? bouncyDamping : 1.0
  readonly property real bouncyStiffness: 600
  readonly property real bouncyDamping: 0.7
  readonly property real springEpsilon: 0.0001
  readonly property real pickerStagger: 0.06
  readonly property real pickerRevealWidth: 0.35
  readonly property real pickerFadeOutAt: 0.03
  readonly property real pickerWalkAt: 0.98
  readonly property real pickerThumbOversample: 1.0
  readonly property int pickerThumbMinHeight: 720
  readonly property real pickerBlurScale: 0.25
  readonly property int pickerBlurLevels: 7
  readonly property real pickerDim: 0.45
  readonly property int transitionReadyLimit: 600
  readonly property int easeOut: bouncy ? Easing.OutBack : Easing.OutCubic
  readonly property int easeIn: Easing.InCubic
  readonly property int easeInOut: Easing.InOutCubic
  readonly property int easePop: Easing.OutBack
  readonly property real easeOvershoot: 1.0
  readonly property real pressScale: 0.95
  readonly property real pressScaleLarge: 0.98
  readonly property real hoverScale: 1.03
  readonly property real enterScale: 0.95
  readonly property int collapseDrop: 12
  readonly property real cropHandleGrow: 1.2
  readonly property int countdownTick: 1000
}
