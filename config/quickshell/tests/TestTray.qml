pragma ComponentBehavior: Bound
import QtQuick
import qs.services

QtObject {
  function test_iconSourcesEmpty(t) {
    t.eq(Tray.iconSources(""), []);
    t.eq(Tray.iconSources(undefined), []);
  }

  function test_iconSourcesPathHint(t) {
    const sources = Tray.iconSources("image://icon/telegram-tray?path=/tmp/tg%20icons");
    t.eq(sources[0], "file:///tmp/tg%20icons/telegram-tray.png");
    t.eq(sources[1], "file:///tmp/tg%20icons/telegram-tray.svg");
    t.eq(sources[sources.length - 1], "image://icon/telegram-tray?path=/tmp/tg%20icons");
  }

  function test_iconSourcesAbsolute(t) {
    t.eq(Tray.iconSources("/opt/app/icon.png"), ["file:///opt/app/icon.png"]);
  }

  function test_iconSourcesUrl(t) {
    t.eq(Tray.iconSources("image://qsimage/steam/0"), ["image://qsimage/steam/0"]);
  }

  function test_name(t) {
    t.eq(Tray.name({
      title: "Telegram",
      tooltipTitle: "3 unread",
      id: "tg"
    }), "Telegram");
    t.eq(Tray.name({
      title: "",
      tooltipTitle: "",
      id: "steam"
    }), "steam");
    t.eq(Tray.name(null), "");
  }

  function test_islandOwnsPanel(t) {
    t.eq(Islands.owner("tray"), "tray");
    t.ok(Panels.names.includes("tray"));
  }
}
