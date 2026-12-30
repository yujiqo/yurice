# 3. The theme

Open any file in `modules/` and you won't find a single color like `"#80d5cb"`, and almost no raw sizes. You'll find `Theme.primary`, `Theme.panelRadius`, `Theme.animHover` instead. They all come from [`theme/Theme.qml`](../../config/quickshell/theme/Theme.qml).

This chapter builds that file. It's the first singleton in the book, and it's the reason a new wallpaper can recolor the whole shell without restarting anything.

## The problem

Say the volume slider is teal. You write `color: "#80d5cb"`. Then the brightness slider wants the same teal, and so does the wifi icon. A week later you change the wallpaper and want everything purple, and now you're grepping for a hex code.

Two things went wrong. The decision "accents are teal" is written down in many places when it should exist once. And it shouldn't be your decision at all, because the wallpaper should make it.

## Step 1: a singleton of tokens

Simplified:

```qml
pragma Singleton
import Quickshell

Singleton {
  readonly property color primary: "#80d5cb"
  readonly property int panelRadius: 22
}
```

With this saved as `theme/Theme.qml`, any file that does `import qs.theme` can say `color: Theme.primary`. Change it once and everything follows. That's what a token is: a named design decision.

yurice's tokens fall into groups, marked by the only comments in the codebase:

```qml
  // --- Metrics ---
  readonly property int barHeight: 30
  readonly property int barMarginTop: 10
  ...
  readonly property int panelWidth: 360
  readonly property int panelRadius: 22
  ...
  // --- Fonts ---
  readonly property string iconFont: "Material Symbols Sharp"
  readonly property int iconSize: 20
  readonly property string labelFont: "Agave Nerd Font"
  readonly property int labelSize: 18

  // --- Animation ---
  readonly property int animPress: 100
  readonly property int animHover: 120
  ...
  readonly property real animSlowdown: 1.7
  readonly property real springStiffness: bouncy ? bouncyStiffness : 800
  readonly property real springDamping: bouncy ? bouncyDamping : 1.0
  readonly property real bouncyStiffness: 600
  readonly property real bouncyDamping: 0.7
```

[`theme/Theme.qml:313-442`](../../config/quickshell/theme/Theme.qml#L313-L442)

The animation durations are tokens too, which is how motion stays consistent: every hover takes `animHover` milliseconds and every press takes `animPress`. Curves and scales are tokens as well: `easeOut`, `easeIn`, `easeInOut` and `easePop` are the only easing curves in the shell, a pressed button shrinks to `pressScale` (or `pressScaleLarge` for whole islands and toasts), a hovered tile grows to `hoverScale`, and things that appear start at `enterScale`. Chapter 5 explains `animSlowdown`, the spring values, and which animation to use where.

Corner radii can be switched off. Box mode, a choice under Shape on the user island's settings page (chapter 15), makes every corner square, so the whole shell is plain rectangles. `Theme` has a `boxy` flag, a `roundness` that goes from 1 to 0 when it turns on, and one function that scales a radius by it:

```qml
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
```

[`theme/Theme.qml:13-27`](../../config/quickshell/theme/Theme.qml#L13-L27)

When `boxy` changes, `roundness` moves to its new value over `animSlide` and every corner follows, so the whole shell changes shape with one animation. `roundnessAnimated` turns on after the saved setting is applied, so the shell starts in the right shape instead of changing into it.

Every radius in the shell goes through `corner`: `radius: Theme.corner(height / 2)`, `topLeftRadius: Theme.corner(3)`, `radius: Theme.corner(Theme.panelRadius)`. That includes circles like avatars and round buttons, which become squares. Only a radius that copies another one, like `radius: parent.radius`, skips it, because the one it copies is already scaled. A component that animates its own radius, like the play button in the media panel, animates the unscaled number and passes that to `corner`. A `Behavior` on the scaled radius would restart on every frame of the switch and lag behind. The vinyl record in the media panel skips it on purpose and stays round (chapter 4). [`services/BoxMode.qml`](../../config/quickshell/services/BoxMode.qml) sets `Theme.boxy` from the `boxMode` setting, the same way `Motion` sets `animationPreset` (chapter 5). It also writes `~/.cache/yurice/niri-corners.kdl`, so niri's windows lose their rounded corners too (chapter 21), and `~/.cache/yurice/nvim-border`, so neovim's floating windows get square borders (chapter 22). The login screen follows it through `shape.json` (chapter 20).

Backgrounds can be made transparent the same way. Transparent mode, a choice under Background on the settings page, makes the bar, its panels, the toasts and the full-screen tools see-through, with everything behind them blurred. The lock screen and the login screen follow it too. `glass` goes from 0 to 1 when it turns on, and one function mixes it into a color:

```qml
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
```

[`theme/Theme.qml:29-44`](../../config/quickshell/theme/Theme.qml#L29-L44)

Three tokens use it. `panelSurface` and `panelSurfaceHover` are for things that sit directly on the desktop, and go down to `panelGlassOpacity` (0.8, the same as kitty's `background_opacity`). `cardSurface` is for cards on a panel, and goes down to `cardGlassOpacity` (0.4), because a card at 0.8 on top of a panel at 0.8 would look almost solid. Buttons and text fields stay solid so they're easy to read. With the mode off, the three are the plain `surface`, `surfaceHover` and `surfaceContainer`. Use them only for backgrounds: `surface` is also a text color on red buttons, and that one must stay solid. [`services/TransparentMode.qml`](../../config/quickshell/services/TransparentMode.qml) sets `Theme.transparent` from the `transparentMode` setting. The compositor draws the blur itself where it can (chapter 10), and the shell draws it where it can't (chapter 4).

## Step 2: colors come from a file

matugen writes the palette as JSON to `~/.cache/yurice/colors.json`, using the template [`config/matugen/templates/quickshell.json`](../../config/matugen/templates/quickshell.json):

```json
{
  "surface": "{{colors.surface.default.hex}}",
  "surfaceContainer": "{{colors.surface_container.default.hex}}",
  "onSurface": "{{colors.on_surface.default.hex}}",
  "primary": "{{colors.primary.default.hex}}",
  ...
}
```

quickshell reads files with `FileView`, and maps JSON keys onto properties with `JsonAdapter`:

```qml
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
      ...
      property string primary
      property string onPrimary
      ...
      property string error
      property string good
      property string bad
    }
  }
```

[`theme/Theme.qml:281-311`](../../config/quickshell/theme/Theme.qml#L281-L311)

`watchChanges: true` plus `onFileChanged: reload()` means that when matugen rewrites the file, the adapter's properties update a moment later. They're ordinary properties, so every binding that reads them runs again.

## Step 3: fallbacks and the fade

The file might not exist yet, for example on the very first start before any wallpaper is set. So every color reads its palette entry or falls back to a built-in default. Those colors live in a private object, `shown`, and each one has a `Behavior` that fades it to its new value:

```qml
  QtObject {
    id: shown
    property bool animated: false
    property color surface: palette.surface || "#040e0d"
    ...
    property color text: palette.onSurface || "#f5e2c5"
    ...

    Behavior on surface {
      enabled: shown.animated
      ColorAnimation {
        duration: root.animTheme
        easing.type: root.easeInOut
      }
    }
    ...
  }
```

[`theme/Theme.qml:105-279`](../../config/quickshell/theme/Theme.qml#L105-L279)

An empty string is falsy in JavaScript, so `||` falls through to the default. The shell always has some theme, even with matugen missing entirely.

The public tokens read from `shown`, so they stay `readonly`:

```qml
  readonly property color surface: shown.surface
  readonly property color text: shown.text
  ...
  readonly property color primary: shown.primary
```

[`theme/Theme.qml:69-96`](../../config/quickshell/theme/Theme.qml#L69-L96)

When a new palette arrives, the 19 colors in `shown` fade over `animTheme`, and every token and binding built on them follows frame by frame. That's the whole shell changing color smoothly from 19 animations. The `on…` names from matugen become `text…` names in `shown`, because a property called `onSurface` next to one called `surface` reads as a signal handler. `animated` turns on in `onLoaded`, after the first load, so starting or reloading the shell shows the palette right away instead of fading in from the defaults.

## Step 4: roles, not colors

Look at the names: `surface`, `surfaceContainer`, `primary`, `primaryContainer`, `outline`, `error`. These are Material You roles. A role describes what a color is for, not what it looks like:

| Role                    | Used for                                       |
| ----------------------- | ---------------------------------------------- |
| `surface`               | panel backgrounds                              |
| `surfaceContainer…`     | cards and rows sitting on a panel, in 3 levels |
| `text` (onSurface)      | normal text                                    |
| `textVariant`           | secondary text                                 |
| `primary`               | the main accent: active items, selected things |
| `textOnPrimary`         | text drawn on top of `primary`                 |
| `secondary`, `tertiary` | supporting accents                             |
| `outline`, `divider`    | borders and lines                              |
| `error`                 | warnings and failures                          |

matugen guarantees that `textOnPrimary` is readable on `primary`, and `text` on `surface`, for any wallpaper. Components that stick to matching pairs never end up with unreadable text.

## Step 5: semantic aliases

Roles are still a bit abstract when you're drawing a wifi icon, so Theme adds one more layer: colors named after the thing they color.

```qml
  // --- Accent palette ---
  readonly property color clock: tertiary
  readonly property color music: tertiary
  readonly property color wifi: primary
  ...
  readonly property color volume: secondary
  readonly property color brightness: secondary
  readonly property color good: shown.good
  readonly property color charging: good
  readonly property color warn: error
```

[`theme/Theme.qml:50-66`](../../config/quickshell/theme/Theme.qml#L50-L66)

The wifi island uses `Theme.wifi`, not `Theme.primary`. If you later decide wifi should be `tertiary`, you change one line here and nowhere else.

## The whole loop

Here's what happens between picking a wallpaper and seeing new colors.

First, `Wallpapers.generatePalette(path)` starts matugen:

```qml
matugen.command = ["sh", "-c", '[ -z "$1" ] || { mkdir -p "${3%/*}" && magick "$2[0]" -crop "$1" +repage -resize "1024x1024>" "$3"; } || exit 1; shift 2; exec matugen image "$@"', "sh", crop, path, image, "-c", matugenConfig, "-m", matugen.mode, "--source-color-index", "0", "-q"];
```

[`services/Wallpapers.qml:252`](../../config/quickshell/services/Wallpapers.qml#L252)

The `sh` part only matters for a cropped wallpaper: it cuts out the cropped area first, so the colors come from what you see (chapter 17). Otherwise it runs `matugen image` on the wallpaper directly. `-m` is `dark` or `light`, from the theme mode (chapter 17). `--source-color-index 0` always picks the image's dominant color, so you're never asked to choose one.

matugen then reads [`config/matugen/config.toml`](../../config/matugen/config.toml) and fills every template, `colors.json` among them. `Theme`'s `FileView` sees the file change and reloads. Every `palette.*` property changes, the colors in `shown` start fading toward them, and every token and every binding that reads a token follows on each frame.

No component ever asked to be recolored. They just are `Theme.surface`, and `Theme.surface` changed.

## Theming the rest of the desktop

The other templates in [`config/matugen/config.toml`](../../config/matugen/config.toml) follow the same pattern, plus a `post_hook` that tells the program to reload:

```toml
[templates.niri]
input_path = "templates/niri.kdl"
output_path = "~/.cache/yurice/niri-colors.kdl"
post_hook = "niri msg action load-config-file || true"

[templates.nvim]
input_path = "templates/nvim.lua"
output_path = "~/.cache/yurice/nvim-colors.lua"
post_hook = "pkill -USR1 -x nvim || true"
```

kitty, niri, neovim and tmux each `include` the generated file from their main config. Chapter 22 shows where. kitty's hook starts a script that fades the terminal to the new colors (chapter 22).

The `[config.custom_colors]` table at the top of that file defines extra named colors (clock gold, music pink, wifi blue) that matugen blends toward the wallpaper's palette, so they shift to fit each wallpaper. They exist for terminals and editors, which need a recognizable red, green, yellow and blue no matter what the wallpaper looks like. kitty's 16 ANSI colors and neovim's base16 palette are built from them. The shell itself mostly sticks to the Material roles from step 5. The exceptions are `good` and `bad`, which the quickshell template exports so the battery can turn green while charging and red when low, colors no Material role guarantees.

## Rules that follow

Never write a color literal in a component or module. Add a token or use a role. Anything drawn on top of an accent uses the matching "on" color.

A size used in more than one place becomes a token. A one-off number inside a single component is fine, which is why some layout numbers still live in `PanelHeader.qml` and friends.

With a theme in hand, we can build the first real pieces.
