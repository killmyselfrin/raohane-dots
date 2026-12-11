#!/usr/bin/env node
"use strict";

const fs = require("node:fs");
const vm = require("node:vm");
const path = require("node:path");

const source = fs.readFileSync(
    path.join(__dirname, "../modules/raohane/RaohaneColor.js"),
    "utf8"
).replace(/^\.pragma library\s*/, "");
const context = {};
vm.runInNewContext(source, context, { filename: "RaohaneColor.js" });

let assertions = 0;
function assert(condition, message) {
    assertions += 1;
    if (!condition)
        throw new Error(message);
}
function close(actual, expected, tolerance, message) {
    assert(Math.abs(actual - expected) <= tolerance,
        message + ": expected " + expected + ", got " + actual);
}

close(context.contrastRatio("#000000", "#ffffff"), 21, 0.001,
    "black/white maximum contrast");
close(context.contrastRatio("#ffffff", "#000000"), 21, 0.001,
    "contrast ratio is symmetric");
assert(context.contrastRatio("#777777", "#ffffff") < 4.5,
    "mid-gray must not pass AA against white");
assert(context.contrastRatio("#000000", "#777777") >= 4.5,
    "dark ink must pass AA against mid-gray");
assert(context.accessibleForeground("#10131a", "#ffffff") === "#ffffff",
    "preserve a readable light foreground");
assert(context.accessibleForeground("#b9b3f3", "#ffffff") === "#000000",
    "replace unreadable white with dark ink on lavender");
assert(context.accessibleForeground("#10131a", "#111111") === "#ffffff",
    "replace unreadable dark foreground on dark surface");
assert(context.accessibleForeground("#ffffff", "#171717") === "#171717",
    "preserve readable dark foreground");
assert(context.accessibleForeground("#808080", "#ffffff") === "#000000",
    "choose the stronger foreground for neutral mid-gray");
assert(context.accessibleForeground("#10131a", "not-a-color") === "#ffffff",
    "invalid preferred color falls back to readable foreground");
assert(context.rgbChannels("#ffb9b3f3").length === 3,
    "accept alpha-first Raohane hex values");
assert(context.contrastRatio("invalid", "#ffffff") === 0,
    "invalid colors do not produce a false passing ratio");

// Theme text roles must pass through the same contrast guard when
// Matugen supplies wallpaper-derived foreground colors.
const themeSource = fs.readFileSync(
    path.join(__dirname, "../modules/raohane/RaohaneTheme.qml"),
    "utf8"
);
for (const role of ["on_surface", "on_surface_variant", "outline"]) {
    const roleIndex = themeSource.indexOf('root.materialColor("' + role + '",');
    const guard = roleIndex >= 0
        ? themeSource.slice(Math.max(0, roleIndex - 160), roleIndex)
        : "";
    assert(
        guard.includes("ColorUtils.accessibleForeground(") && guard.includes("background"),
        "theme " + role + " text role must be contrast-guarded against the preset background"
    );
}

console.log("Raohane color contrast tests passed (" + assertions + " assertions).");
