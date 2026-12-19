pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  property int year: Clock.date.getFullYear()
  property int month: Clock.date.getMonth()

  readonly property var shownParts: transition.shown !== "" ? transition.shown.split("-").map(Number) : [year, month]
  readonly property int shownYear: shownParts[0]
  readonly property int shownMonth: shownParts[1]
  readonly property int offset: (new Date(shownYear, shownMonth, 1).getDay() + 6) % 7
  readonly property int daysInMonth: new Date(shownYear, shownMonth + 1, 0).getDate()
  readonly property int cellCount: Math.ceil((offset + daysInMonth) / 7) * 7
  readonly property real cellWidth: width / 7
  readonly property bool showingToday: year === Clock.date.getFullYear() && month === Clock.date.getMonth()

  property real wheelDelta: 0

  function goTo(y, m) {
    const delta = (y - year) * 12 + (m - month);
    if (delta === 0)
      return;
    transition.vertical = Math.abs(delta) >= 12;
    year = y;
    month = m;
  }

  function shift(months) {
    const d = new Date(year, month + months, 1);
    goTo(d.getFullYear(), d.getMonth());
  }

  function today() {
    goTo(Clock.date.getFullYear(), Clock.date.getMonth());
  }

  TabTransition {
    id: transition
    current: root.year + "-" + root.month
    rank: key => {
      const parts = key.split("-").map(Number);
      return parts[0] * 12 + parts[1];
    }
  }

  spacing: Theme.menuGap

  WheelHandler {
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
      root.wheelDelta += event.inverted ? event.angleDelta.y : -event.angleDelta.y;
      while (root.wheelDelta >= 120) {
        root.wheelDelta -= 120;
        root.shift(1);
      }
      while (root.wheelDelta <= -120) {
        root.wheelDelta += 120;
        root.shift(-1);
      }
    }
  }

  Item {
    width: parent.width
    height: 44

    Row {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter

      IconButton {
        icon: "keyboard_double_arrow_left"
        onClicked: root.shift(-12)
      }

      IconButton {
        icon: "chevron_left"
        onClicked: root.shift(-1)
      }
    }

    Rectangle {
      readonly property bool active: titleMouse.containsMouse && !root.showingToday

      anchors.centerIn: parent
      width: Math.max(monthMetrics.width, hintMetrics.width) + 24
      height: 34
      radius: Theme.corner(height / 2)
      color: active ? Theme.surfaceContainerHigh : "transparent"
      activeFocusOnTab: !root.showingToday

      function keyActivate() {
        root.today();
      }

      FocusRing {}

      Behavior on width {
        NumberAnimation {
          duration: Theme.animResize
          easing.type: Theme.easeOut
          easing.overshoot: Theme.easeOvershoot
        }
      }
      Behavior on color {
        ColorAnimation {
          duration: Theme.animHover
        }
      }

      TextMetrics {
        id: monthMetrics
        font.family: Theme.labelFont
        font.pixelSize: Theme.menuHeaderSize
        text: Qt.locale().standaloneMonthName(root.shownMonth) + " " + root.shownYear
      }

      TextMetrics {
        id: hintMetrics
        font.family: Theme.labelFont
        font.pixelSize: Theme.menuHeaderSize
        text: "Back to today"
      }

      Item {
        id: morph

        property real progress: parent.active ? 1 : 0

        anchors.fill: parent
        clip: true

        Behavior on progress {
          NumberAnimation {
            duration: Theme.animMove
            easing.type: Theme.easePop
            easing.overshoot: 1.2
          }
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          y: (parent.height - height) / 2 - morph.progress * parent.height * 0.6
          opacity: (1 - Math.min(1, morph.progress * 1.5)) * transition.fade
          transform: Translate {
            x: transition.slideX * 0.5
            y: transition.slideY * 0.5
          }
          scale: 1 - morph.progress * 0.15
          text: monthMetrics.text
          color: root.showingToday ? Theme.text : Theme.primary
          font: monthMetrics.font
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          y: (parent.height - height) / 2 + (1 - morph.progress) * parent.height * 0.6
          opacity: Math.max(0, morph.progress * 1.5 - 0.5)
          scale: 0.85 + morph.progress * 0.15
          text: hintMetrics.text
          color: Theme.primary
          font: hintMetrics.font
        }
      }

      MouseArea {
        id: titleMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.showingToday ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: root.today()
      }
    }

    Row {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter

      IconButton {
        icon: "chevron_right"
        onClicked: root.shift(1)
      }

      IconButton {
        icon: "keyboard_double_arrow_right"
        onClicked: root.shift(12)
      }
    }
  }

  Row {
    Repeater {
      model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

      Text {
        required property string modelData
        width: root.cellWidth
        height: 24
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: modelData
        color: Theme.textVariant
        font.family: Theme.labelFont
        font.pixelSize: Theme.menuSubtitleSize
      }
    }
  }

  Grid {
    columns: 7
    opacity: transition.fade
    transform: Translate {
      x: transition.slideX
      y: transition.slideY
    }

    Repeater {
      model: root.cellCount

      Item {
        id: cell

        required property int index
        readonly property date day: new Date(root.shownYear, root.shownMonth, 1 - root.offset + index)
        readonly property bool inMonth: day.getMonth() === root.shownMonth
        readonly property bool isToday: day.getFullYear() === Clock.date.getFullYear() && day.getMonth() === Clock.date.getMonth() && day.getDate() === Clock.date.getDate()
        readonly property bool weekend: index % 7 >= 5

        width: root.cellWidth
        height: 38

        Rectangle {
          anchors.centerIn: parent
          width: 34
          height: 34
          radius: Theme.corner(width / 2)
          color: Theme.primary
          visible: cell.isToday
        }

        Text {
          anchors.centerIn: parent
          text: cell.day.getDate()
          color: cell.isToday ? Theme.textOnPrimary : !cell.inMonth ? Theme.outline : cell.weekend ? Theme.textVariant : Theme.text
          opacity: cell.inMonth || cell.isToday ? 1 : 0.6
          font.family: Theme.labelFont
          font.pixelSize: Theme.menuTitleSize
        }
      }
    }
  }
}
