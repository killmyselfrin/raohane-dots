"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

// Exercise the actual QML functions without a running compositor.
const config = {};
const scope = vm.createContext({ root: config, ValoraConfig: config });
function load(file, names) {
    const source = fs.readFileSync(path.join(__dirname, "../modules/valora", file), "utf8");
    for (const name of names) {
        const start = source.indexOf("    function " + name + "(");
        assert.ok(start >= 0, name);
        const body = source.slice(start, source.indexOf("\n    }", start) + 6)
            .replace(/: (string|real|void|var)\b/g, "");
        vm.runInContext(body, scope, { filename: file });
        config[name] = scope[name];
    }
}
load("config/ValoraConfig.qml", ["clampNumber", "sanitizeMaterialOverrides", "sanitizeStyle", "defaultStyle"]);
load("ValoraThemeCatalog.qml", ["chooseMaterial", "setStyle", "resetMaterial"]);

config.style = config.sanitizeStyle({ interfaceFont: "Inter", frostedWallpaper: true, liquidGlass: true });
assert.equal(config.style.glassFinish, "clear");
assert.equal(config.style.glassBlur, config.defaultStyle().glassBlur);
for (const mode of ["off", "blur", "prism", "satin", "clear", "blur"]) {
    config.chooseMaterial(mode);
    const saved = config.sanitizeStyle(JSON.parse(JSON.stringify(config.style)));
    assert.equal(saved.frostedWallpaper, mode !== "off");
    assert.equal(saved.liquidGlass, !["off", "blur"].includes(mode));
    assert.equal(saved.glassFinish, ["prism", "satin"].includes(mode) ? mode : "clear");
}
config.chooseMaterial("prism");
config.setStyle("glassBlur", 0);
config.setStyle("glassDepth", -1);
config.setStyle("glassGloss", 5);
config.setStyle("glassTint", 2);
assert.equal(config.style.glassBlur, 0);
assert.equal(config.style.glassDepth, 0);
assert.equal(config.style.glassGloss, 1);
assert.equal(config.style.glassTint, 0.88);
config.resetMaterial();
assert.equal(config.style.interfaceFont, "Inter");
for (const [key, value] of Object.entries(config.defaultStyle())) {
    if (/^(glass|frosted|liquid)/.test(key)) {
        assert.equal(config.style[key], value, key);
        assert.equal(require("../defaults/native.json").style[key], value, key);
    }
}
