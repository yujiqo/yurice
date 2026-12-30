# 21. The niri config

Part V covers the parts of yurice that aren't QML. This chapter is niri's config. You've seen pieces of it already: the keybinds in chapter 9, the animation slowdown in chapter 5, the generated colors in chapter 3. Here's the whole thing and how it fits together.

## One file of includes

[`config/niri/config.kdl`](../../config/niri/config.kdl) is nothing but includes:

```kdl
include "modules/input.kdl"
include optional=true "~/.cache/yurice/niri-cursor.kdl"
include "modules/layout.kdl"
include optional=true "~/.cache/yurice/niri-colors.kdl"
include "modules/rules.kdl"
include optional=true "~/.cache/yurice/niri-corners.kdl"
include "modules/startup.kdl"
include "modules/misc.kdl"
include optional=true "~/.cache/yurice/niri-animations.kdl"
include "modules/binds.kdl"
include optional=true "~/.config/yurice/custom/niri/outputs.kdl"
include optional=true "~/.config/yurice/custom/niri/config.kdl"
```

[`config/niri/config.kdl`](../../config/niri/config.kdl)

Each module is one topic, which keeps the files short and lets the cheatsheet parser read `binds.kdl` alone (chapter 9). niri merges included files in order, and when two files set the same thing, the later one wins. The order is chosen with that in mind:

- `niri-cursor.kdl` comes right after `input.kdl`, so the cursor you pick in the settings replaces the default there.
- `niri-colors.kdl` comes right after `layout.kdl`, so the wallpaper's colors replace the placeholder colors there.
- `niri-corners.kdl` comes right after `rules.kdl`. The shell writes it from the box mode setting: an empty window rule normally, and a window rule with `geometry-corner-radius 0` in box mode, which replaces the 10 pixels from `rules.kdl` for every window.
- `niri-animations.kdl` comes right after `misc.kdl`. The shell writes it from the animation preset: an empty `animations` block for "Easing", and spring blocks for "Spring" that replace niri's defaults for workspace switching, window opening, view movement, window movement, resizing and the overview. niri merges `slowdown` from `misc.kdl` with it, but each animation block in the later file replaces the earlier one whole.
- `optional=true` means a missing file isn't an error. The colors don't exist until matugen first runs, the cursor, corners and animations files until the shell first starts, and the two custom files only exist if you or the display editor made them.
- The custom files come last, so anything in them overrides anything yurice sets.

niri watches its config and all included files, and reloads on any change. That's why saving `binds.kdl` updates both niri and the cheatsheet at once, and why matugen's post hook can just run `niri msg action load-config-file`.

## Input

[`modules/input.kdl`](../../config/niri/modules/input.kdl) sets a fast key repeat (300 ms delay, 30 per second), tap to click, natural scrolling and disable-while-typing on touchpads, and a slower trackpoint. Two lines are worth explaining:

```kdl
  focus-follows-mouse max-scroll-amount="0%"

  mod-key "Super"
```

[`config/niri/modules/input.kdl:30-32`](../../config/niri/modules/input.kdl#L30-L32)

Focus follows the mouse, but never scrolls the view to do it. In a scrolling layout, plain focus-follows-mouse would slide columns around every time the cursor crossed a half-visible window. With `0%`, moving the mouse only focuses windows that are already fully on screen.

`mod-key` is what `Mod` means in every bind. It's set explicitly because niri uses `Alt` as `Mod` when it runs nested inside another compositor, and yurice's binds are written for `Super`.

The `cursor` block sets the default pointer, [Rosé Pine](https://github.com/rose-pine/cursors) (`BreezeX-RosePine-Linux`) at 24 pixels:

```kdl
cursor {
  xcursor-theme "BreezeX-RosePine-Linux"
  xcursor-size 24
}
```

[`config/niri/modules/input.kdl:35-38`](../../config/niri/modules/input.kdl#L35-L38)

niri draws the pointer itself and sets `XCURSOR_THEME` and `XCURSOR_SIZE` for every program it starts. [`services/Cursor.qml`](../../config/quickshell/services/Cursor.qml) writes your choice from the settings to `~/.cache/yurice/niri-cursor.kdl` with the same block, and also sets `cursor-theme` and `cursor-size` in dconf for GTK. The pointer niri draws changes at once. Programs that read the variables pick up the change the next time they start.

An Xcursor theme is a set of bitmaps drawn at a few fixed sizes, and niri uses the one closest to `xcursor-size`. Rosé Pine has 22 to 96 pixels, but some themes have far fewer: KDE's Oxygen only has 24, 48 and 72, so any size up to 36 looks the same. The size row in the settings only offers the sizes the current theme has, read from the header of its `left_ptr` cursor by [`scripts/cursor-themes.sh`](../../config/quickshell/scripts/cursor-themes.sh).

Hot corners are off. The overview is on `Mod+O` instead.

## Layout

[`modules/layout.kdl`](../../config/niri/modules/layout.kdl) decides how windows are arranged:

```kdl
layout {
  gaps 10
  background-color "transparent"

  center-focused-column "never"
  always-center-single-column
  empty-workspace-above-first

  preset-column-widths {
    proportion 0.33333
    proportion 0.5
    proportion 0.66667
  }

  default-column-width { proportion 0.5; }
  ...
```

[`config/niri/modules/layout.kdl:9-23`](../../config/niri/modules/layout.kdl#L9-L23)

New windows open at half the screen width, and `Mod+R` cycles through a third, a half and two thirds. A lone window is centered instead of hugging the left edge. `empty-workspace-above-first` keeps an empty workspace at the top as well as the bottom, so you can start a new workspace in either direction.

`background-color "transparent"` lets the wallpaper show through between windows. The wallpaper isn't drawn by niri at all, it's the quickshell window on the background layer from chapter 17.

The focus ring is on and the border is off. The focus ring is a 1.5 pixel line drawn only around the focused window, outside it, so it doesn't change the window's size. matugen's `niri-colors.kdl` gives it the wallpaper's `primary` color, `outline_variant` on the focused window of a monitor that isn't focused, and `error` on urgent windows. The border's colors are themed too:

```kdl
layout {
  focus-ring {
    active-color "{{colors.primary.default.hex}}"
    inactive-color "{{colors.outline_variant.default.hex}}"
    urgent-color "{{colors.error.default.hex}}"
  }

  border {
    active-gradient from="{{colors.primary.default.hex}}" to="{{colors.tertiary.default.hex}}" angle=45
    inactive-color "{{colors.outline_variant.default.hex}}"
    urgent-color "{{colors.error.default.hex}}"
  }
}
```

[`config/matugen/templates/niri.kdl`](../../config/matugen/templates/niri.kdl)

To turn the focus ring off or borders on, put `layout { focus-ring { off; } }` or `layout { border { on; } }` in `~/.config/yurice/custom/niri/config.kdl`. Borders already use your wallpaper's colors.

The overview's backdrop is black and workspace shadows are off.

## Rules

[`modules/rules.kdl`](../../config/niri/modules/rules.kdl) has two layer rules and a few window rules:

```kdl
layer-rule {
  match namespace="^yurice-wallpaper$"
  place-within-backdrop true
}

layer-rule {
  match namespace="^quickshell$"
  match namespace="^yurice-(display-confirm|wallpaper-picker|wallpaper-editor)$"
  background-effect {
    xray false
  }
}

window-rule {
  geometry-corner-radius 10
  draw-border-with-background false
  clip-to-geometry true
}
```

[`config/niri/modules/rules.kdl:1-18`](../../config/niri/modules/rules.kdl#L1-L18)

The first layer rule matches the wallpaper window by the namespace chapter 17 gave it, `yurice-wallpaper`, and puts it in niri's backdrop. The backdrop is what niri shows behind the workspaces in the overview, so the wallpaper stays visible there instead of a plain color. This is why every quickshell window in yurice sets a `WlrLayershell.namespace`: it's how niri rules can tell them apart. The bar is the exception and keeps quickshell's default, `quickshell`.

The second layer rule is for transparent mode (chapter 10). By default niri blurs only the wallpaper and leaves out the windows in between, which it calls xray. `xray false` makes it blur what's really behind the bar, its panels, the toasts, the display prompt, the wallpaper picker and the crop editor, windows included. Without a blur region, so with transparent mode off, the rule does nothing.

The window rule rounds every window's corners to 10 pixels and clips the content to that shape, so windows match the shell's rounded islands. In box mode `niri-corners.kdl` sets the radius back to 0, so windows are square like the rest of the shell.

The rest are app fixes: OBS opens maximized, and Steam's main window doesn't open fullscreen, while its news and notification popups float, with toasts in the bottom right corner and without stealing focus. The Nautilus file preview (sushi, app id `org.gnome.NautilusPreviewer`) opens in the scrolling layout like any other window. niri floats windows that have a parent window, and Nautilus sets itself as the preview's parent, so the rule turns that off with `open-floating false`.

## Startup and misc

```kdl
spawn-at-startup "xwayland-satellite"
spawn-at-startup "qs"
```

[`config/niri/modules/startup.kdl`](../../config/niri/modules/startup.kdl)

X11 apps run through [xwayland-satellite](https://github.com/Supreeeme/xwayland-satellite). `qs` starts the shell with `shell.qml` from `~/.config/quickshell`. Everything else the desktop needs (the cliphist watchers, the polkit agent) runs as systemd user services set up by the installer.

[`modules/misc.kdl`](../../config/niri/modules/misc.kdl) skips niri's own hotkey overlay at startup (yurice has the cheatsheet), asks apps to drop their client-side title bars with `prefer-no-csd`, sets niri's built-in screenshot path to the same folder and name format as yurice's screenshots, sets `animations { slowdown 1.7 }`, which must match `Theme.animSlowdown` (chapter 5), and turns off niri's Alt+Tab window switcher with `recent-windows { off }`.

## Your additions

The two custom includes are where your machine-specific config goes:

- `~/.config/yurice/custom/niri/outputs.kdl` holds `output` blocks. The display editor writes it when you keep a new layout (chapter 15). You can edit it by hand too, but the editor rewrites the whole file the next time you keep a change there.
- `~/.config/yurice/custom/niri/config.kdl` is for anything else: extra binds, window rules for your apps, different gaps, your keyboard layouts.

For example, adding a second keyboard layout:

```kdl
input {
  keyboard {
    xkb {
      layout "us,ru"
      options "grp:win_space_toggle"
    }
  }
}
```

Because the file is included last, this merges into yurice's `input` block. Key repeat and the rest stay as they are, and switching layouts shows the toast from chapter 8. [CUSTOMIZING](../CUSTOMIZING.md) lists every custom file.

Binds added here work, but they don't show up in the cheatsheet, which only reads `binds.kdl` (chapter 9).

The other half of Part V is the terminal.
