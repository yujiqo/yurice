pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Services.SystemTray
import QtQuick

Singleton {
  id: root

  readonly property var items: (SystemTray.items.values ?? []).filter(item => item).sort((a, b) => Number(needsAttention(b)) - Number(needsAttention(a)))
  readonly property int count: items.length
  readonly property bool available: count > 0
  readonly property int attentionCount: items.filter(needsAttention).length

  function needsAttention(item) {
    return item?.status === Status.NeedsAttention;
  }

  function name(item) {
    return item?.title || item?.tooltipTitle || item?.id || "";
  }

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

  function activate(item) {
    if (item?.onlyMenu)
      return;
    item?.activate();
  }

  function secondaryActivate(item) {
    item?.secondaryActivate();
  }

  function scroll(item, delta, horizontal) {
    item?.scroll(delta, horizontal);
  }
}
