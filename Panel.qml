import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

Panel {
  id: root
  moduleName: "io.github.stevehnh.bible-verse-of-the-day"
  ipcTarget: "io.github.stevehnh.bible-verse-of-the-day"
  manageIpc: false

  readonly property color foreground: bar ? bar.foreground : Color.foreground
  readonly property color dim: Qt.darker(foreground, 1.55)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property color barIconColor: verse.lastError !== "" && verse.verseText === ""
    ? Qt.darker(barForeground, 1.2)
    : barForeground

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Service {
    id: verse
    settings: root.settings
  }

  onOpenedChanged: if (opened) {
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function notifyToday() {
    notifyProc.command = ["omarchy-notification-send",
      verse.verseReference !== "" ? verse.verseReference : "Bible Verse of the Day",
      verse.verseText !== "" ? verse.verseText : "Still loading today's verse…"]
    notifyProc.running = true
  }

  Process {
    id: notifyProc
    running: false
  }

  IpcHandler {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
    function refresh(): string { verse.refresh(); return "ok" }
    function status(): string { return verse.statusText }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: ""
    foreground: root.barIconColor
    tooltipText: verse.verseReference !== "" ? verse.verseReference : "Bible Verse of the Day"
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.RightButton) root.notifyToday()
      else if (buttonCode === Qt.MiddleButton) verse.refresh()
      else root.toggle()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(340))
    contentHeight: panel.fittedContentHeight(column.implicitHeight, Style.space(420))

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(t) { if (t === "r" || t === "R") verse.refresh() }

      Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Style.space(12)

        PanelHero {
          width: parent.width
          title: verse.verseReference !== "" ? verse.verseReference : "Bible Verse of the Day"
          meta: verse.translationName
          foreground: root.foreground
          fontFamily: root.fontFamily
          iconComponent: Component {
            Text {
              text: ""
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.display
            }
          }
        }

        PanelSeparator { foreground: root.foreground }

        Text {
          width: parent.width
          text: verse.verseText !== "" ? verse.verseText
            : (verse.loading ? "Loading…" : (verse.lastError !== "" ? verse.lastError : ""))
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
          // Explicit, rather than inheriting AutoText's guess: this string
          // comes off the network. Service.qml strips markup already, so this
          // is the second of the two locks.
          textFormat: Text.PlainText
          wrapMode: Text.WordWrap
        }

        Text {
          visible: verse.lastError !== "" && verse.verseText !== ""
          width: parent.width
          text: verse.lastError
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          textFormat: Text.PlainText
          wrapMode: Text.WordWrap
        }
      }
    }
  }
}
