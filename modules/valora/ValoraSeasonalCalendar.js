.pragma library

// Pure calendar helpers shared by the seasonal coordinator and deterministic tests.
// monthIndex follows JavaScript Date.getMonth(): January = 0, December = 11.

function seasonForMonth(monthIndex, hemisphere) {
    const month = Number(monthIndex)
    if (!Number.isInteger(month) || month < 0 || month > 11)
        return ""

    const south = String(hemisphere ?? "north").toLowerCase() === "south"
    const northSeasons = [
        "winter", "winter", "spring", "spring", "spring", "summer",
        "summer", "summer", "autumn", "autumn", "autumn", "winter"
    ]
    const southSeasons = [
        "summer", "summer", "autumn", "autumn", "autumn", "winter",
        "winter", "winter", "spring", "spring", "spring", "summer"
    ]
    return (south ? southSeasons : northSeasons)[month]
}

function newYearGreetingKey(year, monthIndex, day, hour, minute, lastPresentedKey, graceHours) {
    const y = Number(year)
    const month = Number(monthIndex)
    const d = Number(day)
    const h = Number(hour)
    const m = Number(minute)
    const grace = Math.max(0, Math.min(24, Number(graceHours)))

    if (!Number.isInteger(y) || y < 1970 || y > 9999
            || month !== 0 || d !== 1
            || !Number.isInteger(h) || h < 0 || h > 23
            || !Number.isInteger(m) || m < 0 || m > 59
            || !Number.isFinite(grace) || grace <= 0)
        return ""

    const key = "new-year:" + y
    if (String(lastPresentedKey ?? "") === key)
        return ""

    const minutesSinceMidnight = h * 60 + m
    if (minutesSinceMidnight >= grace * 60)
        return ""

    return key
}
