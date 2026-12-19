pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.theme

QtObject {
  function test_kdlFor(t) {
    t.eq(BoxMode.kdlFor(false), "window-rule {\n}\n");
    t.eq(BoxMode.kdlFor(true), "window-rule {\n  geometry-corner-radius 0\n}\n");
  }

  function test_boxModeFromSettings(t) {
    const before = Settings.values;
    const cases = [[undefined, false], [true, true], [false, false], ["yes", false]];
    for (const [stored, boxy] of cases) {
      Settings.values = Object.assign({}, before, {
        boxMode: stored
      });
      t.eq([Settings.boxMode, BoxMode.active, Theme.boxy], [boxy, boxy, boxy], `stored=${stored}`);
      t.eq(BoxMode.nvimBorder, boxy ? "single\n" : "rounded\n", `stored=${stored}`);
      t.eq(JSON.parse(WallpaperPublish.shapeJson), {
        boxMode: boxy
      }, `stored=${stored}`);
    }
    Settings.values = before;
  }

  function test_set(t) {
    const before = Settings.values;
    BoxMode.set("box");
    t.eq(Settings.values.boxMode, true);
    BoxMode.set("rounded");
    t.eq(Settings.values.boxMode, undefined);
    Settings.values = before;
  }

  function test_corner(t) {
    const before = Theme.boxy;
    Theme.boxy = false;
    t.eq(Theme.corner(12), 12);
    Theme.boxy = true;
    t.eq(Theme.corner(12), 0);
    Theme.boxy = before;
  }
}
