pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import QtQuick
import qs.components

Singleton {
  id: root

  readonly property var pinned: Settings.dockApps
  readonly property var windowList: Object.values(Niri.windows)
  readonly property var apps: {
    DesktopEntries.applications.values.length;
    return group(pinned, windowList, entryFor);
  }
  readonly property var appsById: {
    const map = {};
    for (const app of apps)
      map[app.id] = app;
    return map;
  }
  readonly property var pinnedApps: apps.filter(app => app.pinned)
  readonly property int pinnedCount: pinnedApps.length
  readonly property bool hasRunningAfterPinned: pinnedCount > 0 && apps.length > pinnedCount
  property int lastFocused: -1

  function entryFor(id) {
    if (!id)
      return null;
    return DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id) ?? null;
  }

  function group(pinnedIds, windows, lookup) {
    const result = [];
    const byKey = {};
    for (const id of pinnedIds) {
      if (byKey[id])
        continue;
      const app = {
        id: id,
        entry: lookup(id),
        pinned: true,
        windows: []
      };
      if (!app.entry)
        continue;
      byKey[id] = app;
      result.push(app);
    }
    const sorted = windows.slice().sort((a, b) => a.id - b.id);
    for (const w of sorted) {
      const entry = lookup(w.app_id);
      const key = entry?.id ?? w.app_id ?? `window-${w.id}`;
      if (!byKey[key]) {
        byKey[key] = {
          id: key,
          entry: entry,
          pinned: false,
          windows: []
        };
        result.push(byKey[key]);
      }
      byKey[key].windows.push(w);
    }
    return result.map(app => Object.assign(app, {
        focused: app.windows.some(w => w.is_focused),
        urgent: app.windows.some(w => w.is_urgent)
      }));
  }

  function nextWindow(windows, focusedId) {
    if (windows.length === 0)
      return null;
    const index = windows.findIndex(w => w.id === focusedId);
    return windows[(index + 1) % windows.length];
  }

  function name(app) {
    return app?.entry?.name || app?.windows?.[0]?.app_id || app?.id || "";
  }

  function iconSources(app) {
    const icon = app?.entry?.icon ?? "";
    const appId = app?.windows?.[0]?.app_id ?? "";
    return [Launcher.iconFor(icon), Launcher.iconFor(appId)].filter((source, index, all) => source !== "" && all.indexOf(source) === index);
  }

  function isPinned(id) {
    return pinned.includes(id);
  }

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

  function launch(app) {
    app?.entry?.execute();
  }

  function pin(id) {
    if (!isPinned(id))
      Settings.set("dockApps", pinned.concat([id]));
  }

  function unpin(id) {
    const rest = pinned.filter(other => other !== id);
    Settings.set("dockApps", rest.length > 0 ? rest : undefined);
  }

  function togglePin(app) {
    if (!app?.entry)
      return;
    if (isPinned(app.id))
      unpin(app.id);
    else
      pin(app.id);
  }

  function moved(ids, id, targetId) {
    const target = ids.indexOf(targetId);
    if (target < 0 || !ids.includes(id))
      return ids;
    const next = ids.filter(other => other !== id);
    next.splice(target, 0, id);
    return next;
  }

  function reorder(ids) {
    if (!Utility.sameItems(ids, pinned))
      Settings.set("dockApps", ids);
  }
}
