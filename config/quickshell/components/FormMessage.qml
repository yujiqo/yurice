pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Collapse {
  id: root

  property string text: ""
  property bool problem: true
  property string lastText: ""

  onTextChanged: {
    if (text !== "")
      lastText = text;
  }
  Component.onCompleted: lastText = text

  width: parent ? parent.width : implicitWidth
  shown: text !== ""
  smoothResize: true

  Text {
    width: root.width
    leftPadding: 12
    rightPadding: 12
    wrapMode: Text.WordWrap
    text: root.lastText
    color: root.problem ? Theme.error : Theme.textVariant
    font.family: Theme.labelFont
    font.pixelSize: Theme.menuSubtitleSize
  }
}
