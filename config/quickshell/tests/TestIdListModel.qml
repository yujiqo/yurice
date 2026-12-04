pragma ComponentBehavior: Bound
import QtQuick
import qs.components

QtObject {
  id: root

  property IdListModel list: IdListModel {}
  property IdListModel held: IdListModel {
    holdLeaving: true
  }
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

  function heldRows() {
    const result = [];
    for (let i = 0; i < held.model.count; i++) {
      const row = held.model.get(i);
      result.push(row.itemId + (row.leaving ? "-" : ""));
    }
    return result;
  }

  function test_holdLeavingKeepsRowsUntilReleased(t) {
    held.ids = ["a", "b", "c"];
    held.ids = ["a", "c"];
    t.eq(heldRows(), ["a", "b-", "c"], "removed row stays, marked leaving");
    held.ids = ["a", "c", "d"];
    t.eq(heldRows(), ["a", "b-", "c", "d"], "new rows are placed around leaving ones");
    held.release("b");
    t.eq(heldRows(), ["a", "c", "d"]);
    held.release("a");
    t.eq(heldRows(), ["a", "c", "d"], "release ignores rows that aren't leaving");
    held.ids = [];
    held.ids = ["c"];
    t.eq(heldRows(), ["a-", "c", "d-"], "a row that comes back stops leaving");
    held.release("a");
    held.release("d");
    held.ids = [];
    held.release("c");
  }

  function test_enteringMarksRowsAddedLater(t) {
    const fresh = Qt.createQmlObject('import qs.components; IdListModel { ids: ["a"] }', root);
    fresh.ids = ["a", "b"];
    t.eq([fresh.model.get(0).entering, fresh.model.get(1).entering], [false, true], "only rows after the first sync enter");
    fresh.destroy();
  }
}
