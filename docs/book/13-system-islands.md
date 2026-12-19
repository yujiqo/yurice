# 13. System islands

With the frame done, the islands themselves are short. Most are a service from Part II, a few `Segment`s and `Reveal`s from Part I, and a panel made of building blocks. This chapter goes through the islands that watch your own machine and points out what each one adds that the others don't.

## Segments

Several islands are made of more than one part: levels has brightness and volume, connectivity has network and Bluetooth, battery has charge and power profile. Each part is a [`Segment`](../../config/quickshell/components/Segment.qml): an icon, a label that reveals when the island is expanded, its own hover pill, and its own click and wheel signals.

Islands that show a segment pick its icon, label and color in one binding, using two helpers from [`components/Utility.qml`](../../config/quickshell/components/Utility.qml). `Utility.seg(icon, label, color)` just bundles the three into an object. `Utility.pick(value, steps, fallback)` returns the result for the first threshold the value reaches:

```qml
Utility.pick(percent, [[66, "volume_up"], [33, "volume_down"]], "volume_mute")
```

That reads as "66 or more is `volume_up`, 33 or more is `volume_down`, anything else is `volume_mute`". Battery icons, Wi-Fi bars, brightness icons and battery colors are all written this way.

Between segments sits a `Divider` with `shown: root.expanded`. It's barely there while the island is a pill and opens up with the rest of the island on hover.

## Workspaces

[`modules/bar/Workspaces.qml`](../../config/quickshell/modules/bar/Workspaces.qml) draws one dot per workspace on its own monitor. The active one is wider, occupied ones are brighter, and urgent ones turn the error color.

Chapter 8 mentioned that the dots come from a `ListModel` that `sync()` keeps in step with `Niri.workspaces`, instead of a `Repeater` over the array. Here's why:

```qml
      add: Transition {
        NumberAnimation {
          properties: "opacity,scale"
          from: 0
          to: 1
          duration: Theme.animFadeIn
          easing.type: Theme.easeOut
          easing.overshoot: Theme.easeOvershoot
        }
      }
      remove: Transition {
        NumberAnimation {
          properties: "opacity,scale"
          to: 0
          duration: Theme.animRemove
          easing.type: Theme.easeIn
        }
      }
```

[`modules/bar/Workspaces.qml:186-203`](../../config/quickshell/modules/bar/Workspaces.qml#L186-L203)

A `ListView` can animate rows that are added, removed or moved, but only if it's told which ones. Replacing an array tells it nothing, so every dot would be destroyed and rebuilt. `sync()` compares by workspace id and calls `insert`, `move`, `set` and `remove` on the model, so niri creating a new empty workspace makes exactly one dot grow in. Adding and removing are mirror images, the same curves and nearly the same durations as `LiveList`, so a dot leaves the way it arrived.

The hover pill is shared. Instead of one `HoverHighlight` per dot, there's a single one that slides to whichever dot is hovered, which makes moving along the row feel continuous.

## Dock

The dock is a panel of the workspaces island, so it grows out of the bottom of the dots like the launcher does, and the dots stay where they were. It shows your pinned apps first, in the order from `dockApps` in `settings.json`, then everything else that has a window open, after a thin divider.

[`services/Dock.qml`](../../config/quickshell/services/Dock.qml) builds that list from two sources. `Settings.dockApps` holds desktop entry ids, and `Niri.windows` holds every window with its `app_id`. A window is matched to a desktop entry by id first, and then by Quickshell's `heuristicLookup`, which tries looser matches when the two ids differ:

```qml
  function entryFor(id) {
    if (!id)
      return null;
    return DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id) ?? null;
  }
```

[`services/Dock.qml:25-29`](../../config/quickshell/services/Dock.qml#L25-L29)

`group(pinnedIds, windows, lookup)` does the merging. It takes the lookup as an argument so `tests/TestDock.qml` can feed it fake entries. Windows of an app whose entry can't be found are still grouped by their `app_id`, so they show up with a letter instead of an icon rather than not at all.

Clicking an app focuses its next window, so clicking again cycles through them. An app with no windows is launched:

```qml
  function currentWindow(windows, lastFocused) {
    const focused = windows.find(w => w.is_focused);
    if (focused)
      return focused.id;
    return windows.some(w => w.id === lastFocused) ? lastFocused : null;
  }

  function activate(app) {
    const target = nextWindow(app.windows, currentWindow(app.windows, lastFocused));
    if (target) {
      lastFocused = target.id;
      Niri.focusWindow(target.id);
    } else {
      launch(app);
    }
  }
```

[`services/Dock.qml:91-106`](../../config/quickshell/services/Dock.qml#L91-L106)

This needs to know which window has focus, so `Niri` handles `WindowFocusChanged` and `WindowUrgencyChanged` and keeps `is_focused` and `is_urgent` up to date on each window. While the dock holds the keyboard, niri may not report any window as focused, so `lastFocused` remembers the window the dock picked last and cycling still moves forward. The dots under an icon come from the same data: one per window up to three, wider for the focused app, and the urgent color when a window asks for attention. Middle click opens a new window.

Hovering the workspaces opens the dock right away:

```qml
  onHoveredChanged: {
    if (hovered && host && host.dropdown === "" && Dock.apps.length > 0)
      host.glance("dock");
  }
```

[`modules/bar/Workspaces.qml:39-42`](../../config/quickshell/modules/bar/Workspaces.qml#L39-L42)

`glance` (chapter 10) opens it without keyboard focus, so whatever you were typing into keeps the keyboard. The workspaces island normally sets `hold`, because the launcher shouldn't close when the mouse wanders off. While the dock is only glanced at, `hold` is off, and the usual close timer from chapter 11 closes it when the mouse leaves. Scrolling still switches workspaces while it's open.

`Mod+Shift+D` opens the same panel through `Panels`, this time with the keyboard. [`DockPanel.qml`](../../config/quickshell/modules/bar/DockPanel.qml) then focuses the focused app's button. hjkl and the arrows move between buttons through the island's usual navigation. `Enter` focuses the app's next window and leaves the dock open, so pressing it again cycles like clicking does. `Esc` closes the dock. `Enter` on an app with no windows launches it and closes the dock, and so does `n`, which always opens a new window. `p` pins or unpins. The line under the icons names the app under the mouse or the focus. It's a `Label` with `smooth` on, so a new name fades in while the width springs to fit, and when nothing is hovered or focused the last name fades out instead of disappearing.

The dock is as wide as its icons, up to `Theme.dockMaxWidth`, and never narrower than the workspace pill, because an island's open width is the larger of its pill and its panel. The icons sit in one `Row` and never wrap. Each slot reports its `naturalWidth`, the width at full size, and when their sum is wider than `Theme.dockMaxWidth` minus the panel padding, `iconScale` drops below 1. Slot widths and heights are multiplied by it, and each button is scaled by it, so with too many apps every icon shrinks by the same amount until the row fits.

`Dock.apps` is rebuilt on every niri window event, which happens often while you resize windows. `DockPanel` doesn't hand that array to its `Repeater`. It sets `ids` on an [`IdListModel`](../../config/quickshell/components/IdListModel.qml), which keeps a `ListModel` of ids in step with the array using `insert`, `move` and `remove`, the same sync as the workspace dots. Each button looks its app up in `Dock.appsById`, so focus and hover survive a rebuild, and only real additions and removals create or destroy buttons. The settings page uses one for `Dock.pinned` too.

The dock sets `holdLeaving` on its model, so an app that goes away isn't removed right away. Its row is marked `leaving`, and each slot runs one spring for both directions:

```qml
          Spring {
            id: presence
            target: slot.leaving ? 0 : 1
            onRunningChanged: root.movingSlots += running ? 1 : -1
            onSettled: {
              if (slot.leaving)
                appIds.release(slot.itemId);
            }
            Component.onCompleted: {
              if (slot.entering)
                start();
              else
                snap();
            }
          }
```

[`modules/bar/DockPanel.qml:137-151`](../../config/quickshell/modules/bar/DockPanel.qml#L137-L151)

The slot's width is its full width times `presence`, and the icon fades and scales from `Theme.enterScale` with it. A new app grows in from zero width and a closed one shrinks back to zero before `release()` takes its row out, so adding and removing are the same motion played in opposite directions, and the neighbours glide aside instead of jumping. `IdListModel` marks rows inserted after its first sync as `entering`. Those grow in; slots that already exist when the dock opens snap to full width, so opening the dock doesn't animate every icon. The panel adds up the slot widths and hands the sum to the island as `dockSlotsWidth`, so the island's width follows the springs too. While any slot is moving, `dockResizing` turns off the island's usual width animation, which would otherwise lag behind the springs and leave the island narrower than its icons for a moment.

Pinned apps are managed in the user panel's settings, under "Dock". Typing in "Add an app to the dock" searches with the launcher's `Launcher.apps()`, and each pinned app has buttons to move it up or down and to remove it.

## Connectivity

[`ConnectivityIsland.qml`](../../config/quickshell/modules/bar/ConnectivityIsland.qml) shows a segment per active network connection (wired, Wi-Fi, or "Offline" if there's neither) and one for Bluetooth. Each opens its own panel in the same island. When NetworkManager reports that the network wants a sign-in page, the segment turns to the warning color and reads "Sign in"; when it reports no internet, it reads "No internet". A blocked Bluetooth radio reads "Blocked".

### Wi-Fi

The [Wi-Fi panel](../../config/quickshell/modules/bar/WifiPanel.qml) is the clearest example of the panel lifetime from chapter 11:

```qml
  Component.onCompleted: {
    Network.setScanning(true);
    Network.recheck();
    refreshNetworks();
    startScan();
  }
  Component.onDestruction: Network.setScanning(false)
```

[`modules/bar/WifiPanel.qml:62-68`](../../config/quickshell/modules/bar/WifiPanel.qml#L62-L68)

Scanning for networks wakes the Wi-Fi radio and costs battery, so it only runs while the list is on screen. The panel shows a spinner until the list grows or six seconds pass, whichever comes first. While a password form is open, a network is connecting, or "Join other network…" is open, `holdOrder` keeps the list in its current order: networks that vanish are still removed, but nothing is re-sorted or added, so the row you're typing into doesn't move. When the form closes, the list sorts again and the rows slide to their new places. As a form grows, `reveal` scrolls the list so the whole form stays in view. Each row is a [`WifiNetworkItem`](../../config/quickshell/modules/bar/WifiNetworkItem.qml), and the panel sets `keepOpen` while any form is open or a network is being joined, so the island doesn't close under you.

What a row asks for depends on `Network.authKind(security)`, which sorts quickshell's `WifiSecurityType` into six kinds:

| Kind          | Security types                         | What the row shows                                  |
| ------------- | -------------------------------------- | --------------------------------------------------- |
| `open`        | Open, OWE                              | connects on click                                   |
| `psk`         | WPA, WPA2 personal                     | password, checked for 8 to 63 characters or 64 hex  |
| `sae`         | WPA3 personal                          | password                                            |
| `wep`         | static WEP                             | key, checked for 5 or 13 characters, 10 or 26 hex   |
| `enterprise`  | WPA/WPA2 enterprise, dynamic WEP, LEAP | [`WifiEnterpriseForm`](../../config/quickshell/modules/bar/WifiEnterpriseForm.qml) |
| `unsupported` | WPA3 enterprise 192-bit                | an error, since it needs certificate sign-in        |

quickshell can connect to open networks and send a password with `connectWithPsk`, and that's what `psk` and `sae` use. It can't build the settings for anything else from QML, so everything else goes through `nmcli`:

```qml
  function connectWith(network, secret) {
    const kind = authKind(network.security);
    if (kind === "psk" || kind === "sae")
      network.connectWithPsk(secret);
    else
      joinNetwork({
        ssid: network.name,
        kind: kind,
        secret: secret
      });
  }
```

[`services/Network.qml:227-237`](../../config/quickshell/services/Network.qml#L227-L237)

`joinNetwork` runs [`scripts/wifi-join.sh`](../../config/quickshell/scripts/wifi-join.sh). The script adds a connection without its secret, then activates it with `nmcli connection up … passwd-file /dev/stdin`. If activation fails it deletes the half-made connection, and if it succeeds it deletes older connections for the same SSID. The password never appears on a command line, where any user could read it in `ps`. The service writes it on the script's stdin as soon as the process starts:

```qml
  Process {
    id: join

    property string ssid: ""
    property string secret: ""

    stdinEnabled: true
    onStarted: {
      write(secret + "\n");
      secret = "";
    }
    stderr: StdioCollector {
      id: joinErrors
    }
    onExited: code => {
      const ssid = join.ssid;
      join.ssid = "";
      root.joinFinished(ssid, code === 0 ? "" : root.describeJoinError(joinErrors.text));
      if (code === 0)
        root.recheck();
    }
  }
```

[`services/Network.qml:290-311`](../../config/quickshell/services/Network.qml#L290-L311)

`describeJoinError` turns `nmcli`'s stderr into a short message like "Wrong password or username", which the row shows under the form. The same script joins hidden networks from the "Join other network…" form at the bottom of the list ([`WifiHiddenForm.qml`](../../config/quickshell/modules/bar/WifiHiddenForm.qml)), with `802-11-wireless.hidden yes`.

The enterprise form covers PEAP and TTLS with a username and password, which is what eduroam and most offices use. Under Advanced it takes an anonymous identity, a CA certificate file and a server domain. With a domain and no certificate file, NetworkManager checks the server against the system's CA store. With neither, you have to turn on "Skip certificate check", because otherwise the form would quietly send your password to any access point that uses the same name.

The info button on the connected network opens [`WifiDetails.qml`](../../config/quickshell/modules/bar/WifiDetails.qml), filled from [`scripts/wifi-details.sh`](../../config/quickshell/scripts/wifi-details.sh): IP address, gateway, DNS, band, link speed, security and a "Connect automatically" switch. The switch runs `nmcli connection modify` and then reloads the details, so the value it shows always comes from NetworkManager.

Captive portals (hotels, cafés, airports) are detected by NetworkManager's connectivity check, which `Networking.connectivity` exposes. When it reports `Portal`, `Network` shows a toast, and the panel shows a "Sign in" row that opens a plain-HTTP page in the browser. The portal intercepts that page and redirects it to its login form. The check has to be turned on in NetworkManager. The NixOS module and `install.sh` set `uri` and `interval` in a `[connectivity]` section, but only where the distribution hasn't set them already (see [Troubleshooting](../TROUBLESHOOTING.md)).

### Bluetooth

The [Bluetooth panel](../../config/quickshell/modules/bar/BluetoothPanel.qml) does the same with device discovery. Pairing needs one more piece: something has to answer BlueZ when a device asks how to prove it's the device you picked. [`services/BluetoothAgent.qml`](../../config/quickshell/services/BluetoothAgent.qml) runs `bluetoothctl` as a `KeyboardDisplay` agent, which tells BlueZ that this computer can show a code and type one, so BlueZ picks the strongest method the other device supports:

```qml
  Process {
    id: proc
    command: ["bluetoothctl", "--agent", "KeyboardDisplay"]
    stdinEnabled: true
    onRunningChanged: {
      state.buffer = "";
      if (running)
        write("default-agent\n");
      else {
        state.request = null;
        if (root.users > 0)
          running = true;
      }
    }
    stdout: SplitParser {
      splitMarker: ""
      onRead: data => {
        const parsed = root.parseAgent(state.buffer + data);
        state.buffer = parsed.rest;
        for (const event of parsed.events)
          root.handle(event);
      }
    }
  }
```

[`services/BluetoothAgent.qml:153-176`](../../config/quickshell/services/BluetoothAgent.qml#L153-L176)

`bluetoothctl` prints its questions as readline prompts with no newline after them, in color, and draws them again whenever other output arrives. An empty `splitMarker` hands over raw chunks. `parseAgent` swaps color codes for a marker, finds every prompt in the text it has so far, and keeps the unmatched tail for the next chunk. `handle` ignores a prompt that's the same as the one already open. The prompts it knows:

| Prompt                                   | Request       | Typical device                    |
| ---------------------------------------- | ------------- | --------------------------------- |
| `Confirm passkey 123456 (yes/no):`       | `confirm`     | phones, computers                 |
| `Passkey: 123456`                        | `showPasskey` | keyboards, where you type the code |
| `Enter passkey (number in 0-999999):`    | `passkey`     | devices that show a code          |
| `Enter PIN code:`                        | `pin`         | older devices, often `0000`       |
| `PIN code: 0000`                         | `showPin`     | older keyboards                   |
| `Accept pairing (yes/no):`               | `authorize`   | a phone pairing with this computer |
| `Authorize service <uuid> (yes/no):`     | `service`     | a device that isn't trusted yet   |
| `Request canceled`                       | clears it     |                                   |

The open request is `BluetoothAgent.request`, and [`BluetoothPairingCard.qml`](../../config/quickshell/modules/bar/BluetoothPairingCard.qml) draws it at the top of the panel: the code to compare with Pair and Cancel, the code to type (digits light up as the keyboard reports them), or a field for a PIN. It answers with `accept()`, `reject()` or `submit(text)`. While you're pairing a device from the list, the panel accepts its service requests on its own, then marks the device trusted so it can reconnect later without asking.

The agent is reference counted with `acquire()` and `release()`, so it only runs while a Bluetooth panel is open, and it's restarted if it dies while still needed. Closing the panel rejects any open request. "Visible as …" at the bottom of the list makes the computer discoverable, so a phone can start pairing, and it turns off again when the panel closes.

If the adapter is blocked, [`services/Rfkill.qml`](../../config/quickshell/services/Rfkill.qml) reads `rfkill -J` to tell a soft block (airplane mode, which the panel offers to undo with `rfkill unblock bluetooth`) from a hardware switch, which it can only explain. A row that tried to connect and fell back to disconnected says "Couldn't connect" instead of going quiet.

## Levels

[`LevelsIsland.qml`](../../config/quickshell/modules/bar/LevelsIsland.qml) has a brightness segment (on machines with a backlight) and a volume segment. Scrolling over a segment changes it in steps of 5%, and right-clicking volume mutes. Chapter 11 showed how it flashes its panel when a level changes from somewhere else.

Its panel is the smallest in yurice, one row with a mute button, a slider and a percentage, used for both levels:

```qml
  Slider {
    ...
    accent: root.accent
    glide: true
    value: root.value
    onMoved: v => root.isVolume ? Audio.setVolume(v) : Brightness.set(v)
  }
```

[`modules/bar/LevelsPanel.qml:29-39`](../../config/quickshell/modules/bar/LevelsPanel.qml#L29-L39)

`value` comes from the service and `onMoved` goes back to it, the one-source-of-truth loop from chapters 6 and 7.

The volume segment also notices wired headphones. [`Audio.wiredHeadphones`](../../config/quickshell/services/Audio.qml) checks the default sink's PipeWire properties for an ALSA device whose icon or name says headphones, and the island swaps the speaker icon for a headphones one.

## Battery

The battery island is only on the bar if `Battery.available`, so desktops never see it. It shows the charge, a coffee cup while caffeine is on, and the power profile when expanded. Right-clicking cycles through power profiles without opening anything:

```qml
  function cycleProfile(step) {
    const i = profiles.indexOf(PowerProfiles.profile);
    PowerProfiles.profile = profiles[(i + step + profiles.length) % profiles.length];
  }
```

[`modules/bar/BatteryIsland.qml:24-27`](../../config/quickshell/modules/bar/BatteryIsland.qml#L24-L27)

`PowerProfiles` comes straight from quickshell's UPower module, and `profiles` only includes performance on machines that support it. Chapter 6 read the battery panel in full.

The charge isn't a font icon. Material Symbols only has battery icons in a few steps, and the bolt in the charging ones is too small to notice at 20 pixels. [`BatteryGlyph`](../../config/quickshell/components/BatteryGlyph.qml) draws the battery from `Rectangle`s instead, copying the shape of Material Symbols Sharp's `battery_android_*` icons so it sits next to them without looking foreign. Those icons have a 15 by 9 body with a 1.5 pixel frame and a 1 by 4 cap one pixel to the right, all square-cornered, on a 20 pixel grid. The glyph scales that to whole pixels: an 18 by 11 body, a 2 pixel frame (the stroke Material uses at 24 pixels) and a 2 by 5 cap. As in the font, the charge is a solid block joined to the frame, so the empty part reads as a hole on the right:

```qml
    Rectangle {
      x: Theme.batteryBorder
      y: Theme.batteryBorder
      width: Math.round(root.innerWidth * root.level)
      height: parent.height - Theme.batteryBorder * 2
      color: root.color
```

[`components/BatteryGlyph.qml:32-37`](../../config/quickshell/components/BatteryGlyph.qml#L32-L37)

While plugged in, a filled `bolt` icon fades in over the middle of the body, drawn twice: a larger copy in `Theme.surface` underneath cuts an outline around the `Theme.text` bolt on top, so it reads over both the charge and the hole. The whole glyph is one color, like a font icon, taken from `Battery.glyphColor`: `Theme.charging` while plugged in, `Theme.bad` on battery at `Theme.batteryLow` (20) percent or less, and `Theme.text` otherwise. The percentage sits to the left of it. The battery panel's header keeps the Material icon and uses `Battery.color`, which picks between the same green and red but falls back to `Theme.good` instead of the text color.

## System resources

[`ResourcesIsland.qml`](../../config/quickshell/modules/bar/ResourcesIsland.qml) shows the numbers from `Resources` (chapter 7): CPU, GPU, RAM, swap, disk and fan, whichever `resourcesPill` in the settings asks for. By default that's CPU and GPU. `Resources.pill` keeps them in that fixed order and drops the ones the machine doesn't have. A `Repeater` makes a segment with a value for every metric, wrapped in a `Reveal` with `shown: Resources.pill.includes(modelData)`. The segments are never destroyed, so turning one on or off in the settings slides it in or out instead of popping. The gap in front of a segment only exists when an earlier metric is shown, and it animates too, so the first visible segment never starts with a gap. On hover the segments reveal their names (`CPU`, `GPU`), like the other islands.

The values change every 2 seconds, and jumping from 9 to 12 percent looks twitchy. So each segment doesn't show the number itself: a `Spring` (chapter 5) follows it, and the label shows the spring's rounded value, so the number counts up or down to the new one. When it gains or loses a digit, the width follows a second spring instead of snapping, and the island grows or shrinks smoothly:

```qml
        Item {
          anchors.verticalCenter: parent.verticalCenter
          implicitWidth: valueWidth.value
          implicitHeight: value.implicitHeight
          clip: valueWidth.running

          Label {
            id: value
            text: metric.current < 0 ? "–" : Math.round(counter.value) + (metric.isFan ? "" : "%")
          }

          Spring {
            id: valueWidth
            target: value.implicitWidth
            Component.onCompleted: snap()
          }
        }
```

[`modules/bar/ResourcesIsland.qml:75-91`](../../config/quickshell/modules/bar/ResourcesIsland.qml#L75-L91)

`Label` has a `smooth` mode that springs its width too, but it also fades the text in on every change, and a counting number changes on every frame.

Each icon is `Theme.resources`, and `Resources.colorOf` turns it `Theme.warn` or `Theme.bad` when the value passes one of the two limits in `Theme.resourceLimits`, for example 80 and 95 percent for CPU. On a machine with two GPUs, the GPU segment follows the discrete one while it's awake and falls back to the integrated one when it sleeps.

Clicking the island opens [`ResourcesPanel.qml`](../../config/quickshell/modules/bar/ResourcesPanel.qml), a stack of `Card`s with an `InfoRow` per metric. CPU, each GPU, RAM and swap get a `Sparkline` (chapter 6) of the last 2 minutes, and disk gets a `Meter`. A sleeping GPU says "Off" and hides its graph. Under the CPU graph is one thin bar per thread, `Resources.cores` in a `Repeater`, each in the same warning colors as the total. Swap only appears when the machine has swap, and fans only when a driver reports them.

## Keyboard layout

[`LayoutIsland.qml`](../../config/quickshell/modules/bar/LayoutIsland.qml) shows the current layout from `Niri` (chapter 8). It's only on the bar when niri reports more than one layout, since there's nothing to show or switch with one. The pill is a `keyboard` segment with the short name (`EN`) always visible, and on hover a `Reveal` adds the full name (`English (US)`). Right-clicking switches to the next layout, the same pattern as the battery island:

```qml
  onClicked: mouse => mouse.button === Qt.RightButton ? Niri.switchLayout("Next") : request("layout")
```

[`modules/bar/LayoutIsland.qml:16`](../../config/quickshell/modules/bar/LayoutIsland.qml#L16)

The island doesn't change its own text after a switch. niri switches, sends `KeyboardLayoutSwitched`, and `Niri.layoutIndex` updates the pill, the panel and the toast together.

Clicking the island or pressing `Mod+Shift+Y` opens [`LayoutPanel.qml`](../../config/quickshell/modules/bar/LayoutPanel.qml). It's a `MenuItem` per layout with the short name as its leading item, and the current one is active. Picking a row asks niri for that layout by index:

```qml
        title: modelData
        active: index === Niri.layoutIndex
        onClicked: Niri.switchLayout({
          Index: index
        })
```

[`modules/bar/LayoutPanel.qml:38-42`](../../config/quickshell/modules/bar/LayoutPanel.qml#L38-L42)

Below the list, an `InfoRow` shows whether Caps Lock is on, from the same `CapsLock` service the lock screen uses. niri doesn't report Caps Lock, so the service reads the keyboard LED every 150 ms.

The bind isn't `Mod+Shift+Space`, even though `Mod+Space` is the usual layout switch. With the xkb option `grp:win_space_toggle`, Shift+Win+Space switches the layout too, so the panel would open on the next layout every time.

## Tray

Apps that keep running without a window, like Steam, Telegram or blueman, publish a StatusNotifierItem over D-Bus. Quickshell's `Quickshell.Services.SystemTray` module registers itself as the watcher that collects them, and [`services/Tray.qml`](../../config/quickshell/services/Tray.qml) turns its model into a plain array:

```qml
  readonly property var items: (SystemTray.items.values ?? []).filter(item => item).sort((a, b) => Number(needsAttention(b)) - Number(needsAttention(a)))
```

[`services/Tray.qml:10`](../../config/quickshell/services/Tray.qml#L10)

Every item is shown, including the ones an app marks as passive. Items that ask for attention go first. Because the sort reads each item's `status` inside the binding, the order updates when an app changes its status, not only when it registers or leaves. `Islands.shown("tray")` returns `Tray.available`, so the island only exists while the list isn't empty.

Tray icons come in several shapes. Most are `image://icon/name` URLs that Quickshell resolves through the icon theme, or `image://qsimage/…` for apps that send raw pixels. Some apps add `?path=/some/dir` to point at icons that aren't in any theme, which the icon provider doesn't follow. `iconSources` returns a list of candidates instead of one URL:

```qml
  function iconSources(icon) {
    if (!icon)
      return [];
    const split = icon.indexOf("?path=");
    if (split >= 0) {
      const directory = decodeURIComponent(icon.slice(split + 6));
      const requested = icon.slice(0, split);
      const iconName = requested.slice(requested.lastIndexOf("/") + 1);
      return [Paths.fileUrl(`${directory}/${iconName}.png`), Paths.fileUrl(`${directory}/${iconName}.svg`), Quickshell.iconPath(iconName, true), icon].filter(source => source !== "");
    }
    if (icon.startsWith("/"))
      return [Paths.fileUrl(icon)];
    if (icon.includes("://"))
      return [icon];
    return [Quickshell.iconPath(icon, true)].filter(source => source !== "");
  }
```

[`services/Tray.qml:23-38`](../../config/quickshell/services/Tray.qml#L23-L38)

[`components/AppIcon.qml`](../../config/quickshell/components/AppIcon.qml) takes that list and tries each source in turn, moving on when the `Image` reports an error. If all of them fail it shows the first letter of the app's name, or a Material icon when `fallbackIcon` is set, which the cursor previews use (chapter 15).

[`TrayIsland.qml`](../../config/quickshell/modules/bar/TrayIsland.qml) has two `Reveal`s that swap on hover: the compact one is an `apps` icon and the number of items, and the expanded one is a row of icons. Left click calls `activate()`, middle click `secondaryActivate()`, the wheel `scroll()`, and right click opens the island's panel with that item selected. Items that set `onlyMenu` open the menu on left click too.

The menus are drawn by yurice instead of the app. [`TrayPanel.qml`](../../config/quickshell/modules/bar/TrayPanel.qml) feeds the selected item's `menu` to a `QsMenuOpener`, whose `children` are `QsMenuEntry` objects with text, an icon, a check state and possibly a submenu. Each entry becomes a `MenuItem`, so the menu gets the theme and the panel keyboard navigation from chapter 12 for free. Entering a submenu pushes the entry onto a stack:

```qml
  function enter(entry) {
    if (entry.hasChildren) {
      refocus = keyboardDriven();
      stack = stack.concat([entry]);
      return;
    }
    entry.triggered();
    island.dismissed();
  }
```

[`modules/bar/TrayPanel.qml:37-45`](../../config/quickshell/modules/bar/TrayPanel.qml#L37-L45)

The back button and `Backspace` pop it again, and a `TabTransition` slides between levels. With no item selected, which is what `Mod+Shift+T` opens, the panel lists the apps instead, and picking one shows its menu.

DBusMenu loads a menu's entries only while something holds it open, and an app may drop a submenu's entries once its parent is closed. So every level on the stack keeps its own opener alive through an `Instantiator`, and only the shown level feeds the list:

```qml
  Instantiator {
    model: root.item?.menu ? [root.item.menu].concat(root.stack) : []

    QsMenuOpener {
      required property var modelData

      menu: modelData
    }
  }
```

[`modules/bar/TrayPanel.qml:89-97`](../../config/quickshell/modules/bar/TrayPanel.qml#L89-L97)

Only one program can be the StatusNotifier watcher. If another bar or tray daemon is running, it gets the items and this island stays empty.

## Time and calendar

The clock island shows the time, and the date on hover (chapter 5's `Reveal` example). The time format comes from `Clock.timeFormat`, which is copied from `Settings` in the middle of a fade (chapter 7), so switching to 12-hour time fades the old text out and the new one in.

The [calendar panel](../../config/quickshell/modules/bar/CalendarPanel.qml) builds its grid from three numbers:

```qml
  readonly property int offset: (new Date(shownYear, shownMonth, 1).getDay() + 6) % 7
  readonly property int daysInMonth: new Date(shownYear, shownMonth + 1, 0).getDate()
  readonly property int cellCount: Math.ceil((offset + daysInMonth) / 7) * 7
```

[`modules/bar/CalendarPanel.qml:16-18`](../../config/quickshell/modules/bar/CalendarPanel.qml#L16-L18)

JavaScript's `getDay()` counts from Sunday, and `+ 6) % 7` turns it into Monday first. Day 0 of the next month is the last day of this one, which is a standard trick for getting the month's length. A `Repeater` then makes `cellCount` cells, and each cell works out its own date from its index, so days from the previous and next months fill the edges.

Scrolling changes the month. `year` and `month` are where you are going and `shownYear` and `shownMonth` are what the grid draws, kept apart by a `TabTransition` (chapter 5) keyed on `"year-month"`. The old month slides out before the new one slides in. Moving by a month slides sideways, and moving by a year or more sets `vertical` and slides up or down, so you can tell which kind of jump just happened.

## Media

The media island is three small bars that bounce while something plays ([`EqualizerBars`](../../config/quickshell/components/EqualizerBars.qml), also used on the lock screen), plus the artist and title on hover. It only appears when [`Media.active`](../../config/quickshell/services/Media.qml) has a player.

The [media panel](../../config/quickshell/modules/bar/MediaPanel.qml) is the biggest in this chapter, mostly because of the record. It has two `Disc`s and swaps them when the track changes: the old one grows and fades out, and the new one, with the new cover already loaded, pops in after a short pause. The swap waits until the new art is ready or two seconds have passed, which is the same reasoning as the two covers inside `Disc` from chapter 4, one level up.

The disc spins while music plays, speeding up and slowing down smoothly instead of starting and stopping. You can also grab it and turn it to seek, 30 seconds per full turn:

```qml
      onPositionChanged: event => {
        if (!root.scrubbing)
          return;
        const a = angleAt(event.x, event.y);
        let delta = a - lastAngle;
        if (delta > 180)
          delta -= 360;
        else if (delta < -180)
          delta += 360;
        lastAngle = a;
        root.scrubTurns += delta / 360;
        root.front.angle = (root.front.angle + delta) % 360;
      }
```

[`modules/bar/MediaPanel.qml:289-301`](../../config/quickshell/modules/bar/MediaPanel.qml#L289-L301)

The angle is measured from the disc's center. The `±360` correction handles the jump where `atan2` wraps from 180° to -180°, so turning past that point doesn't look like a full turn backwards. The seek happens on release, and while you scrub the panel sets `keepOpen`.

One more detail: MPRIS players don't send position updates while playing, so the panel asks for the position every 500 ms. After a seek, it ignores reported positions that are still far from the target for up to six seconds, because some players keep reporting the old position for a moment and the progress bar would jump back.

When more than one player is running, a row of chips at the bottom lets you pick which one the island follows.

These islands all watch the machine you're sitting at. The next ones reach out to the internet.
