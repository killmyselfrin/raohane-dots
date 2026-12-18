const assert = require("node:assert/strict")
const fs = require("node:fs")
const vm = require("node:vm")
const script = fs.readFileSync(require.resolve("../modules/valora/services/ClipboardPrivacy.js"), "utf8")
const preview = vm.runInNewContext(script + "\nsafePreview")
for (const value of ["123456", "Password: example", "пароль=пример", "Bearer example",
                     "ghp_example", "-----BEGIN OPENSSH PRIVATE KEY-----", "token=abc"]) {
    assert.equal(preview("47\t" + value), false)
}
assert.equal(preview("1\tЗаписаться к врачу"), true)
assert.equal(preview("2\thttps://example.org"), true)
assert.equal(preview("invalid"), false)
const historyId = vm.runInNewContext(script + "\nhistoryId")
assert.equal(historyId("42\tprivate text"), "42")
assert.equal(historyId("nonnumeric\tprivate text"), "")
