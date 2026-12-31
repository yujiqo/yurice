# 17. Wallpapers and color

Part IV leaves the bar. This chapter follows the wallpaper: where the list comes from, how it's drawn, how you pick a new one, how it becomes the color scheme, and how it reaches the login screen. Chapter 3 covered the color loop from the theme's side. This is the same loop from the wallpaper's side.

## The list

[`services/Wallpapers.qml`](../../config/quickshell/services/Wallpapers.qml) finds wallpapers with a `FolderListModel`, Qt's model of a directory's contents:

```qml
  FolderListModel {
    id: folder
    folder: Paths.fileUrl(root.directory)
    nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
    caseSensitive: false
    showDirs: false
    sortField: FolderListModel.Name
    onCountChanged: root.rebuild()
    onStatusChanged: if (status === FolderListModel.Ready)
      root.rebuild()
  }
```

[`services/Wallpapers.qml:317-327`](../../config/quickshell/services/Wallpapers.qml#L317-L327)

The folder is `~/Pictures/Wallpapers` unless you change it in settings. The model watches it, so copying a file in from a file manager or a terminal adds it to the picker straight away. `rebuild()` copies the paths and modification times into plain properties, since everything else in the shell wants arrays, not a model.

Two background jobs run whenever the list changes. One measures every image's resolution with a single `magick identify -ping` run (`-ping` reads only the header, not the pixels), which the library uses to show sizes and offer upscaling. The other makes thumbnails with [`scripts/wallpaper-thumbs.sh`](../../config/quickshell/scripts/wallpaper-thumbs.sh) into `~/.cache/yurice/wallpaper-thumbs`. A thumbnail's file name is an MD5 of the path, the modification time, the thumbnail size and, for a cropped wallpaper, its crop, so editing a wallpaper, changing its crop or changing monitors makes a new thumbnail without any explicit cache invalidation. The script makes the missing thumbnails first and only then deletes every thumbnail the list doesn't name. `thumbs` maps each file to its wallpaper, so while a new thumbnail is being made, `thumbFor` returns that wallpaper's old one, and the picker never shows an empty tile or backdrop after a crop. When the run ends, `thumbs` drops the files the script just deleted. The script prints every thumbnail that already exists on each run, so `addThumbs` collects the lines and updates `thumbs` once per event loop tick, and only when a file is new. Every tile's `thumbFor` binding runs again on each update, so one update per line would mean about 100 times 100 evaluations per run. Otherwise going back to an earlier crop would point at a thumbnail that no longer exists.

## What "current" means

The current wallpaper isn't stored as one value. It's a binding:

```qml
  readonly property string current: {
    if (!ready)
      return "";
    if (!hideUnsafe)
      return state.path || (allWallpapers.length > 0 ? allWallpapers[0] : "");
    if (state.normiePath !== "" && isSafe(state.normiePath))
      return state.normiePath;
    return wallpapers.length > 0 ? wallpapers[0] : "";
  }
```

[`services/Wallpapers.qml:24-32`](../../config/quickshell/services/Wallpapers.qml#L24-L32)

It's empty until the state files are loaded, then it's the remembered wallpaper for the current mode (chapter 16), falling back to the first one in the folder. `set(path)` only writes `state.path` or `state.normiePath`, and `current` follows. Everything that reacts to a wallpaper change, the drawing, matugen, the greeter copy, watches `current`.

## Drawing it

[`modules/wallpaper/Wallpaper.qml`](../../config/quickshell/modules/wallpaper/Wallpaper.qml) is one full-screen `PanelWindow` per monitor on the `Background` layer, under every window:

```qml
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Background
  WlrLayershell.namespace: "yurice-wallpaper"
```

[`modules/wallpaper/Wallpaper.qml:21-23`](../../config/quickshell/modules/wallpaper/Wallpaper.qml#L21-L23)

`ExclusionMode.Ignore` lets it cover the whole screen, including the area the bar reserves.

It holds two images, `a` and `b`, and cross-fades between them the same way `Disc` swaps covers in chapter 4. The new wallpaper loads into the back image, and only when its status is `Ready` does it fade in over the front one. Then the two trade roles:

```qml
  function swap() {
    const old = front;
    front = back;
    front.opacity = 1;
    old.opacity = 0;
    old.path = "";
  }
```

[`modules/wallpaper/Wallpaper.qml:59-65`](../../config/quickshell/modules/wallpaper/Wallpaper.qml#L59-L65)

Clearing `old.path` unloads the old image, so only one full-resolution wallpaper sits in memory per screen once the fade is done.

Each image is a `CroppedImage` (see "Cropping" below). Without a crop its frame is the centered part that covers the screen, and `sourceSize` is just big enough to cover the screen in physical pixels. A 6000 pixel wide photo is decoded straight to screen size instead of at full size and then scaled down, which saves a lot of memory and time on a big image. If a pre-resized copy of the current wallpaper exists (see "The greeter copy" below), that's loaded instead of the original, which is faster still.

## The picker

`Mod+W` opens [`modules/wallpaper/WallpaperPicker.qml`](../../config/quickshell/modules/wallpaper/WallpaperPicker.qml), a full-screen overlay on the screen you're using. It's the most animated thing in yurice, and it's built on a single idea: the picker is a grid of screen-sized tiles, viewed from far away.

Every tile is exactly the size of the screen. The grid is as square as possible, `ceil(sqrt(n))` columns. A camera, made of two springs for the focus point and one for the zoom, looks at the grid:

```qml
  readonly property real progress: progressSpring.value
  readonly property real zoom: 1 + (Theme.pickerScale - 1) * progress
```

[`modules/wallpaper/WallpaperPicker.qml:25-26`](../../config/quickshell/modules/wallpaper/WallpaperPicker.qml#L25-L26)

At `progress` 0 the zoom is 1, and the current wallpaper's tile fills the screen exactly, so it looks like your desktop. At 1 the zoom is `pickerScale`, 0.3, and you see the tiles around it. Opening the picker is just springing `progress` from 0 to 1: your wallpaper shrinks into its place in the grid and its neighbours come into view. The tiles' corner radius is scaled with the zoom so they look rounded at the far end and square when full screen.

Moving with the arrows or `hjkl` moves the focus springs to another tile. `Enter` sets the new wallpaper and springs `progress` back to 0, so the picked tile grows until it fills the screen. `Esc` does the same toward the original tile. Since the picker's last frame is pixel for pixel the new wallpaper, closing it shows no seam.

`Mod+Alt+R` sets a random wallpaper by playing the same moves for you. `Wallpapers.pickRandom()` picks any wallpaper except the current one and emits `randomPicked`. The picker opens, stores the tile in `randomIndex` and starts loading its full image. Once the zoom out is 98% done (`Theme.pickerWalkAt`), a timer walks there one tile every 100 ms (`Theme.animPickerStep`), as if you pressed `hjkl`. A close wallpaper takes a step or two, and a far one takes longer. `Utility.gridStep` picks each step. It goes sideways first on the way down and up first on the way up, because the last row can be shorter than the others and the walk must never step on a missing tile. The focus springs don't settle between steps, so the steps blend into one movement. The zoom in is simply the next tick after the last step, so it starts while the last step is still moving. Waiting for a spring to settle at either end would look like a pause, because the last part of its movement is too small to see.

Your keys still work during the walk: `Enter` skips ahead, `Esc` goes back to the old wallpaper, and moving to another tile clears `randomIndex`, which leaves the picker open for you to choose. If the picker is already open, `Mod+Alt+R` walks from the selected tile.

The picker waits for its thumbnails before it opens, with a short timeout as a safety net. Animating a zoom over tiles that are still blank would look broken. While it covers a screen, it sets `Wallpapers.coveredOutput`, and the real wallpaper under it swaps instantly instead of cross-fading, since nobody can see it. The blurred backdrop behind the grid is the current wallpaper's thumbnail. If that thumbnail changes while the picker is open, for example when a new crop's thumbnail is done, the old picture goes into `backdropPrevious` on top and fades out over `Theme.animWallpaper`, so the backdrop doesn't jump. Both images sit in one item and `Blur` blurs that item once. In transparent mode this backdrop is hidden, and niri blurs your windows and wallpaper behind the grid instead (chapter 10).

The picker window never unmaps. When it's closed, its content sits at opacity 0, its input mask is empty and it takes no keyboard focus, so it costs nothing and blocks nothing. Keeping it mapped means the surface, the shader pipelines and the tile textures survive between opens. Hiding the window threw all of that away, and since yurice draws on the main thread (chapter 2), uploading 40-odd textures again stalled the whole shell for about 150 ms on every open. The tiles' `Repeater` takes a `ScriptModel` over `items`, not the list itself. A plain list would rebuild every tile, with its images and shader, each time a wallpaper is added or deleted. The `ScriptModel` only adds or removes the tile that changed.

A window that never unmaps is stuck to the screen it was made for, though. If that screen goes away, for example when every output drops out on lid close or resume, the surface goes with it and quickshell doesn't make a new one, so `Mod+W` would do nothing until a restart. That's why `shell.qml` puts the picker in a `LazyLoader` whose `active` is `!Displays.outputsSettling`. Any monitor change destroys the picker, and once the 400 ms settle from chapter 20 is over, a fresh one is created on a screen that exists. On destruction the picker clears `Wallpapers.pickerOpen` and `coveredOutput`, so a picker that was open when the monitor left doesn't make the next `Mod+W` close it instead of opening it, or keep a wallpaper from cross-fading.

The first open would still pay it, so the picker warms itself up. Six seconds after the shell starts, once the thumbnails are decoded, `warmUp` sets `warming` for 250 ms. While it's set, the content is at full opacity, and every tile is too, but the content is shifted one screen-width to the right, outside the window. Qt skips items at opacity 0 entirely, textures included, but it still draws items that are merely off-screen. So that one frame uploads every thumbnail and builds the blur and tile pipelines, without showing anything. It takes about 120 ms at a moment when nobody is using the shell, and the first real open then runs at normal frame times. If some thumbnail never loads, `warmUp` gives up waiting after 20 tries, 10 seconds, and warms what it has. Opening the picker during the warm-up cancels it, and the open then runs its own.

You can still press `Mod+W` before that, because the six seconds start again whenever the picker is recreated: on every suspend, monitor change and shell reload. So `tryStart` checks `warmed` before it starts the zoom. If the picker is cold, it runs the same off-screen warm-up first, and `warmFrame` calls `tryStart` again when it ends. You wait a moment with nothing moving, and then the zoom runs at normal frame times. A change to `Wallpapers.thumbs` sets `warmed` back to false, because a new thumbnail has no texture yet.

## From wallpaper to colors

When `current` changes, `Wallpapers` runs matugen:

```qml
  function generatePalette(path) {
    if (path === "")
      return;
    if (matugen.running) {
      pendingPalette = path;
      return;
    }
    const crop = WallpaperCrops.magickCrop(WallpaperCrops.cropOf(path));
    const image = crop === "" ? path : paletteImage;
    matugen.key = WallpaperCrops.key(path);
    matugen.mode = ThemeMode.mode;
    matugen.command = ["sh", "-c", '[ -z "$1" ] || { mkdir -p "${3%/*}" && magick "$2[0]" -crop "$1" +repage -resize "1024x1024>" "$3"; } || exit 1; shift 2; exec matugen image "$@"', "sh", crop, path, image, "-c", matugenConfig, "-m", matugen.mode, "--source-color-index", "0", "-q"];
    matugen.running = true;
  }
```

[`services/Wallpapers.qml:289-302`](../../config/quickshell/services/Wallpapers.qml#L289-L302)

This is the brightness queue from chapter 7 again. Flicking through wallpapers quickly can't start ten matugen runs at once: one runs, the latest request waits, and the ones in between are dropped.

Without a crop, the small `sh` script skips straight to `matugen image` on the wallpaper. With a crop, it first cuts the cropped area into `~/.cache/yurice/wallpaper-palette.jpg`, at most 1024 pixels on a side, and runs matugen on that. The colors then come from the part of the image you actually see.

When matugen finishes, the service records which wallpaper and crop the palette was made from (`WallpaperCrops.key`, the path plus the crop), tells `ThemeMode` which mode it was made for, and asks `Theme` to reload. matugen's post hooks have already told kitty, niri and the rest to reload their own files (chapter 3).

On startup, `checkPalette()` runs `test -f` on `colors.json` and generates it if it's missing, so a fresh install gets colors on its first run. `syncPalette()` regenerates when the remembered palette doesn't match the current wallpaper and its crop, which covers changing the wallpaper by editing `wallpaper.json` by hand, changing a crop, or the shell being killed mid-run. `Wallpapers.ready` waits for the crops to load, so startup doesn't make an uncropped palette first and a cropped one right after.

## Light and dark

[`services/ThemeMode.qml`](../../config/quickshell/services/ThemeMode.qml) decides between light and dark. Manually, `Mod+Shift+S` or a right click on the theme island flips it. Automatically, it follows a daily schedule, light from 08:00 to 16:00 by default, and the theme panel lets you move both ends:

```qml
  readonly property string scheduled: isLightAt(Clock.date) ? "light" : "dark"
  readonly property string mode: state.auto ? scheduled : state.mode
```

[`services/ThemeMode.qml:15-16`](../../config/quickshell/services/ThemeMode.qml#L15-L16)

`scheduled` is a binding on the clock, so the switch happens on the minute without any timer of its own. Picking a mode by hand turns the schedule off.

A new mode needs a new palette, from the same wallpaper. `sync()` compares the mode the last palette was made for (`state.applied`) with the current mode and runs matugen if they differ. Since `applied` is saved, a laptop that slept through the switch time regenerates as soon as it wakes.

The mode also goes beyond yurice's own apps:

```qml
    Quickshell.execDetached(["dconf", "write", "/org/gnome/desktop/interface/color-scheme", light ? "'prefer-light'" : "'prefer-dark'"]);
    Quickshell.execDetached(["dconf", "write", "/org/gnome/desktop/interface/gtk-theme", light ? "'adw-gtk3'" : "'adw-gtk3-dark'"]);
```

[`services/ThemeMode.qml:102-103`](../../config/quickshell/services/ThemeMode.qml#L102-L103)

`color-scheme` is the setting GTK 4 apps, browsers and most Electron apps read to pick light or dark. The GTK 3 theme covers older apps.

## Upscaling

Wallpapers from the internet are often smaller than your screen. The wallpaper library offers an upscale button on any image smaller than 3840×2160, handled by [`services/WallpaperTools.qml`](../../config/quickshell/services/WallpaperTools.qml) with [`scripts/upscale-wallpaper.sh`](../../config/quickshell/scripts/upscale-wallpaper.sh).

Upscales run one at a time from a queue, since each one uses the GPU heavily. The service picks the smallest factor that reaches 4K (2×, 3× or 4×) and runs `realesrgan-ncnn-vulkan` with the `realesr-animevideov3` model, which is made for drawn art. Progress comes from the tool's stderr, where it prints lines like `42.50%`, and the wallpaper island shows it as its label.

The script is careful with your files. It works in a temporary folder, checks the result isn't much darker than the input, which would mean the output is corrupted, resizes down to 4K if the model overshot, and only then moves the original to a hidden `.originals` folder next to it and puts the new PNG in its place. If anything fails, the original stays untouched. When it succeeds, the safe mark and the crop move to the new file, and if it was the current wallpaper, the new one is set.

Deleting a wallpaper from the library moves it to the trash with [`scripts/trash.sh`](../../config/quickshell/scripts/trash.sh), following the freedesktop trash format, so your file manager can restore it. Its crop is removed.

## Cropping

A wallpaper rarely has the exact shape of your screen. By default every place that draws one cuts it around the center, like `PreserveAspectCrop`. The crop editor lets you pick the part you want instead.

[`services/WallpaperCrops.qml`](../../config/quickshell/services/WallpaperCrops.qml) keeps the crops in `~/.local/state/yurice/wallpaper-crops.json`, one rectangle per path, in fractions of the image (`x`, `y`, `w` and `h` from 0 to 1). Nothing is written to the image itself. The rectangle has the ratio of your widest screen, and each screen works out its own frame from it when it draws:

```qml
  function fitFrame(crop, image, screen) {
    if (!(crop?.w > 0 && crop?.h > 0 && image?.w > 0 && image?.h > 0 && screen.width > 0 && screen.height > 0))
      return null;
    const cropWidth = crop.w * image.w;
    const neededWidth = crop.h * image.h * screen.width / screen.height;
    if (neededWidth > image.w + 0.5)
      return null;
    const frameWidth = Math.min(neededWidth, image.w);
    const left = crop.x * image.w + (cropWidth - frameWidth) / 2;
    const x = Math.min(Math.max(left, 0), image.w - frameWidth);
    return {
      x: x / image.w,
      y: crop.y,
      w: frameWidth / image.w,
      h: crop.h
    };
  }
```

[`services/WallpaperCrops.qml:44-60`](../../config/quickshell/services/WallpaperCrops.qml#L44-L60)

The frame always keeps the crop's height. A narrower screen gets a frame centered inside the crop. A wider screen grows it around its center, stopping at the image edges. If even the whole width isn't wide enough, `fitFrame` returns `null` and that screen falls back to the center crop. Half a pixel too wide still counts as fitting, because a crop that spans the full width can come out a rounding error wider than the image. Since frames are worked out at draw time, a new monitor with another shape needs no new crop.

[`components/CroppedImage.qml`](../../config/quickshell/components/CroppedImage.qml) draws it. It clips an `Image` that is bigger than the screen and shifted so the frame fills it. `place` works out that rect and either jumps to it or animates to it:

```qml
  function place() {
    const sizeForgotten = placedFrame !== null && frame === null;
    const sameSize = placedSize.width === width && placedSize.height === height && placedPixelSize.width === pixelSize.width && placedPixelSize.height === pixelSize.height;
    const animate = settled && placedFrame !== null && frame !== null && sameSize;
    placedFrame = frame;
    placedSize = Qt.size(width, height);
    placedPixelSize = pixelSize;
    if (sizeForgotten)
      return;
    const next = targetRect();
    if (!animate) {
      move.stop();
      target = next;
      shown = next;
      decodeSize = frame ? frame.sourceSize : pixelSize;
      return;
    }
    if (sameRect(next, target))
      return;
    target = next;
    move.from = shown;
    move.to = next;
    move.restart();
  }
```

[`components/CroppedImage.qml:39-62`](../../config/quickshell/components/CroppedImage.qml#L39-L62)

`frameFor` returns a centered frame that covers the screen when a wallpaper has no crop, and `null` only while the image's size isn't known yet. In that case `targetRect` covers the screen from the decoded size, like `PreserveAspectCrop` would. `place` runs again whenever the frame, the item size or the decoded size changes. A frame that goes back to `null` for the same source means the size was forgotten, which happens when you delete the wallpaper that is still fading out on the desktop. `place` leaves the picture alone then, because reloading it would open a file that is already in the trash.

It animates only when the picture is `settled` and both the old and the new frame are real frames. `settled` is cleared by a new `source` and set on the next tick after `Ready`, so a newly picked wallpaper appears in place. The frame going from `null` to real happens when the size is measured after the picture already loaded, for example right after a reload, and that one jumps too. It also jumps when the item size or `pixelSize` differs from the last time `place` ran. Those change the frame too, but they come from the screen: suspending or closing the lid makes niri turn outputs off and resize the window, width and height arrive one at a time, and animating each step makes the wallpaper zoom around. So the only thing that animates is a frame changing to another frame on a screen of the same size: saving or resetting a crop zooms and pans the desktop over `Theme.animWallpaper`.

Saving a crop changes `frame` more than once. `set` writes the file, the file watcher reads it back, and each time `frameFor` returns a new object with the same numbers. `sameRect` drops those, because restarting the animation would start the easing again from zero speed and make it stutter.

```qml
  PropertyAnimation {
    id: move
    target: root
    property: "shown"
    duration: Theme.animWallpaper
    easing.type: Theme.easeInOut
    onFinished: root.decodeSize = root.frame ? root.frame.sourceSize : root.pixelSize
  }

  Image {
    id: image
    x: root.shown.x
    y: root.shown.y
    width: root.shown.width
    height: root.shown.height
    fillMode: Image.PreserveAspectCrop
    sourceSize: root.decodeSize
    asynchronous: true
    cache: true
    retainWhileLoading: true
    smooth: true
    onImplicitWidthChanged: root.place()
    onImplicitHeightChanged: root.place()
    onStatusChanged: {
      if (status === Image.Ready)
        Qt.callLater(() => root.settled = image.status === Image.Ready);
    }
  }
```

[`components/CroppedImage.qml:76-103`](../../config/quickshell/components/CroppedImage.qml#L76-L103)

A new crop also wants a new `sourceSize`. Changing it right away would decode the image again and upload a big texture in the middle of the animation, and with the `basic` render loop that upload blocks frames. So `decodeSize` only takes the new size when `move` finishes. The animation runs on the old picture, and `retainWhileLoading` keeps it on screen until the sharper one is ready, which also means saving a crop never flashes the desktop. While the size animates, its aspect can be off from the image's by a little, and `PreserveAspectCrop` cuts that sliver off instead of stretching the picture.

`frameFor` sets `sourceSize`, so the image is decoded just big enough for the frame to fill the screen, and never bigger than the file. The desktop, the lock screen and the session intro all draw with `CroppedImage`. The picker's full-size tile passes the same frame to its rounded-corner shader as `uvRect`, so closing the picker still shows no seam.

Everything else goes through ImageMagick. `magickCrop` turns a crop into a `-crop` argument made of expressions like `%[fx:round(w*0.300000)]`, which ImageMagick works out against the image's own size, so the scripts never need it. Thumbnails are cut to the frame for the thumbnail size, the palette is made from the cropped area (see "From wallpaper to colors" above), and the greeter copy is the crop itself. Their cache keys include the crop, so changing it rebuilds them. `Wallpapers` waits `Theme.animWallpaper` after a crop change before it starts the thumbnails and the palette, so new colors and the ImageMagick work don't land in the middle of the desktop's zoom. The greeter copy already waits for the 1 second debounce in `WallpaperPublish`.

### The editor

`Mod+Ctrl+W` crops the current wallpaper. In the library, hovering or focusing a tile shows a column of buttons on its right edge: crop, upscale, mark safe and delete. Each button shows only its icon and grows to show its label when you hover or focus it. Clicking the tile itself sets it as the wallpaper. Both ways set `WallpaperCrops.editing`, and from a script `qs ipc call wallpaper crop ""` does the same for the current wallpaper, or `qs ipc call wallpaper crop <path>` for another one.

[`modules/wallpaper/WallpaperEditor.qml`](../../config/quickshell/modules/wallpaper/WallpaperEditor.qml) opens on the screen you're using, over a translucent scrim, with the desktop behind it blurred in transparent mode. It shows the whole image, dims everything outside the crop, and draws one outline per screen ratio, labeled with the ratio and the outputs that use it, like "16:9 · DP-2, eDP-1". Ratios within 1% of each other count as one. Common ratios get their usual names from `ratioLabel`, and anything else is shown as a decimal like "2.39:1". The widest outline is the crop itself.

Drag the frame or use the arrows or `hjkl` to move it, holding `Shift` for steps ten times smaller, scroll or press `+` and `-` to zoom, `r` to reset, `Enter` to save and `Esc` to cancel. The dim and the outlines draw from `shownRect`, a copy of the crop with a `Behavior` that is on only while `smoothCrop` is true. A key press turns it on, so keyboard moves glide over `Theme.animMove`. A mouse press or scroll turns it off, because a drag that trails behind the cursor feels broken, and opening the editor turns it off so the frame doesn't fly in from the last wallpaper's crop. The crop's size in pixels shows under the image, in the warning color when it's shorter than your tallest screen, since the wallpaper would then be scaled up. The warning text next to it opens with `Reveal`. Saving the centered, largest frame removes the entry instead of storing it.

Like the picker, the editor's window never unmaps. It sits in its own `LazyLoader` that waits for displays to settle, and while closed its input mask is empty. The image fades and scales in only once it has decoded, and on close it stays loaded until the fade-out ends.

## The greeter copy

The login screen runs before you've logged in, as a different user, and can't read your home folder. [`services/WallpaperPublish.qml`](../../config/quickshell/services/WallpaperPublish.qml) copies what it needs to `/var/lib/yurice/users/$USER/`, a folder the installer creates for you, readable by everyone and writable by you:

```qml
    publisher.command = ["sh", Paths.scripts + "/publish-wallpaper.sh", Wallpapers.current, avatar, Theme.paletteFile, `${size.width}x${size.height}`, cacheFile, publishDir, clockJson, cursorJson, cursorSource, WallpaperCrops.magickCrop(WallpaperCrops.cropOf(Wallpapers.current)), shapeJson];
```

[`services/WallpaperPublish.qml:46`](../../config/quickshell/services/WallpaperPublish.qml#L46)

[`scripts/publish-wallpaper.sh`](../../config/quickshell/scripts/publish-wallpaper.sh) cuts the wallpaper to its crop if it has one, resizes it to your screen size, saves that as `~/.cache/yurice/wallpaper-cache.jpg`, and copies it, a 256 pixel avatar, `colors.json`, `clock.json` (your 12 or 24 hour and seconds settings) , `cursor.json` (your cursor theme and size) and `shape.json` (whether box mode and transparent mode are on) into the shared folder. When your cursor theme isn't the default and doesn't live in a system icons folder, `Cursor.greeterSource` is its folder, and the script also copies it to `icons/<name>` there. A `.source` file next to it records the folder and its modification time, so later runs skip the copy unless the theme changed. A system theme removes the `icons` folder again. Each file is written under a temporary name and then renamed, so the greeter never reads half a file.

It runs one second after the last change to the wallpaper, the avatar, the colors, the clock settings or the cursor, so a burst of changes publishes once. The resized cache is reused by the wallpaper windows and the session intro, since a JPEG at screen size loads much faster than the original. A path file next to it remembers which wallpaper and crop it was made from, so it's only rebuilt when one of them changes. `WallpaperPublish.fileFor` only hands out the cache when it was made without a crop. A cropped copy can't be cut again into another screen's frame, so cropped wallpapers load from the original. The wallpaper windows bind their source to `fileFor`, so they move off the cache as soon as it stops matching. Otherwise the next crop would end its animation by decoding the cache again at a new size and find the picture of the last crop in it. The greeter shows the cropped copy with `PreserveAspectCrop`, which centers it the same way `fitFrame` centers a narrower screen's frame.

## The session intro and outro

When you log in, [`SessionIntro.qml`](../../config/quickshell/modules/wallpaper/SessionIntro.qml) covers every screen with a blurred, slightly zoomed-in copy of your wallpaper. Once the wallpaper has loaded on every screen, it sharpens and settles to its normal size, and then the cover fades away. It runs once per login. A marker file in `$XDG_RUNTIME_DIR` stops it from replaying when you reload the shell.

[`SessionOutro.qml`](../../config/quickshell/modules/wallpaper/SessionOutro.qml) is the reverse for logging out, powering off and rebooting from the power menu: a scrim fades in over every screen, and only when it's fully dark does `Session` quit niri or call `systemctl`. Chapter 20 covers the greeter and lock screen that share this look.

Next are the panels that drop down from the middle of the bar.
