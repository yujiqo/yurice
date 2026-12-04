pragma ComponentBehavior: Bound
import QtQuick

QtObject {
  id: root

  property var ids: []
  readonly property ListModel model: ListModel {}

  function indexOf(id) {
    for (let i = 0; i < model.count; i++) {
      if (model.get(i).itemId === id)
        return i;
    }
    return -1;
  }

  function sync() {
    for (let i = model.count - 1; i >= 0; i--) {
      if (!ids.includes(model.get(i).itemId))
        model.remove(i);
    }
    ids.forEach((id, i) => {
      const j = indexOf(id);
      if (j === -1)
        model.insert(i, {
          itemId: id
        });
      else if (j !== i)
        model.move(j, i, 1);
    });
  }

  onIdsChanged: sync()
  Component.onCompleted: sync()
}
