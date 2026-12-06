pragma ComponentBehavior: Bound
import QtQuick
import qs.components
import qs.services

QtObject {
  function test_validCursorTheme(t) {
    t.ok(Utility.validCursorTheme("GoogleDot-Blue"));
    t.ok(Utility.validCursorTheme("Bibata Modern Ice"));
    t.ok(!Utility.validCursorTheme(""));
    t.ok(!Utility.validCursorTheme(" padded "));
    t.ok(!Utility.validCursorTheme('quo"te'));
    t.ok(!Utility.validCursorTheme("back\\slash"));
    t.ok(!Utility.validCursorTheme("../escape"));
    t.ok(!Utility.validCursorTheme("two\nlines"));
    t.ok(!Utility.validCursorTheme(undefined));
    t.ok(!Utility.validCursorTheme(42));
  }

  function test_cursorKdl(t) {
    t.eq(Utility.cursorKdl("Adwaita", 24), 'cursor {\n  xcursor-theme "Adwaita"\n  xcursor-size 24\n}\n');
    t.eq(Utility.cursorKdl('evil"}', 24), 'cursor {\n  xcursor-theme "GoogleDot-Blue"\n  xcursor-size 24\n}\n');
    t.eq(Utility.cursorKdl(undefined, undefined), 'cursor {\n  xcursor-theme "GoogleDot-Blue"\n  xcursor-size 15\n}\n');
    t.eq(Utility.cursorKdl("Adwaita", 1), 'cursor {\n  xcursor-theme "Adwaita"\n  xcursor-size 8\n}\n');
    t.eq(Utility.cursorKdl("Adwaita", 500), 'cursor {\n  xcursor-theme "Adwaita"\n  xcursor-size 96\n}\n');
    t.eq(Utility.cursorKdl("Adwaita", "24"), 'cursor {\n  xcursor-theme "Adwaita"\n  xcursor-size 15\n}\n');
    t.eq(Utility.cursorKdl("Adwaita", 23.6), 'cursor {\n  xcursor-theme "Adwaita"\n  xcursor-size 24\n}\n');
  }

  function test_parseThemes(t) {
    const text = "GoogleDot-Blue\tGoogleDot-Blue\tsystem\n\nmine\t\tuser\nAdwaita\tAdwaita\tsystem\nAdwaita\tCopy\tuser\nbad\"name\tBad\tsystem\n";
    t.eq(Cursor.parseThemes(text), [
      {
        id: "Adwaita",
        name: "Adwaita",
        system: true
      },
      {
        id: "GoogleDot-Blue",
        name: "GoogleDot-Blue",
        system: true
      },
      {
        id: "mine",
        name: "mine",
        system: false
      }
    ]);
    t.eq(Cursor.parseThemes(""), []);
    t.eq(Cursor.parseThemes(undefined), []);
  }

  function test_nextSize(t) {
    t.eq(Cursor.nextSize(15, 1), 18);
    t.eq(Cursor.nextSize(15, -1), 12);
    t.eq(Cursor.nextSize(12, -1), 12);
    t.eq(Cursor.nextSize(48, 1), 48);
    t.eq(Cursor.nextSize(20, 1), 24);
    t.eq(Cursor.nextSize(20, -1), 18);
    t.eq(Cursor.nextSize(96, -1), 48);
  }

  function test_setThemeRejectsUnknown(t) {
    const before = Settings.values.cursorTheme;
    Cursor.setTheme("definitely-not-installed");
    t.eq(Settings.values.cursorTheme, before);
  }
}
