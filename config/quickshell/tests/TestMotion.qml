pragma ComponentBehavior: Bound
import QtQuick
import qs.services

QtObject {
  function test_kdlFor(t) {
    t.eq(Motion.kdlFor("easing"), "animations {\n}\n");
    t.eq(Motion.kdlFor("bogus"), "animations {\n}\n");
    const spring = "    spring damping-ratio=0.7 stiffness=800 epsilon=0.0001\n";
    const blocks = ["workspace-switch", "window-open", "horizontal-view-movement", "window-movement", "window-resize", "overview-open-close"].map(name => `  ${name} {\n${spring}  }\n`);
    t.eq(Motion.kdlFor("spring"), `animations {\n${blocks.join("")}}\n`);
  }

  function test_presetFromSettings(t) {
    const before = Settings.values;
    const cases = [[undefined, "easing"], ["spring", "spring"], ["easing", "easing"], ["bouncy", "easing"]];
    for (const [stored, preset] of cases) {
      Settings.values = Object.assign({}, before, {
        animationPreset: stored
      });
      t.eq(Settings.animationPreset, preset, `stored=${stored}`);
      t.eq(JSON.parse(WallpaperPublish.motionJson), {
        animationPreset: preset
      }, `stored=${stored}`);
    }
    Settings.values = before;
  }
}
