import QtQuick
import qs.components

QtObject {
  function test_seg(t) {
    t.eq(Utility.seg("wifi", "Home", "#fff"), {
      icon: "wifi",
      label: "Home",
      color: "#fff"
    });
  }

  function test_timeFormat(t) {
    t.eq(Utility.timeFormat(true, false), "HH:mm");
    t.eq(Utility.timeFormat(true, true), "HH:mm:ss");
    t.eq(Utility.timeFormat(false, false), "h:mm AP");
    t.eq(Utility.timeFormat(false, true), "h:mm:ss AP");
  }

  function test_pick(t) {
    const steps = [[80, "high"], [40, "mid"]];
    t.eq(Utility.pick(90, steps, "low"), "high");
    t.eq(Utility.pick(80, steps, "low"), "high");
    t.eq(Utility.pick(79, steps, "low"), "mid");
    t.eq(Utility.pick(40, steps, "low"), "mid");
    t.eq(Utility.pick(39, steps, "low"), "low");
  }

  function test_gridStep(t) {
    const walk = (from, to, columns) => {
      const path = [];
      for (let i = from; i !== to && path.length < 20; )
        path.push(i += Utility.gridStep(i, to, columns));
      return path;
    };
    t.eq(walk(5, 5, 4), []);
    t.eq(walk(0, 1, 4), [1]);
    t.eq(walk(6, 4, 4), [5, 4]);
    t.eq(walk(0, 9, 4), [1, 5, 9]);
    t.eq(walk(3, 9, 4), [2, 1, 5, 9], "moves sideways before going down into a short last row");
    t.eq(walk(9, 3, 4), [5, 1, 2, 3], "leaves a short last row before moving sideways");
    t.eq(walk(0, 2, 1), [1, 2]);
  }

  function test_sameItems(t) {
    t.ok(Utility.sameItems([], []));
    t.ok(Utility.sameItems([1, "a"], [1, "a"]));
    t.ok(!Utility.sameItems([1, 2], [2, 1]));
    t.ok(!Utility.sameItems([1], [1, 1]));
  }

  function test_stackGap(t) {
    const column = Qt.createQmlObject("import QtQuick; Column { spacing: 14; Item {} }", this);
    const row = Qt.createQmlObject("import QtQuick; Row { spacing: 6; Item {} }", this);
    const flow = Qt.createQmlObject("import QtQuick; Flow { spacing: 6; Item {} }", this);
    const plain = Qt.createQmlObject("import QtQuick; Item { Item {} }", this);
    t.eq(Utility.stackGap(column.children[0], true), 14);
    t.eq(Utility.stackGap(column.children[0], false), 0);
    t.eq(Utility.stackGap(row.children[0], false), 6);
    t.eq(Utility.stackGap(row.children[0], true), 0);
    t.eq(Utility.stackGap(flow.children[0], false), 0);
    t.eq(Utility.stackGap(plain.children[0], true), 0);
    t.eq(Utility.stackGap(null, true), 0);
    for (const item of [column, row, flow, plain])
      item.destroy();
  }
}
