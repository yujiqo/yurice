pragma ComponentBehavior: Bound
import QtQuick
import qs.theme
import qs.components
import qs.services

Column {
  id: root

  property bool showFilters: false
  property bool editingKey: false
  property int suggestIndex: -1
  readonly property bool suggesting: Danbooru.suggestions.length > 0 && field.inputActiveFocus
  readonly property bool keepOpen: Danbooru.busy || editingKey
  readonly property bool searching: Danbooru.searching
  readonly property real gridMaxHeight: Theme.dropdownMaxHeight - Theme.panelPadding * 2 - controls.height - spacing * 2

  spacing: Theme.menuGap

  Component.onCompleted: {
    Danbooru.watching = true;
    field.text = Danbooru.query;
    suggestDelay.stop();
    field.focusInput();
  }
  Component.onDestruction: {
    Danbooru.watching = false;
    Danbooru.clearSuggestions();
  }

  function pickSuggestion(index) {
    const suggestion = Danbooru.suggestions[index];
    if (!suggestion)
      return;
    field.text = Danbooru.completeWith(field.text, suggestion.tag);
    suggestDelay.stop();
    Danbooru.clearSuggestions();
    field.focusInput();
  }

  function suggestionKey(event) {
    if (!suggesting)
      return;
    const last = Danbooru.suggestions.length - 1;
    if (event.key === Qt.Key_Down) {
      suggestIndex = Math.min(last, suggestIndex + 1);
      event.accepted = true;
    } else if (event.key === Qt.Key_Up && suggestIndex >= 0) {
      suggestIndex--;
      event.accepted = true;
    } else if (event.key === Qt.Key_Tab && !(event.modifiers & Qt.ShiftModifier)) {
      pickSuggestion(Math.max(0, suggestIndex));
      event.accepted = true;
    } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && suggestIndex >= 0) {
      pickSuggestion(suggestIndex);
      event.accepted = true;
    } else if (event.key === Qt.Key_Escape) {
      Danbooru.clearSuggestions();
      event.accepted = true;
    }
  }

  Connections {
    target: Danbooru
    function onSuggestionsChanged() {
      root.suggestIndex = -1;
    }
  }

  Timer {
    id: suggestDelay
    interval: Theme.typingSettle
    onTriggered: Danbooru.suggest(field.text)
  }

  Collapse {
    id: controls
    width: parent.width
    shown: !root.searching

    Column {
      width: parent.width

      Item {
        width: parent.width
        height: field.implicitHeight

        TextField {
          id: field
          anchors.left: parent.left
          anchors.right: tune.left
          anchors.rightMargin: 6
          anchors.verticalCenter: parent.verticalCenter
          leadingIcon: "sell"
          clearable: true
          placeholder: "Tags (e.g. scenery sky)"
          escapeLeaves: true
          tag: Danbooru.safeOnly ? "SFW" : ""
          hint: {
            const left = Danbooru.tagsLeft(field.text);
            return left < 0 ? "too many tags" : left === 1 ? "1 tag left" : `${left} tags left`;
          }
          onTextChanged: suggestDelay.restart()
          onKeyPressed: event => root.suggestionKey(event)
          onAccepted: text => {
            suggestDelay.stop();
            Danbooru.search(text);
          }
        }

        IconButton {
          id: tune
          anchors.right: parent.right
          anchors.rightMargin: 2
          anchors.verticalCenter: parent.verticalCenter
          icon: "tune"
          iconColor: root.showFilters ? Theme.primary : Theme.textVariant
          color: root.showFilters ? Theme.secondaryContainer : "transparent"
          onClicked: root.showFilters = !root.showFilters
        }
      }

      Collapse {
        width: parent.width
        leading: Theme.menuGap
        shown: root.suggesting

        Column {
          width: parent.width
          spacing: 2

          Repeater {
            model: Danbooru.suggestions

            MenuItem {
              required property var modelData
              required property int index

              width: parent.width
              activeFocusOnTab: false
              icon: modelData.icon
              title: modelData.tag
              subtitle: modelData.detail
              active: index === root.suggestIndex
              onClicked: root.pickSuggestion(index)
            }
          }
        }
      }

      Collapse {
        width: parent.width
        leading: Theme.menuGap
        shown: root.showFilters

        Column {
          width: parent.width
          bottomPadding: 6

          Column {
            width: parent.width
            spacing: 8

            FilterRow {
              title: "Rating"
              visible: !WeebMode.hidesAdultFilters
              Chip {
                text: "SFW"
                selected: Danbooru.safeOnly
                onClicked: Danbooru.setSafeOnly(true)
              }
              Chip {
                text: "NSFW"
                selected: !Danbooru.safeOnly
                onClicked: Danbooru.setSafeOnly(false)
              }
            }

            FilterRow {
              title: "Sort"
              Chip {
                text: "Random"
                selected: Danbooru.sorting === "random"
                onClicked: Danbooru.setSorting("random")
              }
              Chip {
                text: "Newest"
                selected: Danbooru.sorting === "newest"
                onClicked: Danbooru.setSorting("newest")
              }
            }

            FilterRow {
              title: "Key"
              Chip {
                icon: "key"
                text: Danbooru.hasApiKey ? "Change API key" : "Add API key"
                selected: root.editingKey
                onClicked: root.editingKey = !root.editingKey
              }
            }
          }

          Collapse {
            width: parent.width
            leading: 8
            shown: root.editingKey
            onShownChanged: {
              if (shown) {
                loginField.text = Danbooru.login;
                keyField.text = Danbooru.apiKey;
                loginField.focusInput();
              }
            }

            Column {
              width: parent.width
              spacing: 4

              TextField {
                id: loginField
                width: parent.width
                leadingIcon: "person"
                placeholder: "Danbooru username"
                onAccepted: keyField.focusInput()
                onCanceled: {
                  root.editingKey = false;
                  field.focusInput();
                }
              }

              PasswordField {
                id: keyField
                width: parent.width
                placeholder: "Danbooru API key"
                navigable: true
                onAccepted: key => {
                  Danbooru.setCredentials(loginField.text, key);
                  root.editingKey = false;
                  field.focusInput();
                }
                onCanceled: {
                  root.editingKey = false;
                  field.focusInput();
                }
              }

              Text {
                leftPadding: 10
                width: parent.width
                wrapMode: Text.Wrap
                text: "Get it at danbooru.donmai.us/profile · Enter saves, empty removes"
                color: Theme.textVariant
                font.family: Theme.labelFont
                font.pixelSize: Theme.menuSubtitleSize - 2
              }
            }
          }
        }
      }
    }
  }

  Rectangle {
    width: parent.width
    height: 72
    radius: Theme.corner(Theme.menuItemRadius)
    color: Theme.surfaceContainer
    visible: Danbooru.down && !root.searching

    Row {
      anchors.left: parent.left
      anchors.leftMargin: 16
      anchors.verticalCenter: parent.verticalCenter
      spacing: 12

      Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: "construction"
        color: Theme.warn
        size: Theme.menuIconSize + 4
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
          text: "Danbooru is down for maintenance"
          color: Theme.text
          font.family: Theme.labelFont
          font.pixelSize: Theme.menuTitleSize
        }

        Text {
          text: "Checking again every 30 seconds"
          color: Theme.textVariant
          font.family: Theme.labelFont
          font.pixelSize: Theme.menuSubtitleSize
        }
      }
    }
  }

  SearchResults {
    feed: Danbooru
    label: "Danbooru"
    blocked: Danbooru.down
    maxHeight: root.gridMaxHeight
    thumbFor: item => Danbooru.thumbFor(item)
    busyFor: item => Danbooru.isDownloading(item)
    checkedFor: item => Danbooru.isSaved(item)
    onActivated: item => Danbooru.save(item)
  }
}
