pragma ComponentBehavior: Bound
import QtQuick
import qs.components
import qs.services
import qs.theme

QtObject {
  id: root

  property Component scene: Item {
    property alias region: region
    property alias pill: pill
    width: 400
    height: 200

    Item {
      x: 20
      y: 10
      width: 200
      height: 100

      Rectangle {
        id: pill
        x: 5
        width: 100
        height: 30
        radius: 15
        transformOrigin: Item.Top
      }
    }

    BlurRegion {
      id: region
      target: pill
      radius: pill.radius
    }
  }

  function areaOf(region) {
    return [region.x, region.y, region.width, region.height];
  }

  function test_transparentModeFromSettings(t) {
    const before = Settings.values;
    for (const [stored, active] of [[undefined, false], [true, true], [false, false], ["yes", false]]) {
      Settings.values = Object.assign({}, before, {
        transparentMode: stored
      });
      t.eq([TransparentMode.active, Theme.transparent], [active, active], `stored=${stored}`);
      t.eq(JSON.parse(WallpaperPublish.shapeJson).transparentMode, active, `published, stored=${stored}`);
    }
    Settings.values = before;
  }

  function test_set(t) {
    const before = Settings.values;
    TransparentMode.set("transparent");
    t.eq(Settings.values.transparentMode, true);
    TransparentMode.set("solid");
    t.eq(Settings.values.transparentMode, undefined);
    Settings.values = before;
  }

  function test_surfaces(t) {
    const animated = Theme.glassAnimated;
    const before = Theme.transparent;
    Theme.glassAnimated = false;
    Theme.transparent = true;
    Theme.transparent = false;
    t.eq([Theme.panelSurface.a, Theme.cardSurface.a, Theme.blurred], [1, 1, false]);
    Theme.transparent = true;
    t.near(Theme.panelSurface.a, Theme.panelGlassOpacity, 0.01);
    t.near(Theme.cardSurface.a, Theme.cardGlassOpacity, 0.01);
    t.eq(Theme.blurred, true);
    Theme.transparent = before;
    Theme.glassAnimated = animated;
  }

  function test_areaInAncestor(t) {
    const item = scene.createObject(null);
    item.pill.parent.scale = 2;
    t.eq(Utility.areaIn(item.pill, item.pill.parent), Qt.rect(5, 0, 100, 30), "stops at the ancestor");
    t.eq(Utility.areaIn(item.pill, null), Qt.rect(-70, -40, 200, 60), "includes its scale");
    item.destroy();
  }

  function test_blurRegionFollowsItem(t) {
    const animated = Theme.glassAnimated;
    const before = Theme.transparent;
    Theme.glassAnimated = false;
    Theme.transparent = true;
    const item = scene.createObject(null);
    t.eq(areaOf(item.region), [26, 11, 98, 28]);
    item.pill.parent.x = 40;
    t.eq(areaOf(item.region), [46, 11, 98, 28], "parent moved");
    item.pill.scale = 0.5;
    t.eq(areaOf(item.region), [71, 11, 48, 13], "scaled from the top");
    item.region.offsetY = -20;
    t.eq(areaOf(item.region), [71, -9, 48, 13], "offset");
    item.pill.parent.opacity = 0.2;
    t.eq(areaOf(item.region), [0, 0, 0, 0], "faded out");
    item.pill.parent.opacity = 1;
    Theme.transparent = false;
    t.eq(areaOf(item.region), [0, 0, 0, 0], "solid");
    item.destroy();
    Theme.transparent = before;
    Theme.glassAnimated = animated;
  }
}
