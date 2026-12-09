pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import qs.theme

Item {
  id: root

  property var values: []
  property color color: Theme.primary
  property int capacity: Theme.resourceHistory

  readonly property real inset: Theme.sparklineStroke / 2
  readonly property var points: {
    const step = width / Math.max(1, capacity - 1);
    const start = capacity - values.length;
    const span = height - inset * 2;
    return values.map((value, index) => Qt.point((start + index) * step, inset + span * (1 - Math.max(0, Math.min(100, value)) / 100)));
  }
  readonly property var area: points.length > 1 ? [Qt.point(points[0].x, height)].concat(points, [Qt.point(width, height)]) : []

  implicitWidth: 200
  implicitHeight: Theme.sparklineHeight

  Shape {
    anchors.fill: parent
    visible: root.points.length > 1
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeWidth: 0
      strokeColor: "transparent"
      fillColor: Qt.alpha(root.color, Theme.sparklineFill)

      PathPolyline {
        path: root.area
      }
    }

    ShapePath {
      strokeWidth: Theme.sparklineStroke
      strokeColor: root.color
      fillColor: "transparent"
      joinStyle: ShapePath.RoundJoin
      capStyle: ShapePath.RoundCap

      PathPolyline {
        path: root.points
      }
    }
  }
}
