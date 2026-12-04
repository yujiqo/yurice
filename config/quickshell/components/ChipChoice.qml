pragma ComponentBehavior: Bound
import QtQuick

Flow {
  id: root

  property var options: []
  property var current
  signal selected(var value)

  width: parent ? parent.width : implicitWidth
  spacing: 6

  Repeater {
    model: root.options

    Chip {
      required property var modelData

      function keyAdjust(direction) {
        const values = root.options.map(o => o.value);
        const index = values.indexOf(root.current);
        const next = values[Math.max(0, Math.min(values.length - 1, index + direction))];
        if (next !== undefined && next !== root.current)
          root.selected(next);
      }

      icon: modelData.icon ?? ""
      text: modelData.label
      selected: root.current === modelData.value
      onClicked: root.selected(modelData.value)
    }
  }
}
