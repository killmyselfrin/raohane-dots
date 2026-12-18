// Exclude common secret formats before exposing any preview to QML.
// The external cliphist store still belongs to the user.
function safePreview(entry) {
    const value = entry.replace(/^\d+\s+/, "").trim()
    return /^\d+\s/.test(entry) && value.length > 0
        && !/^(?:\d[ -]?){4,8}$/.test(value)
        && !/(?:password|passphrase|пароль|secret|api[_-]?key|token)\s*[:=]|bearer\s+|-----BEGIN .*PRIVATE KEY|github_pat_|gh[pousr]_|sk-[A-Za-z0-9_-]{16,}/i.test(value)
}

function historyId(entry) {
    const match = /^(\d+)\s/.exec(entry)
    return match ? match[1] : ""
}
