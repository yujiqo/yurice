pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  property var crops: ({})
  property bool loaded: false
  property string editing: ""
  readonly property var knownRatios: [[16, 9], [16, 10], [4, 3], [5, 4], [3, 2], [32, 9], [1, 1], [9, 16], [10, 16], [3, 4], [4, 5], [2, 3]]

  function cropOf(path) {
    return crops[path] ?? null;
  }

  function set(path, crop) {
    if (!crop && !cropOf(path))
      return;
    const next = Object.assign({}, crops);
    if (crop)
      next[path] = {
        x: crop.x,
        y: crop.y,
        w: crop.w,
        h: crop.h
      };
    else
      delete next[path];
    crops = next;
    cropFile.setText(JSON.stringify(next, null, 2));
  }

  function move(from, to) {
    const crop = cropOf(from);
    if (!crop)
      return;
    set(from, null);
    set(to, crop);
  }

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

  function frameFor(path, pixelSize) {
    const image = Wallpapers.resolutions[path];
    const measured = image?.w > 0 && image?.h > 0 && pixelSize.width > 0 && pixelSize.height > 0;
    const crop = cropOf(path) ?? (measured ? placeFrame(image, pixelSize.width / pixelSize.height, 0.5, 0.5, 1) : null);
    const frame = fitFrame(crop, image, pixelSize);
    if (!frame)
      return null;
    const scale = Math.min(pixelSize.width / (frame.w * image.w), 1);
    frame.sourceSize = Qt.size(Math.round(image.w * scale), Math.round(image.h * scale));
    return frame;
  }

  function ratioLabel(ratio) {
    const known = knownRatios.find(([w, h]) => Math.abs(w / h - ratio) / ratio < 0.01);
    if (known)
      return `${known[0]}:${known[1]}`;
    return ratio >= 1 ? `${ratio.toFixed(2)}:1` : `1:${(1 / ratio).toFixed(2)}`;
  }

  function screenRatios(screens) {
    const sorted = screens.filter(s => s.width > 0 && s.height > 0).map(s => ({
          name: s.name,
          ratio: s.width / s.height
        })).sort((a, b) => b.ratio - a.ratio);
    const groups = [];
    for (const s of sorted) {
      const last = groups[groups.length - 1];
      if (last && (last.ratio - s.ratio) / last.ratio < 0.01)
        last.names.push(s.name);
      else
        groups.push({
          ratio: s.ratio,
          label: ratioLabel(s.ratio),
          names: [s.name]
        });
    }
    return groups;
  }

  function largestFrame(image, ratio) {
    return {
      w: Math.min(1, image.h * ratio / image.w),
      h: Math.min(1, image.w / (ratio * image.h))
    };
  }

  function placeFrame(image, ratio, centerX, centerY, scale) {
    const largest = largestFrame(image, ratio);
    const w = largest.w * scale;
    const h = largest.h * scale;
    return {
      x: Math.min(Math.max(centerX - w / 2, 0), 1 - w),
      y: Math.min(Math.max(centerY - h / 2, 0), 1 - h),
      w: w,
      h: h
    };
  }

  function isDefault(crop, image, ratio) {
    const largest = largestFrame(image, ratio);
    const near = (a, b) => Math.abs(a - b) < 0.001;
    return near(crop.w, largest.w) && near(crop.h, largest.h) && near(crop.x, (1 - crop.w) / 2) && near(crop.y, (1 - crop.h) / 2);
  }

  function magickCrop(frame) {
    if (!frame)
      return "";
    const f = value => value.toFixed(6);
    return `%[fx:round(w*${f(frame.w)})]x%[fx:round(h*${f(frame.h)})]+%[fx:round(w*${f(frame.x)})]+%[fx:round(h*${f(frame.y)})]`;
  }

  function key(path) {
    const crop = magickCrop(cropOf(path));
    return crop === "" ? path : `${path}|${crop}`;
  }

  function readCrops() {
    try {
      crops = JSON.parse(cropFile.text()) ?? {};
    } catch (e) {
      crops = {};
    }
    loaded = true;
  }

  FileView {
    id: cropFile
    path: Paths.state + "/wallpaper-crops.json"
    blockWrites: true
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.readCrops()
    onLoadFailed: {
      root.crops = {};
      root.loaded = true;
    }
  }
}
