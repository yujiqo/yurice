# 10. The bar

Part III builds the thing you look at most. This chapter covers the bar as a whole: the window it lives in, how the islands are laid out, how some of them come and go, and how the bar gets out of the way. The next chapter opens up a single island.

## One bar per screen

From chapter 2 you know `shell.qml` makes a `Bar` for every monitor with `Variants`. [`modules/bar/Bar.qml`](../../config/quickshell/modules/bar/Bar.qml) is a `PanelWindow` that receives its screen as `modelData`:

```qml
PanelWindow {
  id: root

  required property ShellScreen modelData
  property string dropdown: ""
  ...
```

[`modules/bar/Bar.qml:9-13`](../../config/quickshell/modules/bar/Bar.qml#L9-L13)

`dropdown` is the most important property in the bar. It holds the name of the panel that's open on this screen, or `""` when none is. Every island reads it to decide whether it's the one that should be open. Chapter 9 showed how keybinds set it through `Panels`. Clicks set it through `request`:

```qml
  function request(name) {
    glanced = "";
    dropdown = dropdown === name ? "" : name;
  }

  function glance(name) {
    glanced = name;
    dropdown = name;
  }
```

[`modules/bar/Bar.qml:84-92`](../../config/quickshell/modules/bar/Bar.qml#L84-L92)

Clicking an island asks for its panel, and clicking it again closes it. Since there's only one `dropdown` per bar, opening one panel closes any other on the same screen for free.

`glance` opens a panel without taking the keyboard. Only the dock uses it, when you hover the workspaces. `glancing` is true while `dropdown` is still the glanced panel, and the layer shell asks for keyboard focus only when it's false. A click or a keybind clears `glanced`, so the same panel opened on purpose does get the keyboard.

## A tall, mostly empty window

Here's the window's shape:

```qml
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
  WlrLayershell.keyboardFocus: dropdown !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  color: "transparent"
```

[`modules/bar/Bar.qml:139-150`](../../config/quickshell/modules/bar/Bar.qml#L139-L150)

The bar itself is 30 pixels high plus a 10 pixel margin, and that's all `exclusiveZone` reserves, so tiled windows start just below it. The window is much taller, though: room for the bar, a panel up to 520 pixels high (`dropdownMaxHeight`), and 420 pixels of toasts below it, all inside a transparent surface.

The reason is that panels grow out of the islands. If the window were only as tall as the bar, every panel opening would have to resize a Wayland surface in step with an animation, and that never looks smooth. With a fixed tall window, a panel is just an item getting taller inside it.

A transparent window still catches clicks, though. Without help, the empty area under the bar would swallow every click meant for the windows below. That's what the mask is for.

## The input mask

```qml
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
```

[`modules/bar/Bar.qml:156-180`](../../config/quickshell/modules/bar/Bar.qml#L156-L180)

A `Region` tells the compositor which parts of the window accept input. Everything else passes straight through to whatever is underneath. The region here is the union of the three groups of islands and the visible toasts, or nothing while the bar is hidden (see "Getting out of the way" below). Since the regions follow the groups' sizes, and an island grows into its panel, an open panel is clickable automatically and the mask shrinks again when it closes.

`Region` also has an `item` property that follows an item by itself, but it doesn't work here. It places the region where the item ends up after its transforms, and the groups slide with a `Translate` when the bar hides. Quickshell only rebuilds the region when the item's position or size changes, not when a transform does. So when the bar slid back in after a fullscreen window, the region stayed where the bar was on the first frame, above the screen, and the bar only took clicks again once an island changed width. Adding `hideOffset` to `y` by hand makes the region move with every frame of the slide.

## The blur region

In transparent mode (chapter 3) the islands are see-through, and niri blurs whatever is behind them. The shell only tells it where, with a second region:

```qml
  BackgroundEffect.blurRegion: Region {
    regions: [workspaces, ...leftRow.children, ...rightRow.children].map(item => item.blur).filter(blur => blur).concat(toasts.blurs)
  }
```

[`modules/bar/Bar.qml:152-154`](../../config/quickshell/modules/bar/Bar.qml#L152-L154)

This one can't use the three groups like the mask does, because the gaps between the islands would be blurred too. So every `Island` has its own `blur` region, `BarSlot` passes on the one of the island inside it, and `Toasts` keeps a list with one per toast.

Those are [`components/BlurRegion.qml`](../../config/quickshell/components/BlurRegion.qml), a `Region` that follows its `target`. `Utility.areaIn` goes from the item up through all its parents and adds up their positions and scales. Because that happens in a binding, it runs again when any of them changes, which `item` doesn't do. A `Translate` can't be read that way, so the bar's `hideOffset` comes in as `offsetY`. An item that's less than half visible gets no blur, because blur can't fade. The region is 1 pixel smaller than the item on each side (`Theme.blurInset`). Without that, the bright blurred background showed through the soft edge of rounded corners as a thin light line.

By default niri would blur only the wallpaper, even with a window under the panel. A layer rule in `rules.kdl` turns that off (chapter 21), so you see the windows behind it too. It costs more, because niri has to blur again when something behind the bar changes.

The display prompt, the wallpaper picker and the crop editor use a `BlurRegion` too. The last two cover the whole screen, so their `inset` is 0.

## Three groups

The bar has three groups of islands. The workspaces sit in the center, anchored to the top. The left `Row` holds the user island, media, theme, wallpapers, danbooru, mode, weather and the tray. The right `Row` holds system resources, the keyboard layout, connectivity, levels (volume and brightness), battery and the clock.

```qml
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
    ...
```

[`modules/bar/Bar.qml:207-233`](../../config/quickshell/modules/bar/Bar.qml#L207-L233)

Every island gets `host: root`. That's how an island reaches the bar's `dropdown` and `request`, and it's the only thing an island knows about the bar.

The center island is a little unusual. [`Workspaces.qml`](../../config/quickshell/modules/bar/Workspaces.qml) shows the workspace dots, and it also owns the panels that don't belong to any other island: the launcher, the clipboard, the power menu, the cheatsheet, the screenshot panel and the dock. They all drop down from the middle of the screen.

## Islands that come and go

Most islands can be hidden, either by you in the settings or by the current mode (chapter 16). Some also hide themselves: the media island only shows while a player is running, the tray island only while an app is in the tray, the battery island only on machines with a battery, and the keyboard layout island only when there's more than one layout to switch between. One service answers the question "should this island be on the bar?" for all of them.

[`services/Islands.qml`](../../config/quickshell/services/Islands.qml) starts with a plain list:

```qml
  readonly property var list: [
    {
      id: "media",
      icon: "music_note",
      label: "Media",
      panels: ["media"]
    },
    ...
    {
      id: "connectivity",
      icon: "wifi",
      label: "Wi-Fi and Bluetooth",
      panels: ["wifi", "bluetooth"]
    },
    ...
  ]
```

[`services/Islands.qml:9-88`](../../config/quickshell/services/Islands.qml#L9-L88)

That list drives the settings page and the mode panel, so a new island added here shows up in both. Then each island is checked in one function:

```qml
  function shown(id) {
    if (!enabled(id))
      return false;
    if (WeebMode.hidesIsland(id))
      return false;
    if (id === "media")
      return Media.active !== null;
    if (id === "battery")
      return Battery.available;
    if (id === "tray")
      return Tray.available;
    if (id === "layout")
      return Niri.layoutNames.length > 1;
    return true;
  }
```

[`services/Islands.qml:97-111`](../../config/quickshell/services/Islands.qml#L97-L111)

The bar only ever reads `Islands.hidden`, the list of ids that fail that check. Note that the user and workspaces islands aren't in the list at all, so they can't be hidden.

`panels` maps each island to the panels it owns. That's what lets `Panels.open` refuse `Mod+N` when the connectivity island is hidden (chapter 9), and the bar closes an open panel the moment its island disappears:

```qml
  Connections {
    target: Islands
    function onHiddenChanged() {
      if (!Islands.panelShown(root.dropdown))
        root.dropdown = "";
    }
  }
```

[`modules/bar/Bar.qml:123-129`](../../config/quickshell/modules/bar/Bar.qml#L123-L129)

### BarSlot

When an island appears or disappears, its neighbours shouldn't jump. [`components/BarSlot.qml`](../../config/quickshell/components/BarSlot.qml) is a `Reveal` made for whole islands:

```qml
Item {
  id: root

  property bool shown: true
  property bool animate: true
  default property alias content: holder.data
  readonly property real progress: spring.progress
  readonly property var blur: holder.children[0]?.blur ?? null

  implicitWidth: (holder.width + Theme.barGap) * spring.value - Theme.barGap
  implicitHeight: holder.height
  visible: spring.value > 0.001

  onShownChanged: {
    if (animate)
      spring.target = shown ? 1 : 0;
    else
      spring.jump(shown ? 1 : 0);
  }

  Spring {
    id: spring
    Component.onCompleted: jump(root.shown ? 1 : 0)
  }

  Item {
    id: holder
    width: childrenRect.width
    height: childrenRect.height
    opacity: root.progress
    scale: 0.8 + 0.2 * root.progress
  }
}
```

The width includes the gap after the island, so a hidden slot takes up exactly zero space in the `Row`: the `- Theme.barGap` cancels out the row's own spacing. The island fades and grows from 80% while its neighbours slide over.

`animate` is there because of a bug. The mode is read from a file, and for a moment after startup `WeebMode` still has its defaults. Without `animate: Islands.ready`, reloading the shell in the second mode made islands visibly animate away on every start ("fix danbooru island dissapear after reloading shell in normie mode"). Until the state is loaded, slots jump instead of animating.

## Getting out of the way

When a window covers the whole screen, the bar hides. Chapter 5 showed the spring, and the rest is in the groups: each one has `opacity: 1 - hide.value` and a `Translate` by `hideOffset`, so all three slide up and fade together. An open panel also closes when the bar starts hiding:

```qml
  onCoveredChanged: {
    if (covered)
      dropdown = "";
  }
```

[`modules/bar/Bar.qml:27-30`](../../config/quickshell/modules/bar/Bar.qml#L27-L30)

Note what doesn't change: the exclusive zone. Tiled windows keep their space at the top, so the screen doesn't reflow every time a window goes full size and back. The bar only hides from windows that already cover that space, like fullscreen video.

Hidden doesn't mean gone. The bar comes back over a fullscreen window while a panel is open, for 2 seconds (`Theme.barPeek`) after the volume, mute or brightness changes, and while the pointer is over it:

```qml
  readonly property bool hovered: workspacesHover.hovered || leftHover.hovered || rightHover.hovered
  readonly property bool shown: !covered || dropdown !== "" || peek.running || hovered
  readonly property bool onScreen: hide.value < 1
  ...
  function peekHere() {
    if (modelData.name === Niri.activeOutput)
      peek.restart();
  }
```

[`modules/bar/Bar.qml:22-40`](../../config/quickshell/modules/bar/Bar.qml#L22-L40)

`peek` is a `Timer`, and `Connections` on `Audio` and `Brightness` call `peekHere()` when their values change, so the media keys and the panel sliders both bring the bar up. Only the bar on the focused monitor peeks. Leaving the bar with the pointer restarts the timer, so it doesn't vanish the moment you move away.

Niri draws fullscreen windows above the `Top` layer, so sliding the bar back in isn't enough on its own. While a window covers the screen, the bar sits on the `Overlay` layer (the `WlrLayershell.layer` line shown earlier). It stays there even when fully hidden, and `onScreen` empties the input mask and hides the toasts instead, so clicks go to the fullscreen window and notifications stay out of the way. Dropping back to `Top` once hidden doesn't work: under a fullscreen window the surface gets no frame callbacks, so Qt stops drawing it, and the next peek would run its whole animation before a frame reached the screen.

## Keeping the bar honest

Since there's one `dropdown` per screen, the bar is also where it's kept in step with everything else that can open a panel: `Panels` for keybinds, `Launcher` for the launcher and clipboard, `Session` for the power menu, and `Displays`, which closes the user panel while it asks you to confirm a new display layout. Each of those is a short handler near the top of `Bar.qml`. Chapter 9 walked through the `Panels` one, and the others follow the same shape.

The bar is now a row of islands that can appear, disappear and hide. Next, what happens inside one when you click it.
