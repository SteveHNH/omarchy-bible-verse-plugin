import QtQuick
import Quickshell
import Quickshell.Io
import "References.js" as References

Item {
  id: root

  property var settings: ({})

  readonly property string home: Quickshell.env("HOME")
  readonly property string stateDir: home + "/.local/state/omarchy/"
  readonly property string cachePath: stateDir + "bible-verse-of-the-day.json"

  readonly property string translation: {
    var t = String(setting("translation", "web") || "").trim().toLowerCase()
    return t === "" ? "web" : t
  }
  onTranslationChanged: root.refreshIfStale()

  // The shell runs for weeks at a time, so the day is driven by a clock the
  // midnight timer advances rather than by a one-shot new Date(), which QML
  // evaluates once at start and never again.
  property double nowMs: Date.now()

  readonly property string todayReference: References.referenceForDate(new Date(root.nowMs))
  readonly property string todayIso: References.isoDate(new Date(root.nowMs))

  property string verseReference: ""
  property string verseText: ""
  property string translationName: ""
  property bool loading: false
  property string lastError: ""

  property string _cachedDate: ""
  property string _cachedTranslation: ""
  property string _fetchOutput: ""

  readonly property string statusText: loading
    ? "Loading…"
    : (verseReference !== "" ? verseReference : (lastError !== "" ? lastError : "Bible Verse"))

  function setting(name, fallback) {
    var value = settings ? settings[name] : undefined
    return value === undefined || value === null ? fallback : value
  }

  // Captures the reference/translation/date actually requested, so a
  // settings change or day rollover that lands mid-flight can't mislabel
  // the response that comes back (which still reflects the old request).
  function fetch() {
    if (fetchProc.running) return
    root.loading = true
    root.lastError = ""
    fetchProc.requestedTranslation = root.translation
    fetchProc.requestedReference = root.todayReference
    fetchProc.requestedDate = root.todayIso
    fetchProc.command = ["curl", "-fsS", "--max-time", "8",
      References.apiUrl(fetchProc.requestedReference, fetchProc.requestedTranslation)]
    fetchProc.running = true
  }

  function refresh() {
    fetch()
  }

  function refreshIfStale() {
    if (fetchProc.running) return
    if (root._cachedDate !== root.todayIso || root._cachedTranslation !== root.translation) fetch()
  }

  function saveCache(date, translation) {
    cacheFile.setText(JSON.stringify({
      date: date,
      translation: translation,
      reference: root.verseReference,
      text: root.verseText,
      translationName: root.translationName
    }, null, 2) + "\n")
    root._cachedDate = date
    root._cachedTranslation = translation
  }

  function _applyCache(raw) {
    try {
      var data = JSON.parse(String(raw || ""))
      root._cachedDate = String(data.date || "")
      root._cachedTranslation = String(data.translation || "")
      if (data.reference) root.verseReference = String(data.reference)
      if (data.text) root.verseText = String(data.text)
      if (data.translationName) root.translationName = String(data.translationName)
    } catch (e) {
      root._cachedDate = ""
      root._cachedTranslation = ""
    }
    root.refreshIfStale()
  }

  Process {
    id: ensureDirProc
    command: ["mkdir", "-p", root.stateDir]
    running: false
  }

  Process {
    id: fetchProc
    running: false
    property string requestedTranslation: ""
    property string requestedReference: ""
    property string requestedDate: ""
    stdout: StdioCollector { id: fetchStdout; waitForEnd: true; onStreamFinished: root._fetchOutput = text }
    stderr: StdioCollector { id: fetchStderr; waitForEnd: true }
    onExited: function(exitCode) {
      root.loading = false
      if (exitCode !== 0) {
        root.lastError = "Couldn't reach bible-api.com"
        Qt.callLater(root.refreshIfStale)
        return
      }
      var stdout = String(fetchStdout.text || root._fetchOutput || "")
      try {
        var data = JSON.parse(stdout)
        if (!data || !data.text) throw new Error("empty response")
        root.verseReference = String(data.reference || fetchProc.requestedReference)
        root.verseText = References.cleanVerseText(data.text)
        root.translationName = String(data.translation_name || fetchProc.requestedTranslation.toUpperCase())
        root.lastError = ""
        root.saveCache(fetchProc.requestedDate, fetchProc.requestedTranslation)
      } catch (e) {
        root.lastError = "Couldn't parse verse response"
      }
      // The setting or day may have moved on while this request was in
      // flight; re-check now that fetchProc.running has settled.
      Qt.callLater(root.refreshIfStale)
    }
  }

  property FileView cacheFile: FileView {
    path: root.cachePath
    watchChanges: false
    atomicWrites: true
    printErrors: false
    onLoaded: root._applyCache(text())
    onLoadFailed: root.fetch()
  }

  Timer {
    interval: 3600000
    repeat: true
    running: true
    onTriggered: root.refreshIfStale()
  }


  // The hourly timer above is a staleness check, not a rollover: it compares
  // against the same frozen value, so it can never notice a new day. This one
  // wakes at local midnight, moves the clock the day bindings read, and fetches.
  Timer {
    id: midnightTimer
    interval: References.msUntilNextLocalMidnight(new Date(root.nowMs))
    repeat: false
    running: true
    onTriggered: {
      root.nowMs = Date.now()
      root.refreshIfStale()
      restart()
    }
  }

  Component.onCompleted: {
    ensureDirProc.running = true
    Qt.callLater(function() { cacheFile.reload() })
  }
}
