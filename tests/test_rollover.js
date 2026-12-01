#!/usr/bin/env node
"use strict";

// The bar shows a verse for the day, and Service.qml now reads that day from a
// clock the midnight timer advances. These tests pin the two halves: the pure
// date -> reference mapping, and the binding shape that makes it re-evaluate in
// a shell that stays up for weeks.
//
// Run:  node tests/test_rollover.js
var assert = require("assert");
var fs = require("fs");
var path = require("path");
var Ref = require("../References.js");

var passed = 0;
function test(name, fn) {
  fn();
  passed++;
  console.log("  \u2713 " + name);
}

test("referenceForDate rolls over at local midnight", function () {
  var before = new Date(2026, 10, 30, 23, 59, 59); // 2026-11-30 23:59:59 local
  var after = new Date(2026, 11, 1, 0, 0, 1);      // 2026-12-01 00:00:01 local

  assert.strictEqual(Ref.isoDate(before), "2026-11-30");
  assert.strictEqual(Ref.isoDate(after), "2026-12-01");
  assert.strictEqual(Ref.referenceForDate(before), "Acts 17:28");
  assert.strictEqual(Ref.referenceForDate(after), "Romans 3:23");
  assert.notStrictEqual(Ref.referenceForDate(before), Ref.referenceForDate(after));
});

test("msUntilNextLocalMidnight wakes at the rollover, not a day later", function () {
  assert.strictEqual(typeof Ref.msUntilNextLocalMidnight, "function",
    "References.js must export msUntilNextLocalMidnight");
  var wait = Ref.msUntilNextLocalMidnight(new Date(2026, 10, 30, 23, 59, 59));
  assert.ok(wait > 0, "wait must be positive, got " + wait);
  assert.ok(wait <= 1000, "one second before midnight must wait at most a second, got " + wait);

  var nextDay = Ref.msUntilNextLocalMidnight(new Date(2026, 11, 1, 0, 0, 1));
  assert.ok(nextDay > 0 && nextDay <= 86400000, "must be at most a day, got " + nextDay);
});

test("Service.qml drives the day from a clock, not a one-shot new Date()", function () {
  var src = fs.readFileSync(path.join(__dirname, "..", "Service.qml"), "utf8");

  assert.ok(/property\s+double\s+nowMs\s*:/.test(src),
    "Service.qml must expose a nowMs clock for the rollover timer to advance");
  assert.ok(/todayIso\s*:[^\n]*new Date\(\s*root\.nowMs\s*\)/.test(src),
    "todayIso must be bound to new Date(root.nowMs)");
  assert.ok(/todayReference\s*:[^\n]*new Date\(\s*root\.nowMs\s*\)/.test(src),
    "todayReference must be bound to new Date(root.nowMs)");
  assert.ok(!/todayIso\s*:[^\n]*new Date\(\s*\)/.test(src),
    "todayIso must not call a bare new Date(), which freezes at shell start");
  assert.ok(!/todayReference\s*:[^\n]*new Date\(\s*\)/.test(src),
    "todayReference must not call a bare new Date(), which freezes at shell start");
  assert.ok(/msUntilNextLocalMidnight/.test(src),
    "a timer must arm itself to the next local midnight");
});

console.log("\n" + passed + " passed");
