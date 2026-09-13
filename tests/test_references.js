var assert = require("assert")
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

console.log("\nResult: " + passed + "/" + total + " tests passed.")
if (passed !== total) process.exit(1)
