.pragma library

// The leaves, thorns and blossoms stay in the guide layer, never in the
// input tree. All distances are in logical px, scaled for the compact map.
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

function thorn(ctx, p, side, size, stem) {
    ctx.save()
    ctx.translate(p.x, p.y)
    ctx.rotate(p.angle)
    ctx.scale(size, size * side)
    ctx.fillStyle = stem
    ctx.beginPath()
    ctx.moveTo(-2, 0)
    ctx.quadraticCurveTo(0.5, 2.4, 6, 6.7)
    ctx.quadraticCurveTo(3.9, 2.1, 3.2, 0)
    ctx.closePath()
    ctx.fill()
    ctx.restore()
}

function leaf(ctx, p, side, size, palette) {
    ctx.save()
    ctx.translate(p.x, p.y)
    ctx.rotate(p.angle)
    ctx.scale(size, size * side)
    ctx.beginPath()
    ctx.moveTo(0, 0)
    ctx.quadraticCurveTo(0.2, 7.7, 11.6, 9.5)
    ctx.quadraticCurveTo(9.4, 1.5, 0, 0)
    ctx.fillStyle = palette.leaf
    ctx.fill()
    ctx.lineWidth = 0.65
    ctx.strokeStyle = palette.stem
    ctx.stroke()
    ctx.beginPath()
    ctx.moveTo(1, 1)
    ctx.quadraticCurveTo(6, 4.7, 9.4, 7.6)
    ctx.stroke()
    ctx.restore()
}

function rose(ctx, radius, opening, palette, angle) {
    ctx.save()
    ctx.rotate(angle)
    const r = radius * (0.32 + opening * 0.68)
    // An irregular five-petal silhouette with two nested whorls reads as a
    // rose at small sizes, rather than a generic circle or five-dot flower.
    ctx.beginPath()
    for (let i = 0; i < 5; ++i) {
        const a = i * 2 * Math.PI / 5
        const b = (i + 1) * 2 * Math.PI / 5
        const m = (a + b) * 0.5
        const lobe = r * (i % 2 ? 1.17 : 1.38)
        if (i === 0)
            ctx.moveTo(r * Math.cos(a), r * Math.sin(a))
        ctx.quadraticCurveTo(lobe * Math.cos(m), lobe * Math.sin(m),
                             r * Math.cos(b), r * Math.sin(b))
    }
    ctx.closePath()
    ctx.fillStyle = palette.petal
    ctx.fill()
    ctx.strokeStyle = palette.edge
    ctx.lineWidth = 0.75
    ctx.stroke()

    ctx.beginPath()
    ctx.moveTo(-0.88 * r, 0.19 * r)
    ctx.bezierCurveTo(-0.46 * r, -0.75 * r, 0.76 * r, -0.83 * r, 0.68 * r, -0.08 * r)
    ctx.bezierCurveTo(0.57 * r, 0.56 * r, -0.46 * r, 0.51 * r, -0.34 * r, -0.04 * r)
    ctx.bezierCurveTo(-0.24 * r, -0.42 * r, 0.42 * r, -0.33 * r, 0.30 * r, 0.02 * r)
    ctx.bezierCurveTo(0.23 * r, 0.21 * r, -0.09 * r, 0.18 * r, -0.10 * r, 0.04 * r)
    ctx.strokeStyle = palette.fold
    ctx.lineWidth = 0.72
    ctx.stroke()
    ctx.restore()
}

function draw(ctx, edge, index, opening, connected, palette) {
    const size = Math.min(1.05, Math.max(0.60, edge.length / 160))
    const side = index % 2 ? -1 : 1
    ctx.save()
    ctx.globalAlpha = connected ? 1 : 0.55
    ctx.lineCap = "round"
    ctx.lineJoin = "round"
    ctx.strokeStyle = palette.stem
    ctx.lineWidth = 1.5
    ctx.beginPath()
    ctx.moveTo(edge.x + edge.startX, edge.y + edge.startY)
    ctx.bezierCurveTo(edge.x + edge.controlX1, edge.y + edge.controlY1,
                      edge.x + edge.controlX2, edge.y + edge.controlY2,
                      edge.x + edge.endX, edge.y + edge.endY)
    ctx.stroke()

    thorn(ctx, sample(edge, 0.50), -side, size, palette.stem)
    thorn(ctx, sample(edge, 0.76), side, size, palette.stem)
    thorn(ctx, sample(edge, 0.85), -side, size * 0.86, palette.stem)
    leaf(ctx, sample(edge, 0.60), side, size, palette)
    if (size >= 0.82)
        leaf(ctx, sample(edge, 0.79), -side, size * 0.88, palette)

    const p = sample(edge, 0.66 + (index % 2) * 0.06)
    const lift = 15 * side * size
    ctx.save()
    ctx.translate(p.x, p.y)
    ctx.rotate(p.angle)
    ctx.strokeStyle = palette.stem
    ctx.lineWidth = 1.1
    ctx.beginPath()
    ctx.moveTo(0, 0)
    ctx.quadraticCurveTo(2 * size, -lift * 0.65, 12 * size, -lift)
    ctx.stroke()
    ctx.translate(12 * size, -lift)
    const bloom = connected ? Math.max(0, Math.min(1, (opening - index * 0.075) / 0.75)) : 0.22
    rose(ctx, (index === 0 || index === 2 ? 9.8 : 7.3) * size, bloom, palette, -0.6 + index * 0.42)
    ctx.restore()
    ctx.restore()
}
