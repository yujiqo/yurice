# 15. The user island

The leftmost island is your avatar and your name, with the uptime sliding in on hover. It calls `SystemInfo.refresh()` once when it's created, so the uptime is known before the panel is ever opened. Its panel is where yurice keeps everything about you and your machine: a little system info, and a settings page that writes `settings.json` for you. It also holds two editors big enough that the panel widens for them, one for your avatar and one for your monitors.

## The panel

[`modules/bar/UserPanel.qml`](../../config/quickshell/modules/bar/UserPanel.qml) shows your name and `user@hostname`, then a card of facts: uptime, hostname, kernel, OS version, and on NixOS the current system generation and its date. [`services/SystemInfo.qml`](../../config/quickshell/services/SystemInfo.qml) collects them with one run of [`scripts/system-info.sh`](../../config/quickshell/scripts/system-info.sh), and the panel asks for a refresh each time it opens, so the generation is current right after a rebuild. Uptime is computed from the boot time and `Clock.date`, so it ticks without running anything.

Below that, a "Settings" row expands into [`UserSettings.qml`](../../config/quickshell/modules/bar/UserSettings.qml).

## The settings page

The settings page is long but repetitive, so it introduces one more QML feature: inline components. A `component Name: Type { … }` declaration inside a file defines a small type that only that file can use. The page defines six of them and then mostly just lists rows.

A `Group` is a section title over a card:

```qml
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
```

[`modules/bar/UserSettings.qml:36-52`](../../config/quickshell/modules/bar/UserSettings.qml#L36-L52)

A `DurationRow` is a [`StepperRow`](../../config/quickshell/components/StepperRow.qml) (an `InfoRow` with − and + buttons) bound to one setting:

```qml
  component DurationRow: StepperRow {
    property string key: ""
    readonly property int minutes: Settings[key]

    valueText: minutes > 0 ? Utility.formatDuration(minutes * 60) : "Never"
    canDecrease: minutes > 0
    canIncrease: minutes < root.minuteSteps[root.minuteSteps.length - 1]
    onDecreased: Settings.set(key, root.stepMinutes(minutes, -1))
    onIncreased: Settings.set(key, root.stepMinutes(minutes, 1))
  }
```

[`modules/bar/UserSettings.qml:54-63`](../../config/quickshell/modules/bar/UserSettings.qml#L54-L63)

`Settings[key]` reads a property by name, so one row type serves every duration. The buttons step through a fixed list (0, 1, 2, 3, 5, 10, 15, 20, 30, 45, 60, 90 and 120 minutes) instead of adding one minute at a time, since nobody wants to click 29 times to get from 1 minute to 30. Zero shows as "Never".

With those, the idle section is four lines per setting:

```qml
  Group {
    title: "Idle"

    DurationRow {
      icon: "monitor"
      label: "Screens off"
      key: "idleScreenOff"
    }
    ...
  }
```

The page has sections for the profile picture, displays, sound, idle times, box mode (Shape), transparent mode (Background), the cursor, which islands are on the bar, what the resources island shows, the clock, the weather (units and location), the dock and folders, in that order. Screen settings come first because they matter most, then how the shell looks, then the bar and the dock. Shape is a two-way choice too: "Rounded" (the default) or "Box", which makes every corner square (chapter 3). So is Background: "Solid" (the default) or "Transparent" (chapter 3). Almost every row writes through `Settings.set`. Displays has its own editor, and Sound asks PipeWire. Since `Settings` watches its file, editing `settings.json` by hand updates the page live too.

### Sound

The Sound group picks the output and input device. Each row shows the current device, and clicking it opens the list underneath. That row and its list are [`Dropdown.qml`](../../config/quickshell/components/Dropdown.qml), which indents the list behind a thin divider line so it reads as part of the row rather than more settings. The Cursor group uses it too.

The lists come from `Audio.sinks` and `Audio.sources` (chapter 7), which are computed again each time an app starts or stops playing. Each list goes through an `IdListModel` (chapter 13) keyed by the device name, so existing rows stay and keep keyboard focus. Each row is a `Collapse`: a device you plug in folds open, and one you unplug folds shut before `release()` takes its row out. The device is already gone while its row folds, so the row keeps the last title it had. A device is called by its short name, like "Speaker", with the full name below it when that's different.

Nothing here goes into `settings.json`. WirePlumber remembers the device you pick, and switches to another one while it's unplugged.

### Folders

`PathRow` is the one row that checks your input before saving. When you enter a folder for wallpapers, danbooru downloads or screenshots, it runs a tiny shell test first:

```qml
    Process {
      id: check
      command: ["sh", "-c", 'mkdir -p "$1" && test -d "$1" && test -w "$1"', "sh", Paths.expand(row.pending)]
      onExited: code => {
        if (code !== 0) {
          row.error = "Can't create or write to this folder";
          return;
        }
        ...
        Settings.set(row.key, display);
        row.confirm();
      }
    }
```

[`modules/bar/UserSettings.qml:126-138`](../../config/quickshell/modules/bar/UserSettings.qml#L126-L138)

The folder is created if needed, and the setting is only saved if it exists and is writable afterwards. The path is stored with `~` (from `Paths.display`), so `settings.json` stays portable between machines with different usernames. Clearing the field removes the key, which brings back the default.

### Dock

The Dock group is its own file, [`DockSettings.qml`](../../config/quickshell/modules/bar/DockSettings.qml). It lists the pinned apps, which you drag into order, and has a search box that adds apps.

The rows are a `ListView` over an `IdListModel` (chapter 13), so moving an app is a real `move` on the model, and the transitions slide the other rows aside. Nothing is saved while you move an app. `take` copies `Dock.pinned` into `draft`, the list shows the draft, and `place` writes it to `dockApps` with `Dock.reorder`. `cancel` just drops it.

With the mouse, you can grab a row anywhere except its remove button. The `ListView` keeps control of the row's `y`, so the row follows the pointer with a `Translate` that adds the difference between the two. When its middle crosses into another row's place, the draft changes. On release, `settle` animates the difference back to 0.

With the keyboard, you focus the handle on the left and press `Enter` to take the app. While it's taken, the handle accepts every key itself, so nothing reaches the island's navigation (chapter 12): `j`, `k` and the arrows move the app, `Enter` places it and `Esc` puts it back. The row shows these keys as its subtitle, and `smoothSubtitle` on the `MenuItem` makes that line grow and fade in and out instead of jumping. In both cases a `FrameAnimation` scrolls the panel at `Theme.dragScrollSpeed` when the row leaves the visible part, and `carrying` keeps the panel open.

Removing doesn't use a `remove` transition. The list is exactly as tall as its rows, and `ListView` skips transitions for rows outside its area, which a removed last row immediately is. Instead each row is a `Collapse`: the remove button sets `removing`, the row folds shut, and only when it's hidden does it call `Dock.unpin`. Adding works the other way round with the same spring. The model marks new rows as `entering`, which turns on `animateIn`, so a pinned app's row folds open exactly the way an unpinned one folds shut.

The search box opens a list of every app that isn't pinned yet when you click it or press `Enter` on it, and typing filters the list. It works like the launcher: the results come from `Launcher.apps()`, the text field keeps the focus, the up and down arrows or `Tab` move the selection, and `Enter` pins the selected app. `Esc` closes the list. Chapter 13 covers the dock itself.

### Weather location

The location rows in the Weather group set where you are for both the weather and the clock. The location row is a search box. Typing calls `Weather.search`, which asks open-meteo's geocoding API for up to six places, and picking one stores `{ name, latitude, longitude }` as `weatherLocation`. "Use automatic location" removes it again, and the weather service goes back to ipinfo (chapter 14). The system time zone follows the location too (chapter 14), unless `syncTimeZone` is `false` in `settings.json`.

## Idle

The idle durations aren't used by the user island at all. They're read by four `IdleMonitor`s in [`services/SessionLock.qml`](../../config/quickshell/services/SessionLock.qml):

```qml
  IdleMonitor {
    enabled: root.phase === "idle" && Settings.idleScreenOff > 0 && !Caffeine.active
    timeout: Math.max(1, Settings.idleScreenOff) * 60
    onIsIdleChanged: {
      if (isIdle)
        Qt.callLater(root.powerOffMonitors);
    }
  }
```

[`services/SessionLock.qml:357-364`](../../config/quickshell/services/SessionLock.qml#L357-L364)

`IdleMonitor` is quickshell's wrapper around Wayland's idle notification protocol: the compositor tells it when you've been inactive for `timeout` seconds. There's one monitor per setting. While unlocked, one turns the screens off and one locks. While locked, one turns the screens off again and one suspends. Each is disabled when its setting is 0 or caffeine is on, which is all caffeine really is on the shell side. The monitors only depend on settings, so changing a duration takes effect immediately with no restart. Chapter 20 covers the lock itself.

## The avatar editor

Each mode has its own profile picture (chapter 16), stored as `custom/avatars/weeb.jpg` and `normie.jpg`. The "Profile picture" section opens an editor for either one, and the panel widens from 380 to 560 pixels while it's open:

```qml
  panelWidth: AvatarEditor.active || Displays.editing ? 560 : 380
```

[`modules/bar/UserIsland.qml:15`](../../config/quickshell/modules/bar/UserIsland.qml#L15)

The editor's state lives in [`services/AvatarEditor.qml`](../../config/quickshell/services/AvatarEditor.qml): which avatar you're changing, which folder you're browsing, and which file you picked. Keeping it in a service rather than the panel means the panel can switch between its three views (main, displays, avatar) without any of them owning the state. The switch is a `TabTransition` (chapter 5) with that order, so display settings and the avatar picker slide in from the right and slide back out to the right when you leave them. The picker does the same between browsing and cropping.

The editor has two steps. [`AvatarBrowser.qml`](../../config/quickshell/modules/bar/AvatarBrowser.qml) is a small file browser that starts in `~/Pictures` and shows image thumbnails. [`AvatarCropper.qml`](../../config/quickshell/modules/bar/AvatarCropper.qml) shows the picked image with a circle over it. You drag the circle to move it, and scroll or drag its handle to resize it. The circle is stored as a center and radius in fractions of the image (0 to 1), not pixels, so it doesn't matter how big the preview is.

Saving hands those fractions to [`scripts/crop-avatar.sh`](../../config/quickshell/scripts/crop-avatar.sh), which uses ImageMagick to crop, resize to 512×512, strip metadata, and replace the old avatar through a temporary file. Then the service does two things:

```qml
      Settings.set("avatarRevision", Date.now());
      WallpaperPublish.schedule();
```

[`services/AvatarEditor.qml:66-67`](../../config/quickshell/services/AvatarEditor.qml#L66-L67)

The avatar file keeps the same path, and QML caches images by URL, so without help every `Avatar` on screen would keep showing the old picture. [`Avatar.qml`](../../config/quickshell/components/Avatar.qml) adds the revision to the URL (`weeb.jpg?v=1732…`), and a new revision makes it a new URL. Storing the revision in settings means it also survives a restart. `WallpaperPublish.schedule()` copies the new avatar to where the login screen can read it (chapter 20).

## The cursor

The Cursor group, under Displays, picks the pointer theme and size. The first row is labeled Theme and shows the current one as its subtitle. It's a `Dropdown`, like the rows in Sound, so clicking it opens the list of installed themes underneath with the current theme highlighted. [`services/Cursor.qml`](../../config/quickshell/services/Cursor.qml) finds the themes with [`scripts/cursor-themes.sh`](../../config/quickshell/scripts/cursor-themes.sh). The script looks in `~/.local/share/icons`, `~/.icons` and the `icons` folder of every `$XDG_DATA_DIRS` entry for folders that have a `cursors` subfolder, and takes each display name from `index.theme`. The size row steps through the sizes the theme really has, such as 24, 48 and 72 for KDE's Oxygen, because niri can only draw those (chapter 21). `Cursor.size` is the available size nearest to the one in `settings.json`, so switching to a theme with other sizes snaps to the closest one without changing your setting. A theme whose sizes can't be read gets 24, 32, 48, 64 and 96.

Each row shows the theme's own pointer. Qt can't load Xcursor files, so after every scan [`scripts/cursor-preview.sh`](../../config/quickshell/scripts/cursor-preview.sh) reads each theme's `left_ptr` (or `default`), picks the image closest to 48 pixels from its table of contents, and hands the raw pixels to ImageMagick. Xcursor stores premultiplied alpha, so the colors are divided by alpha before the transparent edges are trimmed. The PNGs go to `~/.cache/yurice/cursor-previews/<theme>.png` and are only redrawn when the theme folder or the cursor file is newer than the PNG. Previews of themes that are gone are deleted. [`CursorPreview.qml`](../../config/quickshell/modules/bar/CursorPreview.qml) shows the PNG through `AppIcon` and falls back to the `arrow_selector_tool` icon while it's missing. The URL carries a revision number that goes up after each run, so QML's image cache doesn't keep showing an old preview.

`setTheme` only accepts a theme from the list, and both rows go through `Settings.set` as `cursorTheme` and `cursorSize`. The service watches the result, writes the niri cursor file and dconf keys (chapter 21), and `WallpaperPublish` copies it to the login screen (chapter 17). A theme you pick and later uninstall makes the first row say "Not installed, using the system cursor".

"Add a cursor theme", at the end of the list, opens [`modules/bar/CursorBrowser.qml`](../../config/quickshell/modules/bar/CursorBrowser.qml) in place of the settings, the same way the avatar picker does. It starts in `~/Downloads` and lists folders and archives (`.tar.gz`, `.tar.xz`, `.tar.bz2`, `.tar.zst`, `.zip` and their short forms). The up, home and path row is [`FolderBar.qml`](../../config/quickshell/modules/bar/FolderBar.qml), shared with the avatar browser. Clicking an archive, or "Install from this folder", runs [`scripts/install-cursor.sh`](../../config/quickshell/scripts/install-cursor.sh). It unpacks archives into a temporary folder with `tar` or `unzip`, finds every folder up to four levels down that has a non-empty `cursors` folder, and copies each one to `~/.local/share/icons/<name>`, replacing an older copy. A pack with several variants installs all of them. Exit code 3 means no theme was found and 2 means the file couldn't be unpacked, and the header shows either as an error. On success the list is scanned again, the first new theme is selected, and the browser closes.

Themes in `~/.local/share/icons` or `~/.icons` say "Added by you" and have rename and remove buttons. Remove moves the folder to the trash with `scripts/trash.sh`. Removing the theme you're using switches back to the default first. Themes from packages, including home-manager's, can't be removed here.

Rename opens a name field under the row. Escape cancels, and `Cursor.renameProblem` rejects an empty name, one with a quote, slash or backslash, or one another theme already uses. [`scripts/rename-cursor.sh`](../../config/quickshell/scripts/rename-cursor.sh) renames the folder, since the folder name is what niri, dconf and `settings.json` use, and rewrites the first `Name=` line in `index.theme` (or adds one) so the list shows the same name. Renaming the theme you're using selects it again under the new name once the list is rescanned. Giving themes distinct names also matters because installing a theme replaces any theme with the same folder name, and many themes ship in a folder called something generic like `Linux`.

## The display editor

The "Displays" row opens an editor for your monitors: resolution, refresh rate, scale, rotation, and their arrangement, which you set by dragging monitors around a small canvas. [`services/Displays.qml`](../../config/quickshell/services/Displays.qml) holds the logic. It's the most careful code in the shell, because a wrong display setting can leave you with no usable screen.

### Draft and outputs

The service keeps two copies. `outputs` is what niri reports right now, read with `niri msg -j outputs`. `draft` is what you're editing. Every change in the editor goes into `draft`, and `dirty` is true while the two differ. Nothing touches the real monitors until you press apply.

Dragging a monitor goes through `snapIn`, which places it against an edge of another monitor, lined up with that monitor's top, bottom or center when it's close, and never overlapping. You can't create a layout with gaps or overlaps by dragging.

### Apply, then confirm

Applying turns the draft into `niri msg output` commands, one line per setting per monitor:

```qml
  function commandsFor(states) {
    const lines = [];
    const names = Object.keys(states);
    names.filter(n => states[n].enabled).forEach(n => {
      const s = states[n];
      const q = `'${n}'`;
      lines.push(`niri msg output ${q} on`);
      lines.push(`niri msg output ${q} mode ${modeText(s)}`);
      lines.push(`niri msg output ${q} scale ${s.scale}`);
      lines.push(`niri msg output ${q} transform ${s.transform}`);
      lines.push(`niri msg output ${q} position set -- ${Math.round(s.x)} ${Math.round(s.y)}`);
    });
    outputs.filter(o => o.enabled && states[o.name]?.enabled === false).forEach(o => lines.push(`niri msg output '${o.name}' off`));
    return lines.join("\n");
  }
```

[`services/Displays.qml:343-357`](../../config/quickshell/services/Displays.qml#L343-L357)

Monitors are turned on before others are turned off, so there's always at least one screen lit, and `apply` refuses a draft with no enabled monitors at all. A monitor that's already off gets no `off` command. niri turns the laptop screen off by itself while the lid is closed, and an extra `off` could keep it dark after you open the lid.

These commands change niri's live state only, not its config. Before running them, `apply` saves the current state as `snapshot`, closes the panel, and starts a 10 second countdown. [`DisplayConfirm.qml`](../../config/quickshell/modules/bar/DisplayConfirm.qml) shows a dialog on every monitor that changed, asking whether to keep the new settings. If you pick "Revert", or don't answer before the countdown ends, the snapshot is applied again. That's what makes a broken mode safe: if the screen goes black, you wait ten seconds.

### Keeping it

Only "Keep" makes the change permanent, in two places:

```qml
  function save(stored) {
    Settings.set("outputs", stored);
    kdl.setText(kdlFor(stored));
  }
```

[`services/Displays.qml:421-424`](../../config/quickshell/services/Displays.qml#L421-L424)

`kdlFor` builds an `output` block per monitor, and `save` writes them to `~/.config/yurice/custom/niri/outputs.kdl`, which niri's config includes (chapter 21). That's what applies your layout on the next login, and since it's a plain KDL file in `custom/`, you can also edit it by hand.

Both files name a monitor by its make, model and serial number, like `LG Electronics LG TV 0x01010101`, and not by its connector, like `DP-2`. A connector belongs to the port, so the same monitor can be `DP-2` today and `DP-3` after you plug it in again. `monitorId` builds the name the same way niri does, with `Unknown` for a missing part. It uses the connector only when niri knows none of the three. niri also does that to the second of two monitors with the same make, model and serial.

Layouts saved by older versions use connectors. When `parse` sees a connected monitor with such an entry, `keyedByMonitor` moves the entry to the monitor's name and both files are saved again. Entries for connectors with nothing plugged in stay until something is. `kdlFor` writes them last, because niri uses the first `output` block that matches. Live `niri msg output` commands still use the connector, since it can't change while they run.

The copy in `settings.json` is for the editor. niri reports nothing useful for a monitor that's turned off: no mode, no position. Without a saved copy, turning a monitor off and back on would lose its resolution and place. `parse` falls back to the stored values for exactly that case.

niri also doesn't say why a monitor is off. The laptop screen looks the same with the lid closed as it does when you turned it off in the editor. So `keep` saves a monitor as off only if it was on before the change and you turned it off. If it was already off, the saved value stays as it was. Otherwise, changing an external monitor with the lid closed would save the laptop screen as off, and undocking would leave you with a black screen.

After keeping or reverting, the user panel reopens on the display editor, so you can carry on where you were.

### When no screen is left

You can still turn the laptop screen off yourself and then unplug the monitor you were using. `parse` ends with a call to `updateFallback`, which covers that. If monitors are connected but none is on, it turns one on, the laptop screen (`eDP`) if there is one, and remembers its name in `fallback`. When another monitor is on again, it turns the fallback screen back off if your saved layout has it off. The fallback itself only changes niri's live state, so your saved layout stays the same. If you change a display setting while you're on the fallback screen and press keep, that screen is saved as on.

Undocking can remove several monitors within a few milliseconds, and `refresh` does nothing while an earlier read is still running. So the service reads the outputs once more after they've been stable for 400 ms.

The user island is personal in another way too: what it shows depends on which mode you're in.
