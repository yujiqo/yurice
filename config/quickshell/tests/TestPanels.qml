import QtQuick
import qs.services

QtObject {
  function test_openCloseToggle(t) {
    Panels.close();
    Panels.open("bogus");
    t.eq(Panels.name, "");
    Panels.open("theme");
    t.eq(Panels.name, "theme");
    t.ok(Panels.isOpen);
    Panels.toggle("theme");
    t.eq(Panels.name, "");
    Panels.toggle("calendar");
    Panels.toggle("weather");
    t.eq(Panels.name, "weather");
    Panels.close();
  }

  function test_resourcesPanel(t) {
    Panels.close();
    Panels.open("resources");
    t.eq(Panels.name, "resources");
    t.eq(Islands.owner("resources"), "resources");
    Panels.close();
  }

  function test_sessionToggle(t) {
    Session.close();
    Session.toggle();
    t.ok(Session.isOpen);
    Session.toggle();
    t.ok(!Session.isOpen);
  }

  function test_launcherToggle(t) {
    Launcher.close();
    Launcher.toggle();
    t.eq(Launcher.mode, "launcher");
    Launcher.calcQuery = "1+1";
    Launcher.toggle();
    t.eq([Launcher.mode, Launcher.calcQuery], ["", ""]);
  }

  function test_launcherSwitchesModes(t) {
    Launcher.close();
    Launcher.toggle();
    Launcher.toggleClipboard();
    t.eq(Launcher.mode, "clipboard");
    Launcher.toggle();
    t.eq(Launcher.mode, "launcher");
    Launcher.close();
  }
}
