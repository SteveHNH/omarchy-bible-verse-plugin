var assert = require("assert")
var fs = require("fs")
var path = require("path")
var Ref = require("../References.js")

var passed = 0
var total = 0

function test(name, fn) {
  total++
  try {
    fn()
    passed++
    console.log("  ✓ " + name)
  } catch (err) {
    console.error("  ✗ " + name)
    console.error(err)
    process.exitCode = 1
  }
}

console.log("Running References.js tests...")

test("toSuperscript converts digits correctly", function() {
  assert.strictEqual(Ref.toSuperscript(0), "⁰")
  assert.strictEqual(Ref.toSuperscript(1), "¹")
  assert.strictEqual(Ref.toSuperscript(13), "¹³")
  assert.strictEqual(Ref.toSuperscript(1234567890), "¹²³⁴⁵⁶⁷⁸⁹⁰")
  assert.strictEqual(Ref.toSuperscript("42"), "⁴²")
  assert.strictEqual(Ref.toSuperscript(null), "")
  assert.strictEqual(Ref.toSuperscript(undefined), "")
})

test("cleanVerseText collapses whitespace and trims", function() {
  assert.strictEqual(Ref.cleanVerseText("  Hello\nworld \t"), "Hello world")
  assert.strictEqual(Ref.cleanVerseText(""), "")
  assert.strictEqual(Ref.cleanVerseText(null), "")
})

test("formatCopiedVerse formats single verse text fallback", function() {
  var formatted = Ref.formatCopiedVerse(
    "And lead us not into temptation, but deliver us from evil.",
    "Matthew 6:13",
    []
  )
  var expected = '"And lead us not into temptation, but deliver us from evil."\n— Matthew 6:13'
  assert.strictEqual(formatted, expected)
})

test("formatCopiedVerse formats single verse array", function() {
  var formatted = Ref.formatCopiedVerse(
    "fallback",
    "John 3:16",
    [{ verse: 16, text: "\nFor God so loved the world...\n" }]
  )
  var expected = '"For God so loved the world..."\n— John 3:16'
  assert.strictEqual(formatted, expected)
})

test("formatCopiedVerse formats multi-verse with superscripts", function() {
  var verses = [
    { verse: 1, text: "Blessed is the man who doesn't walk in the counsel of the wicked,\n" },
    { verse: 2, text: "but his delight is in Yahweh's law.\n" },
    { verse: 3, text: "He will be like a tree planted by the streams of water.\n" }
  ]
  var formatted = Ref.formatCopiedVerse("aggregate", "Psalms 1:1-3", verses)
  var expected = '"¹ Blessed is the man who doesn\'t walk in the counsel of the wicked, ² but his delight is in Yahweh\'s law. ³ He will be like a tree planted by the streams of water."\n— Psalms 1:1-3'
  assert.strictEqual(formatted, expected)
})

test("formatCopiedVerse handles missing reference gracefully", function() {
  var formatted = Ref.formatCopiedVerse("A quiet word", "", [])
  assert.strictEqual(formatted, '"A quiet word"')
})

test("formatCopiedVerse handles empty content", function() {
  assert.strictEqual(Ref.formatCopiedVerse("", "John 1:1", []), "")
  assert.strictEqual(Ref.formatCopiedVerse(null, null, null), "")
})

test("referenceForDate rolls over at local midnight", function() {
  // Corpus fixture: the shell started 2026-11-30 21:50 and still showed
  // Acts 17:28 at 2026-12-01 01:08, when the day had moved on to Romans 3:23.
  var before = new Date(2026, 10, 30, 23, 59, 59)
  var after = new Date(2026, 11, 1, 0, 0, 1)

  assert.strictEqual(Ref.isoDate(before), "2026-11-30")
  assert.strictEqual(Ref.isoDate(after), "2026-12-01")
  assert.strictEqual(Ref.referenceForDate(before), "Acts 17:28")
  assert.strictEqual(Ref.referenceForDate(after), "Romans 3:23")
  assert.notStrictEqual(Ref.referenceForDate(before), Ref.referenceForDate(after))

  // A rollover timer armed one second before midnight must fire there, not
  // after a full day, and one second past it must wait out the next day.
  var untilMidnight = Ref.msUntilNextLocalMidnight(before)
  assert.ok(untilMidnight > 0, "wait must be positive, got " + untilMidnight)
  assert.ok(untilMidnight <= 1000, "must wake at the rollover, got " + untilMidnight)

  var untilTomorrow = Ref.msUntilNextLocalMidnight(after)
  assert.ok(untilTomorrow > 0, "wait must be positive, got " + untilTomorrow)
  assert.ok(untilTomorrow <= 86400000, "wait must be at most a day, got " + untilTomorrow)
})

test("retryDelayMs backs off, is capped, and never retries immediately", function() {
  var delays = []
  for (var attempt = 0; attempt <= 10; attempt++) delays.push(Ref.retryDelayMs(attempt))

  assert.ok(delays[0] > 0, "attempt 0 must not retry immediately")
  assert.strictEqual(delays[0], 5000)
  assert.strictEqual(delays[1], 15000)
  assert.strictEqual(delays[2], 60000)
  assert.strictEqual(delays[3], 300000)
  assert.strictEqual(delays[4], 900000)
  for (var i = 1; i < 5; i++) {
    assert.ok(delays[i] > delays[i - 1], "attempt " + i + " must wait longer than attempt " + (i - 1))
  }
  for (var j = 5; j < delays.length; j++) {
    assert.strictEqual(delays[j], 900000, "attempt " + j + " must stay capped")
  }
})

test("Service.qml drives the day from nowMs and backs off failures", function() {
  var service = fs.readFileSync(path.join(__dirname, "..", "Service.qml"), "utf8")

  assert.ok(/property\s+double\s+nowMs\s*:/.test(service),
    "Service.qml must expose a nowMs clock for the rollover timer to advance")
  assert.ok(/todayIso\s*:[^\n]*new Date\(\s*root\.nowMs\s*\)/.test(service),
    "todayIso must be bound to new Date(root.nowMs)")
  assert.ok(/todayReference\s*:[^\n]*new Date\(\s*root\.nowMs\s*\)/.test(service),
    "todayReference must be bound to new Date(root.nowMs)")
  assert.ok(!/todayIso\s*:[^\n]*new Date\(\s*\)/.test(service),
    "todayIso must not call a bare new Date(), which freezes at shell start")
  assert.ok(!/todayReference\s*:[^\n]*new Date\(\s*\)/.test(service),
    "todayReference must not call a bare new Date(), which freezes at shell start")
  assert.ok(/msUntilNextLocalMidnight/.test(service),
    "a timer must arm itself to the next local midnight")
  assert.ok(/retryDelayMs/.test(service),
    "failed fetches must wait for retryDelayMs instead of re-fetching at once")
  assert.ok(/retryTimer/.test(service),
    "failed fetches must go through the dedicated retry timer")

  // Scope the callLater check to the exitCode failure branch: the success
  // path still re-checks staleness after a fetch that raced a day change.
  var failureBranch = /if \(exitCode !== 0\) \{([\s\S]*?)\n      \}/.exec(service)
  assert.ok(failureBranch, "Service.qml must keep the exitCode failure branch")
  assert.ok(/scheduleRetry/.test(failureBranch[1]),
    "the failure branch must wait for the retry timer")
  assert.ok(!/Qt\.callLater/.test(failureBranch[1]),
    "the failure branch must not re-fetch immediately via Qt.callLater")

  var panel = fs.readFileSync(path.join(__dirname, "..", "Panel.qml"), "utf8")
  assert.ok(!/Qt\.Key_Y/.test(panel),
    "Panel.qml must not handle Key_Y in Keys.onPressed; onTextKey already does")
})

console.log("\nResult: " + passed + "/" + total + " tests passed.")
if (passed !== total) process.exit(1)
