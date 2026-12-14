.pragma library

// Pigments belong to the rose illustration, not to the shell's controls.
// A little of the wallpaper accent shifts them with the rest of the map.
function pigment(tint, r, g, b, weight) {
    const mix = (base, role) => Math.round(base * (1 - weight) + role * 255 * weight)
    return "rgb(" + mix(r, tint.r) + "," + mix(g, tint.g) + "," + mix(b, tint.b) + ")"
}

function colors(tint, guide) {
    return {
        stem: guide,
        green: pigment(tint, 69, 92, 83, 0.19),
        leafLight: pigment(tint, 117, 149, 123, 0.18),
        leafDark: pigment(tint, 29, 47, 42, 0.11),
        shadow: pigment(tint, 43, 14, 30, 0.10),
        wine: pigment(tint, 96, 27, 55, 0.13),
        red: pigment(tint, 165, 48, 77, 0.13),
        rose: pigment(tint, 215, 83, 104, 0.15),
        rim: pigment(tint, 248, 157, 165, 0.17)
    }
}

function sample(edge, t) {
    const u = 1 - t
    const a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
    const x = edge.x + a * edge.startX + b * edge.controlX1 + c * edge.controlX2 + d * edge.endX
    const y = edge.y + a * edge.startY + b * edge.controlY1 + c * edge.controlY2 + d * edge.endY
    const dx = u * u * (edge.controlX1 - edge.startX) + 2 * u * t * (edge.controlX2 - edge.controlX1)
        + t * t * (edge.endX - edge.controlX2)
    const dy = u * u * (edge.controlY1 - edge.startY) + 2 * u * t * (edge.controlY2 - edge.controlY1)
        + t * t * (edge.endY - edge.controlY2)
    return { x: x, y: y, angle: Math.atan2(dy, dx) }
}

function thorn(ctx, p, side, size, palette) {
    ctx.save()
    ctx.translate(p.x, p.y)
    ctx.rotate(p.angle)
    ctx.scale(size, size * side)
    ctx.fillStyle = palette.green
    ctx.beginPath()
    ctx.moveTo(-2, 0)
    ctx.bezierCurveTo(1, 1, 3.4, 5.3, 7, 6)
    ctx.quadraticCurveTo(3.9, 3.2, 3.2, 0)
    ctx.closePath()
    ctx.fill()
    ctx.restore()
}

function leaf(ctx, p, side, size, palette) {
    ctx.save()
    ctx.translate(p.x, p.y)
    ctx.rotate(p.angle - side * 0.13)
    ctx.scale(size, size * side)
    const fill = ctx.createLinearGradient(0, 0, 13, 11)
    fill.addColorStop(0, palette.leafDark)
    fill.addColorStop(0.58, palette.green)
    fill.addColorStop(1, palette.leafLight)
    ctx.fillStyle = fill
    ctx.beginPath()
    ctx.moveTo(0, 0)
    ctx.bezierCurveTo(0.6, 6.7, 6.2, 11.6, 14.8, 11)
    ctx.bezierCurveTo(12.2, 5.8, 7.5, 1.4, 0, 0)
    ctx.fill()
    ctx.strokeStyle = palette.leafLight
    ctx.lineWidth = 0.48
    ctx.beginPath()
    ctx.moveTo(1, 1)
    ctx.quadraticCurveTo(7.5, 5.5, 13.4, 10.1)
    ctx.moveTo(6, 5)
    ctx.lineTo(5, 7.4)
    ctx.moveTo(9, 7.1)
    ctx.lineTo(10.3, 5.7)
    ctx.stroke()
    ctx.restore()
}

function petal(ctx, radius, rotation, spread, base, face, edge, gleam) {
    ctx.save()
    ctx.rotate(rotation)
    ctx.scale(radius, radius * spread)
    const fill = ctx.createLinearGradient(0.03, -0.10, 0.94, -0.24)
    fill.addColorStop(0, base)
    fill.addColorStop(0.72, face)
    fill.addColorStop(1, edge)
    ctx.fillStyle = fill
    ctx.beginPath()
    ctx.moveTo(-0.15, 0.07)
    ctx.bezierCurveTo(0.12, -0.25, 0.41, -0.68, 0.74, -0.51)
    ctx.bezierCurveTo(0.87, -0.53, 1.04, -0.36, 1.02, -0.15)
    ctx.bezierCurveTo(1.13, 0.01, 0.95, 0.27, 0.78, 0.33)
    ctx.bezierCurveTo(0.50, 0.55, 0.17, 0.29, -0.15, 0.07)
    ctx.closePath()
    ctx.fill()

    ctx.strokeStyle = gleam
    ctx.lineWidth = 0.043
    ctx.beginPath()
    ctx.moveTo(0.57, -0.51)
    ctx.bezierCurveTo(0.83, -0.57, 1.05, -0.39, 1.02, -0.15)
    ctx.stroke()
    ctx.restore()
}

function rose(ctx, radius, opening, palette, angle) {
    ctx.save()
    ctx.rotate(angle - (1 - opening) * 0.22)
    const r = radius * (0.32 + opening * 0.68)
    // Different petal sizes and row rotations keep the flower from turning
    // into a flat icon. The rim is applied only to the lit fold of each petal.
    ctx.fillStyle = palette.shadow
    ctx.beginPath()
    ctx.arc(0, 0, r * 0.92, 0, Math.PI * 2)
    ctx.fill()
    for (let i = 0; i < 6; ++i)
        petal(ctx, r * (i % 3 === 0 ? 1 : 0.91), i * 1.046,
              0.92 + i % 3 * 0.08, palette.shadow, palette.wine, palette.red, palette.rose)
    for (let i = 0; i < 5; ++i)
        petal(ctx, r * (i % 2 ? 0.69 : 0.78), 0.38 + i * 1.257,
              1.06, palette.wine, palette.red, palette.rose, palette.rim)
    for (let i = 0; i < 3; ++i)
        petal(ctx, r * (0.54 - i * 0.065), -0.54 + i * 2.094,
              0.95, palette.wine, palette.red, palette.rose, palette.rim)

    ctx.strokeStyle = palette.shadow
    ctx.lineWidth = Math.max(0.5, r * 0.07)
    ctx.beginPath()
    ctx.moveTo(-0.25 * r, 0.07 * r)
    ctx.bezierCurveTo(-0.08 * r, -0.16 * r, 0.25 * r, -0.17 * r, 0.19 * r, 0.03 * r)
    ctx.bezierCurveTo(0.16 * r, 0.15 * r, -0.10 * r, 0.19 * r, -0.09 * r, 0.04 * r)
    ctx.stroke()
    ctx.restore()
}

function bud(ctx, size, palette) {
    ctx.save()
    ctx.scale(size, size)
    const fill = ctx.createLinearGradient(0, 2, -2, -5)
    fill.addColorStop(0, palette.wine)
    fill.addColorStop(0.78, palette.rose)
    fill.addColorStop(1, palette.rim)
    ctx.fillStyle = fill
    ctx.beginPath()
    ctx.moveTo(0, 3)
    ctx.bezierCurveTo(-5.4, 0.3, -3.2, -3.9, -1.6, -6.5)
    ctx.bezierCurveTo(3.2, -5.3, 4.7, 0.6, 0, 3)
    ctx.fill()
    ctx.fillStyle = palette.green
    ctx.beginPath()
    ctx.moveTo(0, 4.1)
    ctx.quadraticCurveTo(-3.2, 2.1, -3.7, -0.8)
    ctx.lineTo(0, 2)
    ctx.lineTo(2.6, -0.3)
    ctx.quadraticCurveTo(2.8, 3, 0, 4.1)
    ctx.fill()
    ctx.restore()
}

function sprig(ctx, p, size, side, opening, connected, palette, index) {
    ctx.save()
    ctx.translate(p.x, p.y)
    ctx.rotate(p.angle)
    const lift = 22 * side * size
    ctx.strokeStyle = palette.green
    ctx.lineWidth = 1.1
    ctx.beginPath()
    ctx.moveTo(0, 0)
    ctx.bezierCurveTo(2 * size, -lift * 0.6, 11 * size, -lift * 0.87, 14 * size, -lift)
    ctx.stroke()
    ctx.translate(14 * size, -lift)
    if (connected)
        rose(ctx, (index === 0 || index === 2 ? 14.6 : 11.8) * size,
             Math.max(0, Math.min(1, (opening - index * 0.07) / 0.78)), palette, -0.7 + index * 0.45)
    else
        bud(ctx, size * 0.87, palette)
    ctx.restore()
}

function decorationSize(length) {
    return Math.min(1.15, Math.max(0.64, length / 158))
}

function flowerAnchor(edge, index) {
    // Shift the upper blooms inward on the wider orbit so their full
    // silhouettes clear the telemetry cards at either sway extreme.
    const slot = index < 2 ? (edge.length >= 153 && index === 0 ? 0.57 : 0.49)
        : 0.64 + (index % 2) * 0.06
    return sample(edge, slot)
}

function drawFlower(ctx, x, y, angle, length, index, opening, connected, palette) {
    ctx.save()
    ctx.globalAlpha = connected ? 1 : 0.44
    ctx.lineCap = "round"
    sprig(ctx, { x: x, y: y, angle: angle }, decorationSize(length), index % 2 ? -1 : 1,
          opening, connected, palette, index)
    ctx.restore()
}

function drawBranch(ctx, edge, index, connected, palette) {
    const size = decorationSize(edge.length)
    const side = index % 2 ? -1 : 1
    ctx.save()
    ctx.globalAlpha = connected ? 1 : 0.44
    ctx.lineCap = "round"
    ctx.lineJoin = "round"
    ctx.beginPath()
    ctx.moveTo(edge.x + edge.startX, edge.y + edge.startY)
    ctx.bezierCurveTo(edge.x + edge.controlX1, edge.y + edge.controlY1,
                      edge.x + edge.controlX2, edge.y + edge.controlY2,
                      edge.x + edge.endX, edge.y + edge.endY)
    ctx.strokeStyle = palette.leafDark
    ctx.lineWidth = 2.45
    ctx.stroke()
    ctx.strokeStyle = palette.green
    ctx.lineWidth = 1.35
    ctx.stroke()
    ctx.strokeStyle = palette.stem
    ctx.globalAlpha *= 0.43
    ctx.lineWidth = 0.48
    ctx.stroke()
    ctx.globalAlpha = connected ? 1 : 0.44

    thorn(ctx, sample(edge, 0.47), -side, size, palette)
    thorn(ctx, sample(edge, 0.76), side, size, palette)
    thorn(ctx, sample(edge, 0.86), -side, size * 0.86, palette)
    leaf(ctx, sample(edge, 0.57), side, size, palette)
    if (size >= 0.82)
        leaf(ctx, sample(edge, 0.80), -side, size * 0.78, palette)

    if (size >= 0.97 && index % 2 === 0) {
        const p = sample(edge, 0.54)
        ctx.save()
        ctx.translate(p.x, p.y)
        ctx.rotate(p.angle + Math.PI * 0.18 * side)
        ctx.strokeStyle = palette.green
        ctx.lineWidth = 0.85
        ctx.beginPath()
        ctx.moveTo(0, 0)
        ctx.quadraticCurveTo(-3, 8 * side, 4, 12 * side)
        ctx.stroke()
        ctx.translate(4, 12 * side)
        ctx.rotate(side * 1.8)
        bud(ctx, size * 0.8, palette)
        ctx.restore()
    }
    ctx.restore()
}
