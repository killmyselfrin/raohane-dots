#!/usr/bin/env node
"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const path = require("node:path");

const sourcePath = path.join(__dirname, "..", "modules", "raohane", "RaohaneSeasonalCalendar.js");
const source = fs.readFileSync(sourcePath, "utf8").replace(/^\.pragma library\s*/, "");
const calendar = {};
vm.runInNewContext(source, calendar, { filename: sourcePath });

assert.equal(calendar.seasonForMonth(0, "north"), "winter");
assert.equal(calendar.seasonForMonth(3, "north"), "spring");
assert.equal(calendar.seasonForMonth(6, "north"), "summer");
assert.equal(calendar.seasonForMonth(9, "north"), "autumn");
assert.equal(calendar.seasonForMonth(11, "north"), "winter");
assert.equal(calendar.seasonForMonth(0, "south"), "summer");
assert.equal(calendar.seasonForMonth(3, "south"), "autumn");
assert.equal(calendar.seasonForMonth(6, "south"), "winter");
assert.equal(calendar.seasonForMonth(9, "south"), "spring");
assert.equal(calendar.seasonForMonth(-1, "north"), "");
assert.equal(calendar.seasonForMonth(12, "north"), "");

assert.equal(calendar.newYearGreetingKey(2027, 0, 1, 0, 0, "", 6), "new-year:2027");
assert.equal(calendar.newYearGreetingKey(2027, 0, 1, 5, 59, "", 6), "new-year:2027");
assert.equal(calendar.newYearGreetingKey(2027, 0, 1, 6, 0, "", 6), "");
assert.equal(calendar.newYearGreetingKey(2027, 11, 31, 23, 59, "", 6), "");
assert.equal(calendar.newYearGreetingKey(2027, 0, 2, 0, 1, "", 6), "");
assert.equal(calendar.newYearGreetingKey(2027, 0, 1, 1, 0, "new-year:2027", 6), "");
assert.equal(calendar.newYearGreetingKey(2027, 0, 1, 1, 0, "", 0), "");
assert.equal(calendar.newYearGreetingKey(2027, 0, 1, 1, 0, "", 48), "new-year:2027");
assert.equal(calendar.newYearGreetingKey(1969, 0, 1, 1, 0, "", 6), "");

console.log("Seasonal calendar tests passed (18 assertions).");
