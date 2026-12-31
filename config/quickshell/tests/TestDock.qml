pragma ComponentBehavior: Bound
import QtQuick
import qs.services

QtObject {
  readonly property var entries: ({
      firefox: {
        id: "firefox",
        name: "Firefox"
      },
      kitty: {
        id: "kitty",
        name: "kitty"
      },
      "org.telegram.desktop": {
        id: "org.telegram.desktop",
        name: "Telegram"
      }
    })

  function lookup(id) {
    return entries[id] ?? null;
  }

  function win(id, appId, extra) {
    return Object.assign({
      id: id,
      app_id: appId,
      is_focused: false,
      is_urgent: false
    }, extra ?? {});
  }

  function test_pinnedFirstThenRunning(t) {
    const apps = Dock.group(["firefox", "org.telegram.desktop"], [win(7, "kitty"), win(3, "firefox")], lookup);
    t.eq(apps.map(app => app.id), ["firefox", "org.telegram.desktop", "kitty"]);
    t.eq(apps.map(app => app.pinned), [true, true, false]);
    t.eq(apps[0].windows.map(w => w.id), [3]);
    t.eq(apps[1].windows, []);
  }

  function test_groupsWindowsOfOneApp(t) {
    const apps = Dock.group([], [win(5, "kitty"), win(2, "kitty", {
        is_focused: true
      })], lookup);
    t.eq(apps.length, 1);
    t.eq(apps[0].windows.map(w => w.id), [2, 5]);
    t.ok(apps[0].focused);
    t.ok(!apps[0].urgent);
  }

  function test_unknownAppsKeepTheirAppId(t) {
    const apps = Dock.group([], [win(1, "mystery"), win(2, null)], lookup);
    t.eq(apps.map(app => app.id), ["mystery", "window-2"]);
    t.eq(apps[0].entry, null);
  }

  function test_skipsMissingAndDuplicatePins(t) {
    const apps = Dock.group(["gone", "kitty", "kitty"], [], lookup);
    t.eq(apps.map(app => app.id), ["kitty"]);
  }

  function test_urgent(t) {
    const apps = Dock.group([], [win(1, "kitty", {
        is_urgent: true
      })], lookup);
    t.ok(apps[0].urgent);
  }

  function test_nextWindowCycles(t) {
    const windows = [win(1, "kitty"), win(2, "kitty"), win(3, "kitty")];
    t.eq(Dock.nextWindow(windows, null).id, 1);
    t.eq(Dock.nextWindow(windows, 1).id, 2);
    t.eq(Dock.nextWindow(windows, 3).id, 1);
    t.eq(Dock.nextWindow([], 1), null);
  }

  function test_pinReorderUnpin(t) {
    const before = Settings.values;
    Settings.values = Object.assign({}, before, {
      dockApps: ["a", "b"]
    });
    Dock.pin("c");
    t.eq(Settings.dockApps, ["a", "b", "c"]);
    Dock.pin("a");
    t.eq(Settings.dockApps, ["a", "b", "c"], "pinning twice is a no-op");
    Dock.reorder(["a", "c", "b"]);
    t.eq(Settings.dockApps, ["a", "c", "b"]);
    Dock.unpin("c");
    t.eq(Settings.dockApps, ["a", "b"]);
    Settings.set("dockApps", before.dockApps);
  }

  function test_movedTakesTheTargetsPlace(t) {
    t.eq(Dock.moved(["a", "b", "c"], "a", "c"), ["b", "c", "a"]);
    t.eq(Dock.moved(["a", "b", "c"], "c", "a"), ["c", "a", "b"]);
    t.eq(Dock.moved(["a", "b", "c"], "b", "b"), ["a", "b", "c"]);
    t.eq(Dock.moved(["a", "b"], "gone", "a"), ["a", "b"]);
    t.eq(Dock.moved(["a", "b"], "a", "gone"), ["a", "b"]);
  }

  function test_invalidSetting(t) {
    const before = Settings.values;
    Settings.values = Object.assign({}, before, {
      dockApps: ["kitty", 3, "", null]
    });
    t.eq(Settings.dockApps, ["kitty"]);
    Settings.values = Object.assign({}, before, {
      dockApps: "kitty"
    });
    t.eq(Settings.dockApps, []);
    Settings.values = before;
  }

  function test_panelRegistered(t) {
    t.ok(Panels.names.includes("dock"));
  }

  function test_currentWindowFallsBackToLastFocused(t) {
    const windows = [win(1, "kitty"), win(2, "kitty")];
    t.eq(Dock.currentWindow(windows, 2), 2, "niri reports no focus while the dock holds the keyboard");
    t.eq(Dock.currentWindow(windows, 9), null, "a window of another app doesn't count");
    t.eq(Dock.currentWindow([win(1, "kitty", {
        is_focused: true
      }), win(2, "kitty")], 2), 1, "niri's focus wins");
  }
}
