.pragma library

// WCAG 2.x contrast helpers for solid foreground/background pairs.
// Eight-digit Raohane colors use alpha-first notation; accent roles are opaque,
// so the alpha byte is intentionally ignored for luminance evaluation.

function rgbChannels(value) {
    let hex = String(value ?? "").trim()
    if (/^#[0-9a-fA-F]{8}$/.test(hex))
        hex = "#" + hex.slice(3)
    if (!/^#[0-9a-fA-F]{6}$/.test(hex))
        return null

    return [
        parseInt(hex.slice(1, 3), 16) / 255,
        parseInt(hex.slice(3, 5), 16) / 255,
        parseInt(hex.slice(5, 7), 16) / 255
    ]
}

function linearChannel(value) {
    return value <= 0.04045
        ? value / 12.92
        : Math.pow((value + 0.055) / 1.055, 2.4)
}

function relativeLuminance(value) {
    const channels = rgbChannels(value)
    if (!channels)
        return Number.NaN
    return 0.2126 * linearChannel(channels[0])
        + 0.7152 * linearChannel(channels[1])
        + 0.0722 * linearChannel(channels[2])
}

function contrastRatio(foreground, background) {
    const foregroundLuminance = relativeLuminance(foreground)
    const backgroundLuminance = relativeLuminance(background)
    if (!Number.isFinite(foregroundLuminance) || !Number.isFinite(backgroundLuminance))
        return 0

    const lighter = Math.max(foregroundLuminance, backgroundLuminance)
    const darker = Math.min(foregroundLuminance, backgroundLuminance)
    return (lighter + 0.05) / (darker + 0.05)
}

function accessibleForeground(background, preferred) {
    const candidate = String(preferred ?? "").trim()
    if (contrastRatio(candidate, background) >= 4.5)
        return candidate

    const light = "#ffffff"
    const dark = "#171717"
    return contrastRatio(light, background) >= contrastRatio(dark, background)
        ? light
        : dark
}
