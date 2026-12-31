pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import QtQuick

Singleton {
  readonly property string defaultCursorTheme: "BreezeX-RosePine-Linux"
  readonly property int defaultCursorSize: 24
  readonly property int minCursorSize: 8
  readonly property int maxCursorSize: 96

  function validCursorTheme(name) {
    return typeof name === "string" && /^[^"\\\/\n\r\t]+$/.test(name) && name.trim() === name;
  }

  function cursorKdl(theme, size) {
    const name = validCursorTheme(theme) ? theme : defaultCursorTheme;
    const pixels = Number.isFinite(size) ? Math.round(Math.min(maxCursorSize, Math.max(minCursorSize, size))) : defaultCursorSize;
    return `cursor {\n  xcursor-theme "${name}"\n  xcursor-size ${pixels}\n}\n`;
  }

  function seg(icon, label, color) {
    return {
      icon: icon,
      label: label,
      color: color
    };
  }

  function timeFormat(clock24h, seconds) {
    if (clock24h)
      return seconds ? "HH:mm:ss" : "HH:mm";
    return seconds ? "h:mm:ss AP" : "h:mm AP";
  }

  function pick(value, steps, fallback) {
    for (const [threshold, result] of steps) {
      if (value >= threshold)
        return result;
    }
    return fallback;
  }

  function stackGap(item, vertical) {
    const parent = item?.parent;
    if (!parent || parent.spacing === undefined || parent.flow !== undefined || parent.columns !== undefined)
      return 0;
    const horizontalStack = parent.layoutDirection !== undefined;
    return vertical === horizontalStack ? 0 : parent.spacing;
  }

  function areaIn(item, ancestor) {
    let left = 0;
    let top = 0;
    let right = item.width;
    let bottom = item.height;
    for (let p = item; p && p !== ancestor; p = p.parent) {
      const originX = p.width * (p.transformOrigin % 3) / 2;
      const originY = p.height * Math.floor(p.transformOrigin / 3) / 2;
      left = p.x + originX + (left - originX) * p.scale;
      right = p.x + originX + (right - originX) * p.scale;
      top = p.y + originY + (top - originY) * p.scale;
      bottom = p.y + originY + (bottom - originY) * p.scale;
    }
    return Qt.rect(left, top, right - left, bottom - top);
  }

  function shownOpacity(item) {
    let opacity = 1;
    for (let p = item; p; p = p.parent) {
      if (!p.visible)
        return 0;
      opacity *= p.opacity;
    }
    return opacity;
  }

  function gridStep(from, to, columns) {
    const down = Math.sign(Math.floor(to / columns) - Math.floor(from / columns));
    const right = Math.sign(to % columns - from % columns);
    return down < 0 || right === 0 ? down * columns : right;
  }

  function sameItems(a, b) {
    return a.length === b.length && a.every((item, i) => item === b[i]);
  }

  function formatDuration(seconds) {
    const total = Math.max(0, Math.round(seconds / 60));
    const days = Math.floor(total / 1440);
    const hours = Math.floor(total % 1440 / 60);
    const minutes = total % 60;
    if (days > 0)
      return `${days}d ${hours}h ${minutes}m`;
    if (hours > 0)
      return `${hours}h ${minutes}m`;
    return `${minutes}m`;
  }

  function pixelSize(screen) {
    return screen ? Qt.size(screen.width * screen.devicePixelRatio, screen.height * screen.devicePixelRatio) : Qt.size(0, 0);
  }
}
