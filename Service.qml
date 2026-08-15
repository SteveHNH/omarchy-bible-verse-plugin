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
  onTranslationChanged: {
    // A new translation is a fresh request, not a continuation of a failing
    // one, so it gets a fresh retry budget.
    root._retries = 0
    root.refreshIfStale()
  }

  readonly property string todayReference: References.referenceForDate(new Date())
  readonly property string todayIso: References.isoDate(new Date())

  property string verseReference: ""
  property string verseText: ""
  property string translationName: ""
  property bool loading: false
  property string lastError: ""

  property string _cachedDate: ""
  property string _cachedTranslation: ""
  property string _cachedReference: ""
  property string _fetchOutput: ""
  property int _retries: 0

  readonly property int _maxRetries: 5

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
    retryTimer.stop()
    root.loading = true
    root.lastError = ""
    fetchProc.requestedTranslation = root.translation
    fetchProc.requestedReference = root.todayReference
    fetchProc.requestedDate = root.todayIso
    fetchProc.command = ["curl", "-fsS", "--max-time", "8",
      References.apiUrl(fetchProc.requestedReference, fetchProc.requestedTranslation)]
    fetchProc.running = true
  }

  // Explicit user action (middle-click, "r", IPC): always worth a fresh
  // budget, so a user who just reconnected isn't told to wait out a backoff.
  function refresh() {
    root._retries = 0
    fetch()
  }

  // The reference is part of the staleness key, not just the date: if the
  // cached verse is not the one today's reference asks for, no amount of
  // date-matching makes it fresh. This is what pinned the wrong verse for a
  // whole day when dayOfYear() and isoDate() disagreed.
  function refreshIfStale() {
    if (fetchProc.running) return
    if (root._cachedDate !== root.todayIso
      || root._cachedTranslation !== root.translation
      || root._cachedReference !== root.todayReference) fetch()
  }

  // A failed fetch leaves the cache stale, so re-checking staleness right
  // away would just re-run curl on the next event loop pass — a tight
  // process-spawn loop whenever the network is down (and a fast route to
  // bible-api.com's rate limit, which then keeps the loop fed with 429s).
  // Back off instead, and let the hourly timer take over once the budget
  // is spent.
  function _scheduleRetry() {
    if (root._retries >= root._maxRetries) return
    root._retries++
    retryTimer.interval = 30000 * Math.pow(2, root._retries - 1) // 30s → 8m
    retryTimer.restart()
  }

  // `requestedReference` is deliberately the reference we asked for, taken
  // straight from the bundled list — not `reference` above, which is however
  // the API chose to echo it back. Comparing a normalised echo against our
  // own string could mismatch forever, and since a mismatch triggers a fetch
  // that would be the retry loop again by another route.
  function saveCache(date, translation, reference) {
    cacheFile.setText(JSON.stringify({
      date: date,
      translation: translation,
      requestedReference: reference,
      reference: root.verseReference,
      text: root.verseText,
      translationName: root.translationName
    }, null, 2) + "\n")
    root._cachedDate = date
    root._cachedTranslation = translation
    root._cachedReference = reference
  }

  function _applyCache(raw) {
    try {
      var data = JSON.parse(String(raw || ""))
      root._cachedDate = String(data.date || "")
      root._cachedTranslation = String(data.translation || "")
      // Absent in caches written before this key existed, which just costs
      // one refetch on first upgrade.
      root._cachedReference = String(data.requestedReference || "")
      if (data.reference) root.verseReference = String(data.reference)
      if (data.text) root.verseText = String(data.text)
      if (data.translationName) root.translationName = String(data.translationName)
    } catch (e) {
      root._cachedDate = ""
      root._cachedTranslation = ""
      root._cachedReference = ""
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
        root._scheduleRetry()
        return
      }
      var stdout = String(fetchStdout.text || root._fetchOutput || "")
      try {
        var data = JSON.parse(stdout)
        if (!data || !data.text) throw new Error("empty response")
        root.verseReference = References.stripMarkup(data.reference || fetchProc.requestedReference)
        root.verseText = References.cleanVerseText(data.text)
        root.translationName = References.stripMarkup(data.translation_name || fetchProc.requestedTranslation.toUpperCase())
        root.lastError = ""
        root.saveCache(fetchProc.requestedDate, fetchProc.requestedTranslation, fetchProc.requestedReference)
        root._retries = 0
        // The setting or day may have moved on while this request was in
        // flight; the cache now records the *old* one, so re-check. Only on
        // success: this converges (the next fetch matches), whereas doing it
        // on failure would spin.
        Qt.callLater(root.refreshIfStale)
      } catch (e) {
        root.lastError = "Couldn't parse verse response"
        root._scheduleRetry()
      }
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
    id: retryTimer
    repeat: false
    running: false
    onTriggered: root.refreshIfStale()
  }

  Timer {
    interval: 3600000
    repeat: true
    running: true
    // Each hourly cycle gets a fresh retry budget, so an earlier exhausted
    // round (waking with the network still down) doesn't leave the widget
    // stuck on one attempt per hour for the rest of the session.
    onTriggered: {
      root._retries = 0
      root.refreshIfStale()
    }
  }

  Component.onCompleted: {
    ensureDirProc.running = true
    Qt.callLater(function() { cacheFile.reload() })
  }
}
