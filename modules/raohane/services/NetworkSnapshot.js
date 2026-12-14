.pragma library

// nmcli -t -m multiline device show, with GENERAL.DEVICE first in each block.
function devices(output) {
    const rows = []
    let current = null
    for (const line of output.split("\n")) {
        const colon = line.indexOf(":")
        if (colon < 0)
            continue
        const key = line.slice(0, colon)
        const value = line.slice(colon + 1).replace(/\\([:\\])/g, "$1")
        if (key === "GENERAL.DEVICE") {
            current = { device: value, type: "", state: 0, name: "", ip: "" }
            rows.push(current)
        } else if (current) {
            if (key === "GENERAL.TYPE")
                current.type = value
            else if (key === "GENERAL.STATE")
                current.state = parseInt(value, 10)
            else if (key === "GENERAL.CONNECTION")
                current.name = value === "--" ? "" : value
            else if (/^IP4\.ADDRESS(\[\d+\])?$/.test(key) && !current.ip) {
                const address = value.split("/")[0]
                if (/^\d{1,3}(\.\d{1,3}){3}$/.test(address))
                    current.ip = address
            }
        }
    }
    const wifi = rows.filter(row => row.type === "wifi")
    return {
        active: wifi.find(row => row.state === 100),
        wired: rows.find(row => row.type === "ethernet" && row.state === 100),
        connecting: wifi.some(row => row.state >= 40 && row.state < 100)
    }
}

function activeRadios(output) {
    const radios = []
    for (const line of output.split("\n")) {
        const match = /^yes:(\d+):((?:\\.|[^:\\])+):(.*)$/.exec(line)
        if (match) {
            radios.push({
                device: match[2].replace(/\\([:\\])/g, "$1"),
                strength: Math.min(100, Number(match[1])),
                ssid: match[3].replace(/\\([:\\])/g, "$1")
            })
        }
    }
    return radios
}
