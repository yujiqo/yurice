pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  readonly property var minuteSteps: [0, 1, 2, 3, 5, 10, 15, 20, 30, 45, 60, 90, 120]
  property var shownResults: []

  Connections {
    target: Weather
    function onSearchResultsChanged() {
      if (Weather.searchResults.length > 0)
        root.shownResults = Weather.searchResults;
    }
  }

  spacing: 14

  function stepMinutes(current, direction) {
    const steps = minuteSteps;
    if (direction > 0) {
      const next = steps.find(s => s > current);
      return next ?? steps[steps.length - 1];
    }
    const lower = steps.filter(s => s < current);
    return lower.length > 0 ? lower[lower.length - 1] : steps[0];
  }

  component Group: Column {
    id: group

    property string title: ""
    default property alias rows: card.content

    width: parent.width
    spacing: 2

    SectionTitle {
      title: group.title
    }

    Card {
      id: card
    }
  }

  component DurationRow: StepperRow {
    property string key: ""
    readonly property int minutes: Settings[key]

    valueText: minutes > 0 ? Utility.formatDuration(minutes * 60) : "Never"
    canDecrease: minutes > 0
    canIncrease: minutes < root.minuteSteps[root.minuteSteps.length - 1]
    onDecreased: Settings.set(key, root.stepMinutes(minutes, -1))
    onIncreased: Settings.set(key, root.stepMinutes(minutes, 1))
  }

  component PathRow: Column {
    id: row

    property string key: ""
    property string icon: ""
    property string label: ""
    property string path: ""
    property string error: ""
    property string pending: ""
    property bool saved: false
    property string message: ""
    property bool messageIsError: false

    onErrorChanged: {
      if (error === "")
        return;
      message = error;
      messageIsError = true;
    }

    onSavedChanged: {
      if (!saved)
        return;
      message = "Saved";
      messageIsError = false;
    }

    width: parent.width
    bottomPadding: 6

    function revert() {
      field.text = Paths.display(path);
      error = "";
    }

    function confirm() {
      field.blur();
      revert();
      saved = true;
      savedTimer.restart();
    }

    function submit(text) {
      const value = text.trim();
      saved = false;
      if (value === "") {
        Settings.set(key, undefined);
        Qt.callLater(confirm);
        return;
      }
      if (!value.startsWith("/") && !value.startsWith("~")) {
        error = "Use an absolute path or one starting with ~";
        return;
      }
      pending = value;
      check.running = true;
    }

    onPathChanged: revert()
    Component.onCompleted: revert()

    Process {
      id: check
      command: ["sh", "-c", 'mkdir -p "$1" && test -d "$1" && test -w "$1"', "sh", Paths.expand(row.pending)]
      onExited: code => {
        if (code !== 0) {
          row.error = "Can't create or write to this folder";
          return;
        }
        const display = Paths.display(Paths.expand(row.pending).replace(/\/+$/, "") || "/");
        Settings.set(row.key, display);
        row.confirm();
      }
    }

    Timer {
      id: savedTimer
      interval: 2500
      onTriggered: row.saved = false
    }

    InfoRow {
      width: parent.width
      icon: row.icon
      label: row.label
      value: row.message
      valueColor: row.messageIsError ? Theme.error : Theme.primary
      valueOpacity: row.error !== "" || row.saved ? 1 : 0

      Behavior on valueOpacity {
        NumberAnimation {
          duration: Theme.animMove
          easing.type: Theme.easeInOut
        }
      }
    }

    TextField {
      id: field
      x: 8
      width: parent.width - 16
      implicitHeight: 40
      escapeLeaves: true
      hint: inputActiveFocus ? "Enter" : ""
      onAccepted: text => row.submit(text)
      onInputActiveFocusChanged: {
        if (!inputActiveFocus && !check.running)
          row.revert();
      }
    }
  }

  component SettingSwitch: SwitchRow {
    id: row

    property string key: ""

    checked: Settings[row.key]
    onToggled: Settings.set(row.key, !Settings[row.key])
  }

  component AudioDropdown: Dropdown {
    id: dropdown

    property string deviceIcon: ""
    property var devices: []
    property var current: null

    signal selected(var device)

    subtitle: current ? Audio.deviceName(current) : "None"

    IdListModel {
      id: deviceIds
      ids: dropdown.devices.map(device => device.name)
      holdLeaving: true
    }

    Repeater {
      model: deviceIds.model

      Collapse {
        id: deviceSlot

        required property string itemId
        required property bool entering
        required property bool leaving
        readonly property var device: dropdown.devices.find(device => device.name === itemId) ?? null

        width: parent?.width ?? 0
        animateIn: entering
        shown: !leaving
        onDeviceChanged: {
          if (!device)
            return;
          deviceRow.title = Audio.deviceName(device);
          deviceRow.subtitle = Audio.deviceDetail(device);
        }
        onProgressChanged: {
          if (leaving && progress === 0)
            deviceIds.release(itemId);
        }

        MenuItem {
          id: deviceRow

          width: parent.width
          icon: dropdown.deviceIcon
          active: deviceSlot.device !== null && deviceSlot.device === dropdown.current
          onClicked: {
            if (deviceSlot.device)
              dropdown.selected(deviceSlot.device);
          }
        }
      }
    }
  }

  component AvatarChoice: Rectangle {
    id: choice

    property string mode: ""
    property string label: ""
    property string path: ""
    signal clicked

    activeFocusOnTab: true
    width: 120
    height: 118
    radius: Theme.corner(Theme.menuItemRadius)
    color: choiceMouse.containsMouse ? Theme.surfaceContainerHigh : Qt.alpha(Theme.surfaceContainerHigh, 0)
    onClicked: AvatarEditor.open(choice.mode)

    Behavior on color {
      ColorAnimation {
        duration: Theme.animHover
      }
    }

    Avatar {
      id: choiceAvatar
      anchors.horizontalCenter: parent.horizontalCenter
      y: 12
      width: 68
      height: 68
      path: choice.path
      iconSize: 36
      scale: choiceMouse.pressed ? Theme.pressScale : choiceMouse.containsMouse ? Theme.hoverScale : 1

      Behavior on scale {
        NumberAnimation {
          duration: Theme.animMove
          easing.type: Theme.easeOut
          easing.overshoot: Theme.easeOvershoot
        }
      }

      Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: 24
        height: 24
        radius: Theme.corner(width / 2)
        color: Theme.primary
        border.width: 2
        border.color: Theme.surfaceContainer

        Icon {
          anchors.centerIn: parent
          text: "edit"
          color: Theme.textOnPrimary
          size: 14
        }
      }
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.top: choiceAvatar.bottom
      anchors.topMargin: 8
      text: choice.label
      color: Theme.text
      font.family: Theme.labelFont
      font.pixelSize: Theme.menuSubtitleSize
    }

    MouseArea {
      id: choiceMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: choice.clicked()
    }

    FocusRing {}
  }

  Group {
    title: "Profile picture"

    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      topPadding: 2
      bottomPadding: 2

      Item {
        width: (weebChoice.width + 12) * weebSpring.value
        height: weebChoice.height
        clip: true
        visible: weebSpring.present

        Spring {
          id: weebSpring
          target: WeebMode.hidesAvatar ? 0 : 1
          Component.onCompleted: snap()
        }

        AvatarChoice {
          id: weebChoice
          mode: "weeb"
          label: WeebMode.primaryLabel
          path: Settings.avatarPath
          opacity: weebSpring.progress
          scale: 0.85 + 0.15 * weebSpring.progress
        }
      }

      AvatarChoice {
        mode: "normie"
        label: WeebMode.secondaryLabel
        path: Settings.normieAvatarPath
      }
    }
  }

  Group {
    title: "Displays"

    MenuItem {
      x: 4
      width: parent.width - 8
      icon: "monitor"
      title: "Displays"
      subtitle: Displays.outputs.length > 0 ? Displays.outputs.filter(o => o.enabled).map(o => `${o.name} · ${o.mode.width}×${o.mode.height}`).join("  ") : "Resolution, refresh rate, scale, rotation"
      onClicked: Displays.open()

      Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: "chevron_right"
        color: Theme.textVariant
        size: Theme.menuIconSize
      }
    }
  }

  Group {
    title: "Sound"

    AudioDropdown {
      icon: "volume_up"
      title: "Output"
      emptyText: devices.length === 0 ? "No output devices found" : ""
      deviceIcon: "speaker"
      devices: Audio.sinks
      current: Audio.sink
      onSelected: device => Audio.setSink(device)
    }

    AudioDropdown {
      icon: "mic"
      title: "Input"
      emptyText: devices.length === 0 ? "No input devices found" : ""
      deviceIcon: "mic"
      devices: Audio.sources
      current: Audio.source
      onSelected: device => Audio.setSource(device)
    }
  }

  Group {
    title: "Idle"

    DurationRow {
      icon: "monitor"
      label: "Screens off"
      key: "idleScreenOff"
    }

    DurationRow {
      icon: "desktop_access_disabled"
      label: "Locked: screens off"
      key: "idleLockedScreenOff"
    }

    DurationRow {
      icon: "lock_clock"
      label: "Lock"
      key: "idleLock"
    }

    DurationRow {
      icon: "mode_standby"
      label: "Locked: suspend"
      key: "idleSuspend"
    }
  }

  Column {
    width: parent.width
    spacing: 2

    SectionTitle {
      title: "Shape"
    }

    ChoiceGroup {
      width: parent.width
      options: [
        {
          value: "rounded",
          icon: "rounded_corner",
          label: "Rounded"
        },
        {
          value: "box",
          icon: "crop_square",
          label: "Box"
        }
      ]
      current: BoxMode.active ? "box" : "rounded"
      onSelected: value => BoxMode.set(value)
    }
  }

  Column {
    width: parent.width
    spacing: 2

    SectionTitle {
      title: "Background"
    }

    ChoiceGroup {
      width: parent.width
      options: [
        {
          value: "solid",
          icon: "square",
          label: "Solid"
        },
        {
          value: "transparent",
          icon: "blur_on",
          label: "Transparent"
        }
      ]
      current: TransparentMode.active ? "transparent" : "solid"
      onSelected: value => TransparentMode.set(value)
    }
  }

  Column {
    width: parent.width
    spacing: 2

    SectionTitle {
      title: "Animations"
    }

    ChoiceGroup {
      width: parent.width
      options: [
        {
          value: "easing",
          icon: "line_curve",
          label: "Easing"
        },
        {
          value: "spring",
          icon: "airwave",
          label: "Spring"
        }
      ]
      current: Motion.preset
      onSelected: value => Motion.set(value)
    }
  }

  Group {
    id: cursorGroup

    property string renamingId: ""

    Connections {
      target: Cursor
      function onRenamed(from, to) {
        if (from === cursorGroup.renamingId)
          cursorGroup.renamingId = "";
      }
    }

    title: "Cursor"

    Dropdown {
      leading: Component {
        CursorPreview {
          themeId: Cursor.theme
        }
      }
      title: "Theme"
      subtitle: Cursor.ready && !Cursor.installed ? `${Cursor.themeName} · not installed, using the system cursor` : Cursor.themeName
      emptyText: Cursor.ready && Cursor.themes.length === 0 ? "No cursor themes found" : ""
      onOpening: Cursor.refresh()

      Repeater {
        model: Cursor.themes

        Column {
          id: themeSlot

          required property var modelData
          readonly property bool removable: Cursor.removable(modelData)
          readonly property bool editing: cursorGroup.renamingId === modelData.id

          width: parent.width

          function startRename() {
            Cursor.clearRenameError();
            cursorGroup.renamingId = modelData.id;
            nameField.text = modelData.name;
            nameField.focusInput();
          }

          function stopRename() {
            cursorGroup.renamingId = "";
            Cursor.clearRenameError();
          }

          MenuItem {
            id: themeRow

            width: parent.width
            leading: Component {
              CursorPreview {
                themeId: themeSlot.modelData.id
                highlighted: themeRow.active
              }
            }
            title: themeSlot.modelData.name
            subtitle: themeSlot.removable ? "Added by you" : ""
            active: themeSlot.modelData.id === Cursor.theme
            onClicked: Cursor.setTheme(themeSlot.modelData.id)

            IconButton {
              icon: "edit"
              visible: themeSlot.removable
              onAccent: themeRow.active
              onClicked: themeSlot.editing ? themeSlot.stopRename() : themeSlot.startRename()
            }

            IconButton {
              icon: "close"
              visible: themeSlot.removable
              onAccent: themeRow.active
              onClicked: Cursor.remove(themeSlot.modelData.id)
            }
          }

          Collapse {
            width: parent.width
            shown: themeSlot.editing
            leading: 4

            Column {
              width: parent.width
              spacing: 4
              bottomPadding: 6

              TextField {
                id: nameField
                x: 8
                width: parent.width - 16
                implicitHeight: 40
                leadingIcon: "edit"
                placeholder: "Theme name"
                hint: Cursor.renaming ? "" : "Enter"
                onAccepted: text => Cursor.rename(themeSlot.modelData.id, text)
                onKeyPressed: event => {
                  if (event.key !== Qt.Key_Escape)
                    return;
                  themeSlot.stopRename();
                  event.accepted = true;
                }
              }

              FormMessage {
                text: themeSlot.editing ? Cursor.renameError : ""
              }
            }
          }
        }
      }

      MenuItem {
        width: parent.width
        icon: "add"
        title: "Add a cursor theme"
        subtitle: "From an archive or a folder"
        onClicked: Cursor.openBrowser()
      }
    }

    StepperRow {
      icon: "straighten"
      label: "Size"
      valueText: `${Cursor.size} px`
      canDecrease: Cursor.canShrink
      canIncrease: Cursor.canGrow
      onDecreased: Cursor.setSize(-1)
      onIncreased: Cursor.setSize(1)
    }
  }

  Group {
    title: "Bar"

    Repeater {
      model: Islands.list

      SwitchRow {
        required property var modelData

        icon: modelData.icon
        label: modelData.label
        checked: Islands.enabled(modelData.id)
        onToggled: Islands.setEnabled(modelData.id, !checked)
      }
    }
  }

  Group {
    title: "Resources"

    Repeater {
      model: Resources.metrics

      SwitchRow {
        required property string modelData

        icon: Resources.icons[modelData]
        label: Resources.names[modelData]
        checked: Settings.resourcesPill.includes(modelData)
        dimmed: !Islands.enabled("resources")
        onToggled: {
          if (!dimmed)
            Resources.setInPill(modelData, !checked);
        }
      }
    }
  }

  Group {
    title: "Clock"

    SettingSwitch {
      icon: "schedule"
      label: "24-hour time"
      key: "clock24h"
    }

    SettingSwitch {
      icon: "timer"
      label: "Show seconds"
      key: "clockSeconds"
    }
  }

  Group {
    title: "Weather"

    SettingSwitch {
      icon: "thermostat"
      label: "Fahrenheit"
      key: "weatherFahrenheit"
    }

    InfoRow {
      width: parent.width
      icon: "location_on"
      label: "Location"
      value: Weather.cityIsManual ? Weather.city : Weather.city !== "" ? "Auto · " + Weather.city : "Auto"
      valueOpacity: Weather.fade
    }

    Column {
      width: parent.width
      spacing: 0
      bottomPadding: 6

      TextField {
        id: citySearch
        x: 8
        width: parent.width - 16
        implicitHeight: 40
        leadingIcon: "search"
        placeholder: "Search city"
        escapeLeaves: true
        clearable: true
        onTextChanged: searchDelay.restart()
        onAccepted: {
          searchDelay.stop();
          Weather.search(text);
        }
        Component.onDestruction: Weather.clearSearch()
      }

      Timer {
        id: searchDelay
        interval: Theme.typingSettle
        onTriggered: Weather.search(citySearch.text)
      }

      Collapse {
        width: parent.width
        shown: Weather.searchResults.length > 0 || (Weather.searching && citySearch.text.trim().length >= 2)
        leading: 6
        onVisibleChanged: {
          if (!visible)
            root.shownResults = [];
        }

        Column {
          width: parent.width
          spacing: 2

          Text {
            visible: Weather.searching && root.shownResults.length === 0
            leftPadding: 16
            topPadding: 6
            bottomPadding: 6
            text: "Searching…"
            color: Theme.textVariant
            font.family: Theme.labelFont
            font.pixelSize: Theme.menuSubtitleSize
          }

          Repeater {
            model: root.shownResults

            MenuItem {
              required property var modelData

              x: 4
              width: parent.width - 8
              icon: "location_on"
              title: modelData.name
              subtitle: modelData.region
              onClicked: {
                Settings.set("weatherLocation", {
                  name: modelData.name,
                  latitude: modelData.latitude,
                  longitude: modelData.longitude
                });
                citySearch.text = "";
                citySearch.blur();
                Weather.clearSearch();
              }
            }
          }
        }
      }

      Collapse {
        width: parent.width
        shown: Weather.manual !== null
        leading: 2

        MenuItem {
          x: 4
          width: parent.width - 8
          icon: "my_location"
          title: "Use automatic location"
          onClicked: Settings.set("weatherLocation", undefined)
        }
      }
    }
  }

  Group {
    title: "Dock"

    IdListModel {
      id: pinnedIds
      ids: Dock.pinned
    }

    ListView {
      width: parent.width
      height: contentHeight
      interactive: false
      model: pinnedIds.model

      move: Transition {
        NumberAnimation {
          properties: "y"
          duration: Theme.animMove
          easing.type: Theme.easeOut
          easing.overshoot: Theme.easeOvershoot
        }
      }
      moveDisplaced: Transition {
        NumberAnimation {
          properties: "y"
          duration: Theme.animMove
          easing.type: Theme.easeOut
          easing.overshoot: Theme.easeOvershoot
        }
      }
      displaced: Transition {
        NumberAnimation {
          properties: "y"
          duration: Theme.animMove
          easing.type: Theme.easeOut
          easing.overshoot: Theme.easeOvershoot
        }
      }

      delegate: Collapse {
        id: pinnedSlot

        required property string itemId
        required property bool entering
        required property int index
        readonly property var app: Dock.appsById[itemId] ?? null
        property bool removing: false

        width: ListView.view.width
        animateIn: entering
        shown: app !== null && !removing
        onVisibleChanged: {
          if (!visible && removing)
            Dock.unpin(itemId);
        }

        MenuItem {
          id: pinnedRow

          x: 4
          width: parent.width - 8
          title: Dock.name(pinnedSlot.app)
          leading: Component {
            AppIcon {
              size: Theme.menuIconSize + 4
              sources: Dock.iconSources(pinnedSlot.app)
              fallbackText: pinnedRow.title
            }
          }

          IconButton {
            icon: "arrow_upward"
            visible: pinnedSlot.index > 0
            onClicked: Dock.move(pinnedSlot.itemId, -1)
          }

          IconButton {
            icon: "arrow_downward"
            visible: pinnedSlot.index < Dock.pinned.length - 1
            onClicked: Dock.move(pinnedSlot.itemId, 1)
          }

          IconButton {
            icon: "close"
            onClicked: pinnedSlot.removing = true
          }
        }
      }
    }

    Column {
      width: parent.width
      spacing: 0
      bottomPadding: 6

      TextField {
        id: dockSearch
        x: 8
        width: parent.width - 16
        implicitHeight: 40
        leadingIcon: "add"
        placeholder: "Add an app to the dock"
        escapeLeaves: true
        clearable: true
        onAccepted: {
          const first = dockResults.model[0];
          if (first) {
            Dock.pin(first.id);
            dockSearch.text = "";
          }
        }
      }

      Collapse {
        width: parent.width
        shown: dockSearch.text.trim() !== ""
        leading: 6

        Column {
          width: parent.width
          spacing: 2

          Repeater {
            id: dockResults

            model: dockSearch.text.trim() === "" ? [] : Launcher.apps(dockSearch.text).filter(entry => !Dock.isPinned(entry.id)).slice(0, 5)

            MenuItem {
              id: resultRow

              required property var modelData

              x: 4
              width: parent.width - 8
              title: modelData.name
              subtitle: modelData.genericName || modelData.comment || ""
              leading: Component {
                AppIcon {
                  size: Theme.menuIconSize + 4
                  sources: [Launcher.iconFor(resultRow.modelData.icon)].filter(source => source !== "")
                  fallbackText: resultRow.title
                }
              }
              onClicked: {
                Dock.pin(modelData.id);
                dockSearch.text = "";
              }
            }
          }
        }
      }
    }
  }

  Group {
    title: "Folders"

    PathRow {
      icon: "wallpaper"
      label: "Wallpapers"
      key: "wallpaperDirectory"
      path: Settings.wallpaperDirectory
    }

    PathRow {
      icon: "download"
      label: "Danbooru downloads"
      key: "danbooruDirectory"
      path: Settings.danbooruDirectory
    }

    PathRow {
      icon: "screenshot_monitor"
      label: "Screenshots"
      key: "screenshotDirectory"
      path: Settings.screenshotDirectory
    }
  }
}
