pragma ComponentBehavior: Bound
import QtQuick
import qs.components
import qs.services

QtObject {
  function test_validCursorTheme(t) {
    t.ok(Utility.validCursorTheme("BreezeX-RosePine-Linux"));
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
    t.eq(Utility.cursorKdl('evil"}', 24), 'cursor {\n  xcursor-theme "BreezeX-RosePine-Linux"\n  xcursor-size 24\n}\n');
    t.eq(Utility.cursorKdl(undefined, undefined), 'cursor {\n  xcursor-theme "BreezeX-RosePine-Linux"\n  xcursor-size 24\n}\n');
    t.eq(Utility.cursorKdl("Adwaita", 1), 'cursor {\n  xcursor-theme "Adwaita"\n  xcursor-size 8\n}\n');
    t.eq(Utility.cursorKdl("Adwaita", 500), 'cursor {\n  xcursor-theme "Adwaita"\n  xcursor-size 96\n}\n');
    t.eq(Utility.cursorKdl("Adwaita", "48"), 'cursor {\n  xcursor-theme "Adwaita"\n  xcursor-size 24\n}\n');
    t.eq(Utility.cursorKdl("Adwaita", 23.6), 'cursor {\n  xcursor-theme "Adwaita"\n  xcursor-size 24\n}\n');
  }

  function test_parseThemes(t) {
    const text = "Oxygen_White\tOxygen White\tsystem\t48,24,72,24\t/icons/Oxygen_White\n\nmine\t\tuser\t\t/home/me/.icons/mine\nAdwaita\tAdwaita\tsystem\t24,x,-3,30\nAdwaita\tCopy\tuser\t96\t/elsewhere\nbad\"name\tBad\tsystem\t24\t/icons/bad\n";
    t.eq(Cursor.parseThemes(text), [
      {
        id: "Adwaita",
        name: "Adwaita",
        system: true,
        sizes: [24, 30],
        path: ""
      },
      {
        id: "mine",
        name: "mine",
        system: false,
        sizes: [],
        path: "/home/me/.icons/mine"
      },
      {
        id: "Oxygen_White",
        name: "Oxygen White",
        system: true,
        sizes: [24, 48, 72],
        path: "/icons/Oxygen_White"
      }
    ]);
    t.eq(Cursor.parseThemes(""), []);
    t.eq(Cursor.parseThemes(undefined), []);
  }

  function test_nearestSize(t) {
    const oxygen = [24, 48, 72];
    t.eq(Cursor.nearestSize(oxygen, 12), 24);
    t.eq(Cursor.nearestSize(oxygen, 24), 24);
    t.eq(Cursor.nearestSize(oxygen, 40), 48);
    t.eq(Cursor.nearestSize(oxygen, 60), 48);
    t.eq(Cursor.nearestSize(oxygen, 61), 72);
    t.eq(Cursor.nearestSize(oxygen, 500), 72);
    t.eq(Cursor.nearestSize([32], 8), 32);
  }

  function test_nextSize(t) {
    const oxygen = [24, 48, 72];
    t.eq(Cursor.nextSize(oxygen, 24, 1), 48);
    t.eq(Cursor.nextSize(oxygen, 48, 1), 72);
    t.eq(Cursor.nextSize(oxygen, 72, 1), 72);
    t.eq(Cursor.nextSize(oxygen, 48, -1), 24);
    t.eq(Cursor.nextSize(oxygen, 24, -1), 24);
    t.eq(Cursor.nextSize(oxygen, 12, 1), 48);
    t.eq(Cursor.nextSize([32], 32, 1), 32);
    t.eq(Cursor.nextSize([32], 32, -1), 32);
  }

  function test_removable(t) {
    t.ok(Cursor.removable({
      path: Cursor.userIcons + "/Bibata"
    }));
    t.ok(Cursor.removable({
      path: Paths.home + "/.icons/Bibata"
    }));
    t.ok(!Cursor.removable({
      path: "/usr/share/icons/Adwaita"
    }));
    t.ok(!Cursor.removable({
      path: Paths.home + "/.nix-profile/share/icons/Oxygen_White"
    }));
    t.ok(!Cursor.removable({
      path: Cursor.userIcons
    }));
    t.ok(!Cursor.removable(null));
  }

  function test_removeIgnoresSystemThemes(t) {
    const before = Settings.values.cursorTheme;
    Cursor.remove("definitely-not-installed");
    t.eq(Settings.values.cursorTheme, before);
  }

  function test_renameProblem(t) {
    t.eq(Cursor.renameProblem("Linux", ""), "Enter a name");
    t.eq(Cursor.renameProblem("Linux", "   "), "Enter a name");
    t.eq(Cursor.renameProblem("Linux", "Reimu"), "");
    t.eq(Cursor.renameProblem("Linux", "  Reimu Hakurei  "), "");
    t.eq(Cursor.renameProblem("Linux", "Linux"), "");
    t.eq(Cursor.renameProblem("Linux", "a/b"), "Names can't contain quotes, slashes or backslashes");
    t.eq(Cursor.renameProblem("Linux", 'say "hi"'), "Names can't contain quotes, slashes or backslashes");
    t.eq(Cursor.renameProblem("Linux", "back\\slash"), "Names can't contain quotes, slashes or backslashes");
    if (Cursor.themes.length > 0)
      t.eq(Cursor.renameProblem("Linux", Cursor.themes[0].id), "Another theme already has this name");
  }

  function test_renameIgnoresSystemThemes(t) {
    Cursor.rename("definitely-not-installed", "Something");
    t.ok(!Cursor.renaming);
  }

  function test_setThemeRejectsUnknown(t) {
    const before = Settings.values.cursorTheme;
    Cursor.setTheme("definitely-not-installed");
    t.eq(Settings.values.cursorTheme, before);
  }
}
