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

  property string copyNotice: ""

  function copyVerse() {
    var text = verse.formattedClipboardText()
    if (!text) return false

    try {
      if (typeof Quickshell !== "undefined") {
        Quickshell.clipboardText = text
        Quickshell.execDetached(["wl-copy", "--", text])
      }
    } catch (e1) {}

    try {
      clipboardProxy.text = text
      clipboardProxy.selectAll()
      clipboardProxy.copy()
      clipboardProxy.deselect()
    } catch (e2) {}

    var ref = verse.verseReference !== "" ? verse.verseReference : "verse"
    root.showCopyNotice("Copied " + ref)
    return true
  }

  function showCopyNotice(msg) {
    root.copyNotice = msg
    copyNoticeTimer.restart()
  }

  TextEdit {
    id: clipboardProxy
    visible: false
    readOnly: true
  }

  Timer {
    id: copyNoticeTimer
    interval: 1800
    repeat: false
    onTriggered: root.copyNotice = ""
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
    function copy(): string { return root.copyVerse() ? "ok" : "fail" }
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
      Keys.onPressed: function(event) {
        if ((event.modifiers & Qt.ControlModifier) && (event.key === Qt.Key_C || event.key === Qt.Key_Insert)) {
          root.copyVerse()
          event.accepted = true
          return
        }
        if (event.key === Qt.Key_C || event.key === Qt.Key_Y) {
          root.copyVerse()
          event.accepted = true
          return
        }
      }
      onTextKey: function(t) {
        if (t === "r" || t === "R") verse.refresh()
        else if (t === "c" || t === "C" || t === "y" || t === "Y") root.copyVerse()
      }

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

        Item {
          width: parent.width
          implicitHeight: verseTextItem.implicitHeight

          Text {
            id: verseTextItem
            width: parent.width
            text: verse.verseText !== "" ? verse.verseText
              : (verse.loading ? "Loading…" : (verse.lastError !== "" ? verse.lastError : ""))
            color: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.body
            wrapMode: Text.WordWrap
          }

          MouseArea {
            anchors.fill: parent
            cursorShape: verse.verseText !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (verse.verseText !== "") root.copyVerse()
          }
        }

        Text {
          visible: verse.lastError !== "" && verse.verseText !== ""
          width: parent.width
          text: verse.lastError
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          wrapMode: Text.WordWrap
        }

        Row {
          spacing: Style.space(8)
          anchors.right: parent.right

          Button {
            iconText: "󰆏"
            text: "Copy"
            tooltipText: "Copy verse (c or Ctrl+C)"
            bordered: true
            focusable: true
            fontFamily: root.fontFamily
            enabled: verse.verseText !== ""
            onClicked: root.copyVerse()
          }

          Button {
            iconText: "󰑐"
            text: "Refresh"
            tooltipText: "Refresh verse (r)"
            bordered: true
            focusable: true
            fontFamily: root.fontFamily
            iconSpinning: verse.loading
            onClicked: verse.refresh()
          }
        }
      }
    }

    Rectangle {
      id: copyNoticePill
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      anchors.bottomMargin: Style.space(12)
      z: 1000
      visible: root.copyNotice !== ""
      opacity: visible ? 1.0 : 0.0
      Behavior on opacity { NumberAnimation { duration: 150 } }
      width: Math.min(parent.width - Style.space(32), noticeRow.implicitWidth + Style.space(20))
      height: Style.space(28)
      radius: Style.space(14)
      color: bar ? bar.background : Color.background
      border.width: 1
      border.color: Color.accent

      Row {
        id: noticeRow
        anchors.centerIn: parent
        spacing: Style.space(6)
        Text {
          text: "󰄬"
          color: Color.accent
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          anchors.verticalCenter: parent.verticalCenter
        }
        Text {
          text: root.copyNotice
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          font.bold: true
          elide: Text.ElideRight
          anchors.verticalCenter: parent.verticalCenter
        }
      }
    }
  }
}
