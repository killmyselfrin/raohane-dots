.pragma library

// Logical coordinates. The layer-shell anchor places the window; retain the
// bar clearance separately from the visible gap between adjacent surfaces.
function systemPanel(screenWidth, screenHeight, vertical, barRight, barBottom, barHeight, extraInset) {
    const gap = 12
    const cross = vertical ? screenWidth : screenHeight
    const inset = Math.min(Math.max(0, extraInset), Math.max(0, cross - 260))
    const reserve = vertical ? Math.max(inset, Math.min(82, Math.max(48, barHeight + 18)))
        : Math.max(inset, barHeight + 12)
    return {
        gap: gap,
        right: !vertical || barRight,
        bottom: !vertical && barBottom,
        width: Math.max(1, screenWidth - 2 * gap - (vertical ? reserve : 0)),
        height: Math.max(1, screenHeight - 2 * gap - (vertical ? 0 : reserve)),
        leftMargin: gap + (vertical && !barRight ? inset : 0),
        rightMargin: gap + (vertical && barRight ? inset : 0),
        topMargin: gap + (!vertical && !barBottom ? inset : 0),
        bottomMargin: gap + (!vertical && barBottom ? inset : 0),
        enterX: vertical ? (barRight ? 8 : -8) : 0,
        enterY: vertical ? 0 : (barBottom ? 8 : -8)
    }
}

// Use the same logical coordinates for the top bar and the launcher layer.
function horizontalBar(height, scale, surface) {
    const podHeight = Math.max(34, Math.min(64, Math.round(height * scale)))
    const outerGap = surface === "hug" || surface === "panel" ? 0 : 6
    const baseHeight = Math.max(40, podHeight + 2 * outerGap)
    const launcherStretch = 9
    return {
        podHeight: podHeight,
        outerGap: outerGap,
        baseHeight: baseHeight,
        launcherStretch: launcherStretch,
        launcherTop: Math.ceil(outerGap + (baseHeight + podHeight) / 2) + launcherStretch + 6
    }
}

function launcherCanDock(vertical, bottom, surface, preset, showBackground, centeredModules) {
    return !vertical && !bottom && surface !== "panel" && preset !== "halo"
        && preset !== "orbit" && showBackground && centeredModules.includes("context")
}
