pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.theme
import qs.components
import qs.services

PanelWindow {
  id: root

  required property ShellScreen modelData
  property string dropdown: ""
  property string glanced: ""
  readonly property bool glancing: glanced !== "" && glanced === dropdown
  readonly property bool launcherHere: Launcher.isOpen && Launcher.output === modelData.name
  readonly property bool launcherShown: isLauncher(dropdown)
  readonly property bool powerHere: Session.isOpen && Session.output === modelData.name
  readonly property string keyboardPanel: Panels.output === modelData.name ? Panels.name : ""

  readonly property bool covered: Niri.outputCovered(modelData.name, modelData.width, modelData.height)
  readonly property bool hovered: workspacesHover.hovered || leftHover.hovered || rightHover.hovered
  readonly property bool shown: !covered || dropdown !== "" || peek.running || hovered
  readonly property bool onScreen: hide.value < 1
  readonly property real hideOffset: -(Theme.barMarginTop + Theme.barHeight + 8) * hide.value

  onCoveredChanged: {
    if (covered)
      dropdown = "";
  }

  onHoveredChanged: {
    if (!hovered)
      peekHere();
  }

  function peekHere() {
    if (modelData.name === Niri.activeOutput)
      peek.restart();
  }

  Spring {
    id: hide
    target: root.shown ? 0 : 1
  }

  Timer {
    id: peek
    interval: Theme.barPeek
  }

  Connections {
    target: Audio
    function onPercentChanged() {
      root.peekHere();
    }
    function onMutedChanged() {
      root.peekHere();
    }
  }

  Connections {
    target: Brightness
    function onPercentChanged() {
      root.peekHere();
    }
  }

  onKeyboardPanelChanged: {
    glanced = "";
    if (keyboardPanel !== "")
      dropdown = keyboardPanel;
    else if (Panels.names.includes(dropdown))
      dropdown = "";
  }

  onPowerHereChanged: {
    if (powerHere)
      dropdown = "power";
    else if (dropdown === "power")
      dropdown = "";
  }

  function request(name) {
    glanced = "";
    dropdown = dropdown === name ? "" : name;
  }

  function glance(name) {
    glanced = name;
    dropdown = name;
  }

  function isLauncher(name) {
    return name === "launcher" || name === "clipboard";
  }

  function syncLauncher() {
    if (Launcher.isOpen && Launcher.output === modelData.name)
      dropdown = Launcher.mode;
    else if (isLauncher(dropdown))
      dropdown = "";
  }

  onLauncherHereChanged: syncLauncher()

  onDropdownChanged: {
    if (Launcher.isOpen && Launcher.output === modelData.name && !isLauncher(dropdown))
      Launcher.close();
    if (powerHere && dropdown !== "power")
      Session.close();
    if (keyboardPanel !== "" && dropdown !== keyboardPanel)
      Panels.close();
  }

  Connections {
    target: Launcher
    function onModeChanged() {
      root.syncLauncher();
    }
  }

  Connections {
    target: Islands
    function onHiddenChanged() {
      if (!Islands.panelShown(root.dropdown))
        root.dropdown = "";
    }
  }

  Connections {
    target: Displays
    function onConfirmingChanged() {
      if (Displays.confirming && root.dropdown === "user")
        root.dropdown = "";
    }
  }

  screen: modelData
  anchors {
    top: true
    left: true
    right: true
  }
  implicitHeight: Math.min(Theme.barMarginTop + Theme.barHeight + Theme.dropdownMaxHeight + Theme.toastAreaHeight, modelData.height)
  exclusionMode: ExclusionMode.Normal
  exclusiveZone: Theme.barMarginTop + Theme.barHeight
  WlrLayershell.layer: covered ? WlrLayer.Overlay : WlrLayer.Top
  WlrLayershell.keyboardFocus: dropdown !== "" && !glancing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  color: "transparent"

  BackgroundEffect.blurRegion: Region {
    regions: [workspaces, ...leftRow.children, ...rightRow.children].map(item => item.blur).filter(blur => blur).concat(toasts.blurs)
  }

  mask: Region {
    x: workspaces.x
    y: workspaces.y + root.hideOffset
    width: root.onScreen ? workspaces.width : 0
    height: workspaces.height

    Region {
      x: leftRow.x
      y: leftRow.y + root.hideOffset
      width: root.onScreen ? leftRow.width : 0
      height: leftRow.height
    }
    Region {
      x: rightRow.x
      y: rightRow.y + root.hideOffset
      width: root.onScreen ? rightRow.width : 0
      height: rightRow.height
    }
    Region {
      x: toasts.x
      y: toasts.y
      width: toasts.visible ? toasts.width : 0
      height: toasts.contentHeight
    }
  }

  Workspaces {
    id: workspaces
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: parent.top
    anchors.topMargin: Theme.barMarginTop
    opacity: 1 - hide.value
    transform: Translate {
      y: root.hideOffset
    }
    output: root.modelData.name
    host: root

    HoverHandler {
      id: workspacesHover
    }
  }

  Toasts {
    id: toasts
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: workspaces.bottom
    anchors.topMargin: Theme.barGap * 2
    visible: root.onScreen && root.modelData.name === Niri.activeOutput
  }

  Row {
    id: leftRow
    anchors.left: parent.left
    anchors.leftMargin: Theme.barMargin
    anchors.top: parent.top
    anchors.topMargin: Theme.barMarginTop
    spacing: Theme.barGap
    opacity: 1 - hide.value
    transform: Translate {
      y: root.hideOffset
    }

    HoverHandler {
      id: leftHover
    }

    UserIsland {
      host: root
    }
    BarSlot {
      shown: !Islands.hidden.includes("media")
      animate: Islands.ready

      MediaIsland {
        host: root
      }
    }
    BarSlot {
      shown: !Islands.hidden.includes("theme")
      animate: Islands.ready

      ThemeIsland {
        host: root
      }
    }
    BarSlot {
      shown: !Islands.hidden.includes("wallpapers")
      animate: Islands.ready

      WallpaperIsland {
        host: root
      }
    }
    BarSlot {
      shown: !Islands.hidden.includes("danbooru")
      animate: Islands.ready

      DanbooruIsland {
        host: root
      }
    }
    BarSlot {
      shown: !Islands.hidden.includes("weeb")
      animate: Islands.ready

      WeebIsland {
        host: root
      }
    }
    BarSlot {
      shown: !Islands.hidden.includes("weather")
      animate: Islands.ready

      WeatherIsland {
        host: root
      }
    }
    BarSlot {
      shown: !Islands.hidden.includes("tray")
      animate: Islands.ready

      TrayIsland {
        host: root
      }
    }
  }

  Row {
    id: rightRow
    anchors.right: parent.right
    anchors.rightMargin: Theme.barMargin
    anchors.top: parent.top
    anchors.topMargin: Theme.barMarginTop
    spacing: Theme.barGap
    opacity: 1 - hide.value
    transform: Translate {
      y: root.hideOffset
    }

    HoverHandler {
      id: rightHover
    }

    BarSlot {
      shown: !Islands.hidden.includes("resources")
      animate: Islands.ready

      ResourcesIsland {
        host: root
      }
    }
    BarSlot {
      shown: !Islands.hidden.includes("layout")
      animate: Islands.ready

      LayoutIsland {
        host: root
      }
    }
    BarSlot {
      shown: !Islands.hidden.includes("connectivity")
      animate: Islands.ready

      ConnectivityIsland {
        host: root
      }
    }
    BarSlot {
      shown: !Islands.hidden.includes("levels")
      animate: Islands.ready

      LevelsIsland {
        host: root
      }
    }
    BarSlot {
      shown: !Islands.hidden.includes("battery")
      animate: Islands.ready

      BatteryIsland {
        host: root
      }
    }
    BarSlot {
      shown: !Islands.hidden.includes("time")
      animate: Islands.ready

      TimeIsland {
        host: root
      }
    }
  }
}
