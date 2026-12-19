// LRCLIB / enhanced LRC timestamps are in seconds. A positive file offset
// advances the lyrics. Keep empty timestamps as the end of a vocal phrase.
function parse(source) {
    const input = String(source || "").replace(/^\uFEFF/, "")
    const offsetTag = /\[offset:\s*([+-]?\d+)\s*\]/i.exec(input)
    const offset = offsetTag ? Number(offsetTag[1]) / 1000 : 0
    const entries = []
    const stamp = /\[(\d{1,3}):([0-5]\d(?:[.,]\d{1,3})?)\]/g
    const inline = /<(\d{1,3}):([0-5]\d(?:[.,]\d{1,3})?)>/g
    for (const raw of input.split(/\r\n?|\n/)) {
        const times = []
        const body = raw.replace(stamp, (_, m, s) => {
            times.push(Number(m) * 60 + Number(s.replace(",", ".")))
            return ""
        }).replace(/\[offset:\s*[+-]?\d+\s*\]/ig, "").trim()
        if (!times.length) continue

        let text = ""
        let last = 0
        let match
        const marks = []
        while ((match = inline.exec(body)) !== null) {
            text += body.slice(last, match.index)
            marks.push({ at: Number(match[1]) * 60 + Number(match[2].replace(",", ".")), start: text.length })
            last = inline.lastIndex
        }
        text = (text + body.slice(last)).replace(/\s+$/, "")
        for (const t of times) {
            const words = marks.map(mark => ({
                time: Math.max(0, mark.at + t - times[0] - offset), start: mark.start
            }))
            entries.push({ time: Math.max(0, t - offset), text: text, words: words, end: -1 })
        }
    }

    entries.sort((a, b) => a.time - b.time)
    const lines = []
    for (const entry of entries) {
        const prev = lines[lines.length - 1]
        if (prev && prev.time === entry.time) {
            if (entry.text && !prev.text.split("\n").includes(entry.text)) {
                prev.text += "\n" + entry.text
                prev.words = []
            }
            continue
        }
        if (prev && prev.end < 0) prev.end = entry.time
        if (entry.text) lines.push(entry)
    }
    return lines
}

function indexAt(lines, position) {
    let lo = 0, hi = lines.length
    while (lo < hi) {
        const mid = (lo + hi) >>> 1
        if (lines[mid].time <= position) lo = mid + 1
        else hi = mid
    }
    const row = lines[lo - 1]
    return row && (row.end < 0 || position < row.end) ? lo - 1 : -1
}

// Never interpret provider text as markup, even when styling timed words.
function escapeText(text) {
    return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/\n/g, "<br>")
}

function highlight(line, position, color) {
    const marks = line.words || []
    let end = line.text.length
    for (const mark of marks) {
        if (mark.time > position) {
            end = mark.start
            break
        }
    }
    return '<font color="' + color + '">' + escapeText(line.text.slice(0, end))
        + '</font>' + escapeText(line.text.slice(end))
}

// Standard LRC supplies only the interval of a phrase. Weight word starts by
// character count and keep the provider's timestamps intact on enhanced LRC.
function karaokeLine(line, end) {
    if (!line || line.words?.length || !(end > line.time)) return line
    const words = []
    const tokens = /\S+/g
    let token
    while ((token = tokens.exec(line.text)) !== null) {
        words.push({
            start: token.index,
            time: line.time + (end - line.time) * token.index / line.text.length
        })
    }
    return { text: line.text, time: line.time, end: end, words: words }
}
