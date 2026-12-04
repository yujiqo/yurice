pragma ComponentBehavior: Bound
import QtQuick
import qs.components

QtObject {
  id: root

  property IdListModel list: IdListModel {}
  property var events: []

  readonly property Connections watcher: Connections {
    target: root.list.model
    function onRowsInserted() {
      root.events = root.events.concat(["insert"]);
    }
    function onRowsRemoved() {
      root.events = root.events.concat(["remove"]);
    }
    function onRowsMoved() {
      root.events = root.events.concat(["move"]);
    }
  }

  function contents() {
    const result = [];
    for (let i = 0; i < list.model.count; i++)
      result.push(list.model.get(i).itemId);
    return result;
  }

  function test_followsIds(t) {
    list.ids = ["a", "b", "c"];
    t.eq(contents(), ["a", "b", "c"]);
    list.ids = ["c", "a", "d"];
    t.eq(contents(), ["c", "a", "d"]);
    list.ids = [];
    t.eq(contents(), []);
  }

  function test_reorderIsAMove(t) {
    list.ids = ["a", "b", "c"];
    events = [];
    list.ids = ["a", "c", "b"];
    t.eq(contents(), ["a", "c", "b"]);
    t.eq(events, ["move"], "rows are moved, not rebuilt");
  }

  function test_sameIdsDoNothing(t) {
    list.ids = ["a", "b"];
    events = [];
    list.ids = ["a", "b"];
    t.eq(events, []);
    list.ids = [];
  }
}
