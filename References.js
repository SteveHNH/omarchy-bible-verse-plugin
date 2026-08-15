// Curated references cycled by day-of-year. bible-api.com has no dedicated
// "verse of the day" endpoint, so the plugin picks a reference itself and
// fetches its text by reference.
var VERSES = [
  "Genesis 1:1", "Genesis 1:27", "Genesis 12:2", "Genesis 28:15",
  "Exodus 14:14", "Exodus 15:2", "Exodus 20:3",
  "Deuteronomy 6:5", "Deuteronomy 31:6", "Deuteronomy 31:8",
  "Joshua 1:9", "Joshua 24:15",
  "1 Samuel 16:7", "2 Samuel 22:31",
  "1 Kings 8:57", "1 Chronicles 16:11", "2 Chronicles 7:14",
  "Nehemiah 8:10", "Job 19:25",
  "Psalm 1:1-3", "Psalm 8:3-4", "Psalm 16:11", "Psalm 18:2", "Psalm 19:1",
  "Psalm 23:1", "Psalm 27:1", "Psalm 30:5", "Psalm 34:8", "Psalm 34:18",
  "Psalm 37:4", "Psalm 37:23", "Psalm 46:1", "Psalm 46:10", "Psalm 51:10",
  "Psalm 55:22", "Psalm 56:3", "Psalm 62:1", "Psalm 90:12", "Psalm 91:1-2",
  "Psalm 100:4-5", "Psalm 103:2-3", "Psalm 118:24", "Psalm 119:105",
  "Psalm 121:1-2", "Psalm 126:5", "Psalm 127:1", "Psalm 133:1",
  "Psalm 139:14", "Psalm 145:18", "Psalm 147:3",
  "Proverbs 3:5-6", "Proverbs 3:9-10", "Proverbs 4:23", "Proverbs 11:25",
  "Proverbs 15:1", "Proverbs 16:3", "Proverbs 16:9", "Proverbs 17:22",
  "Proverbs 18:10", "Proverbs 22:6", "Proverbs 27:17", "Proverbs 31:25",
  "Ecclesiastes 3:1", "Ecclesiastes 4:9-10", "Song of Solomon 2:16",
  "Isaiah 26:3", "Isaiah 40:29-31", "Isaiah 41:10", "Isaiah 43:2",
  "Isaiah 53:5", "Isaiah 55:8-9", "Isaiah 58:11", "Isaiah 64:8",
  "Jeremiah 17:7-8", "Jeremiah 29:11", "Jeremiah 33:3",
  "Lamentations 3:22-23", "Ezekiel 36:26", "Daniel 3:17-18",
  "Hosea 6:3", "Joel 2:25", "Micah 6:8", "Habakkuk 3:19",
  "Zephaniah 3:17", "Haggai 2:9", "Zechariah 4:6", "Malachi 3:10",
  "Matthew 5:14-16", "Matthew 5:44", "Matthew 6:33-34", "Matthew 7:7",
  "Matthew 11:28-30", "Matthew 17:20", "Matthew 19:26",
  "Matthew 22:37-39", "Matthew 28:19-20",
  "Mark 9:23", "Mark 10:27", "Mark 11:24", "Mark 12:30-31",
  "Luke 1:37", "Luke 6:31", "Luke 6:38", "Luke 11:9-10",
  "Luke 12:25-26", "Luke 15:20",
  "John 1:1", "John 1:12", "John 3:16", "John 3:17", "John 8:12",
  "John 8:32", "John 10:10", "John 11:25-26", "John 13:34-35",
  "John 14:1", "John 14:6", "John 14:27", "John 15:5", "John 15:13",
  "John 16:33", "John 21:25",
  "Acts 1:8", "Acts 2:38", "Acts 4:12", "Acts 16:31", "Acts 17:28",
  "Romans 3:23", "Romans 5:8", "Romans 6:23", "Romans 8:1", "Romans 8:18",
  "Romans 8:28", "Romans 8:31", "Romans 8:38-39", "Romans 10:9",
  "Romans 12:1-2", "Romans 12:12", "Romans 15:13",
  "1 Corinthians 6:19-20", "1 Corinthians 10:13", "1 Corinthians 13:4-7",
  "1 Corinthians 13:13", "1 Corinthians 15:57", "1 Corinthians 16:14",
  "2 Corinthians 1:3-4", "2 Corinthians 4:16-18", "2 Corinthians 5:7",
  "2 Corinthians 5:17", "2 Corinthians 9:7", "2 Corinthians 12:9",
  "Galatians 2:20", "Galatians 5:1", "Galatians 5:22-23", "Galatians 6:9",
  "Ephesians 2:8-9", "Ephesians 2:10", "Ephesians 3:20", "Ephesians 4:32",
  "Ephesians 5:1-2", "Ephesians 6:10-11",
  "Philippians 1:6", "Philippians 2:3-4", "Philippians 4:6-7",
  "Philippians 4:8", "Philippians 4:13", "Philippians 4:19",
  "Colossians 3:2", "Colossians 3:23",
  "1 Thessalonians 5:16-18", "1 Thessalonians 5:18", "2 Thessalonians 3:3",
  "1 Timothy 4:12", "1 Timothy 6:6-7", "2 Timothy 1:7",
  "2 Timothy 3:16-17", "Titus 3:5",
  "Hebrews 4:12", "Hebrews 4:16", "Hebrews 11:1", "Hebrews 11:6",
  "Hebrews 12:1-2", "Hebrews 13:5",
  "James 1:2-4", "James 1:5", "James 1:12", "James 1:17", "James 1:22",
  "James 4:7-8", "James 5:16",
  "1 Peter 3:15", "1 Peter 4:10", "1 Peter 5:6-7", "1 Peter 5:7",
  "2 Peter 1:3", "2 Peter 3:9",
  "1 John 1:9", "1 John 3:1", "1 John 4:7", "1 John 4:8", "1 John 4:18",
  "1 John 4:19", "1 John 5:14",
  "Jude 1:24-25",
  "Revelation 3:20", "Revelation 21:4", "Revelation 21:5", "Revelation 22:13"
]

// Derived from the local calendar fields rather than an elapsed-millisecond
// difference: across a DST boundary the real time between two local midnights
// is 23 or 25 hours, so dividing by a fixed 24h shifted the index by one for
// part of every day that DST was in effect — the first hour of the day where
// Jan 0 falls outside DST, the last hour of the evening where it falls inside
// (southern hemisphere). Date.UTC() has no DST, and taking the local Y/M/D
// keeps this rolling over at the same instant as isoDate() below — the two
// must agree, since the cache keys on isoDate().
function dayOfYear(date) {
  var startOfYear = Date.UTC(date.getFullYear(), 0, 0)
  var today = Date.UTC(date.getFullYear(), date.getMonth(), date.getDate())
  return Math.round((today - startOfYear) / 86400000)
}

function referenceForDate(date) {
  var idx = dayOfYear(date) % VERSES.length
  if (idx < 0) idx += VERSES.length
  return VERSES[idx]
}

function pad2(n) {
  return n < 10 ? "0" + n : String(n)
}

function isoDate(date) {
  return date.getFullYear() + "-" + pad2(date.getMonth() + 1) + "-" + pad2(date.getDate())
}

// bible-api.com takes references with spaces replaced by "+" (e.g.
// "1+corinthians+13:4-7"); colons and hyphens are used as-is.
function apiUrl(reference, translation) {
  var ref = String(reference || "").trim().split(/\s+/).join("+")
  var t = String(translation || "web").trim().toLowerCase()
  if (t === "") t = "web"
  return "https://bible-api.com/" + ref + "?translation=" + encodeURIComponent(t)
}

// QML's Text defaults to textFormat: Text.AutoText, which renders anything
// that looks like markup as rich text — and Qt rich text honours tags like
// <img src="http://…">, which would fetch on render. The API returns plain
// prose today, but it is still remote input landing in several sinks (popup
// body, PanelHero title/meta, tooltip, desktop notification), and PanelHero
// exposes no textFormat to harden at the sink, so strip anything tag-like
// once here at the boundary.
function stripMarkup(raw) {
  return String(raw || "").replace(/<[^>]*>/g, "").replace(/[<>]/g, "")
}

// bible-api.com's `text` field carries verse-number line breaks and leading/
// trailing newlines; collapse to a single clean paragraph for display.
function cleanVerseText(raw) {
  return stripMarkup(raw).replace(/\s+/g, " ").trim()
}

if (typeof module !== "undefined") {
  module.exports = {
    referenceForDate: referenceForDate,
    dayOfYear: dayOfYear,
    isoDate: isoDate,
    apiUrl: apiUrl,
    stripMarkup: stripMarkup,
    cleanVerseText: cleanVerseText
  }
}
