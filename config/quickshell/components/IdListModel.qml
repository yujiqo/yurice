pragma ComponentBehavior: Bound
import QtQuick

QtObject {
  id: root

  property var ids: []
  property bool holdLeaving: false
  property bool synced: false
  readonly property ListModel model: ListModel {}

  function indexOf(id) {
    for (let i = 0; i < model.count; i++) {
      if (model.get(i).itemId === id)
        return i;
    }
    return -1;
  }

  function release(id) {
    const i = indexOf(id);
    if (i !== -1 && model.get(i).leaving)
      model.remove(i);
  }

  function sync() {
    for (let i = model.count - 1; i >= 0; i--) {
      const row = model.get(i);
      if (ids.includes(row.itemId)) {
        if (row.leaving)
          model.setProperty(i, "leaving", false);
      } else if (!holdLeaving) {
        model.remove(i);
      } else if (!row.leaving) {
        model.setProperty(i, "leaving", true);
      }
    }
    let position = 0;
    ids.forEach(id => {
      while (position < model.count && model.get(position).leaving)
        position++;
      const j = indexOf(id);
      if (j === -1)
        model.insert(position, {
          itemId: id,
          leaving: false,
          entering: synced
        });
      else if (j !== position)
        model.move(j, position, 1);
      position++;
    });
    synced = true;
  }

  onIdsChanged: sync()
  Component.onCompleted: sync()
}
