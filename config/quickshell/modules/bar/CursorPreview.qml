pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

AppIcon {
  property string themeId: ""
  property bool highlighted: false
  readonly property string previewSource: Cursor.previewUrl(themeId)

  size: Theme.menuIconSize + 4
  sources: previewSource !== "" ? [previewSource] : []
  fallbackIcon: "arrow_selector_tool"
  fallbackColor: highlighted ? Theme.textOnPrimary : Theme.primary
}
