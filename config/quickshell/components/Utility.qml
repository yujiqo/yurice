pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import QtQuick

Singleton {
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
