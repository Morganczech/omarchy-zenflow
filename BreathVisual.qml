import QtQuick

Canvas {
    id: visual
    required property string styleName
    required property color accent
    required property color track
    required property var phases
    required property int phase
    required property real fraction

    // Give each active phase an equal portion of the outline. For box breathing
    // this places each transition at a corner, even with custom phase lengths.
    readonly property real outlineProgress: (phases.slice(0, phase).filter(n => n > 0).length + fraction)
        / phases.filter(n => n > 0).length
    readonly property real fullness: level(phase, fraction)
    function level(index: int, part: real): real {
        return [part, 1, 1 - part, 0][index]
    }
    function disk(ctx, x, y, radius, fill) {
        ctx.beginPath()
        ctx.arc(x, y, radius, 0, Math.PI * 2)
        ctx.fillStyle = fill
        ctx.fill()
    }
    function circle(ctx, size) {
        const cx = size / 2
        const cy = size / 2
        // Outer guide ring
        ctx.save()
        ctx.globalAlpha = 0.20
        ctx.strokeStyle = track
        ctx.beginPath()
        ctx.arc(cx, cy, size * 0.46, 0, Math.PI * 2)
        ctx.stroke()
        // Soft breathing halo
        const outerR = size * (0.23 + 0.23 * fullness)
        ctx.globalAlpha = 0.22
        disk(ctx, cx, cy, outerR, accent)
        // Main breathing orb
        ctx.globalAlpha = 0.92
        disk(ctx, cx, cy, size * (0.16 + 0.21 * fullness), accent)
        // Subtle luminous core
        ctx.globalAlpha = 0.35
        disk(ctx, cx, cy, size * (0.07 + 0.06 * fullness), track)
        ctx.restore()
    }
    function box(ctx, size) {
        const edge = size * 0.72
        const start = (size - edge) / 2
        const end = start + edge
        ctx.save()
        ctx.lineCap = "round"
        ctx.lineJoin = "round"
        // Base guide square
        ctx.globalAlpha = 0.24
        ctx.strokeStyle = track
        ctx.strokeRect(start, start, edge, edge)

        const travel = outlineProgress * 4
        const side = Math.floor(travel) % 4
        const part = travel % 1
        const x = [part, 1, 1 - part, 0][side]
        const y = [0, part, 1, 1 - part][side]
        const px = start + x * edge
        const py = start + y * edge

        // Active trail along traversed edges
        ctx.globalAlpha = 0.85
        ctx.strokeStyle = accent
        ctx.beginPath()
        ctx.moveTo(start, start)
        if (side >= 1) ctx.lineTo(end, start)
        if (side >= 2) ctx.lineTo(end, end)
        if (side >= 3) ctx.lineTo(start, end)
        ctx.lineTo(px, py)
        ctx.stroke()

        // Glow + bead
        ctx.globalAlpha = 0.24
        disk(ctx, px, py, size * 0.095, accent)
        ctx.globalAlpha = 1
        disk(ctx, px, py, size * 0.052, accent)
        ctx.restore()
    }
    function wave(ctx, size) {
        const duration = phases.reduce((sum, n) => sum + n, 0)
        const x = seconds => size * (0.06 + 0.88 * seconds / duration)
        const y = amplitude => size * (0.80 - 0.60 * amplitude)
        const before = phases.slice(0, phase).reduce((sum, n) => sum + n, 0)
        const nowSeconds = before + phases[phase] * fraction
        const px = x(nowSeconds)
        const py = y(fullness)

        ctx.save()
        ctx.lineCap = "round"
        ctx.lineJoin = "round"

        // Soft fill under full curve
        let offset = 0
        ctx.beginPath()
        ctx.moveTo(x(0), y(0))
        for (let i = 0; i < phases.length; ++i) {
            if (!phases[i]) continue
            for (let step = 1; step <= 16; ++step) {
                const f = step / 16
                ctx.lineTo(x(offset + phases[i] * f), y(level(i, f)))
            }
            offset += phases[i]
        }
        ctx.globalAlpha = 0.30
        ctx.strokeStyle = track
        ctx.stroke()

        ctx.lineTo(x(duration), y(0))
        ctx.closePath()
        ctx.globalAlpha = 0.10
        ctx.fillStyle = accent
        ctx.fill()

        // Active elapsed curve
        offset = 0
        ctx.beginPath()
        ctx.moveTo(x(0), y(0))
        for (let i = 0; i < phase; ++i) {
            if (!phases[i]) continue
            for (let step = 1; step <= 16; ++step) {
                const f = step / 16
                ctx.lineTo(x(offset + phases[i] * f), y(level(i, f)))
            }
            offset += phases[i]
        }
        if (phases[phase] > 0) {
            for (let step = 1; step <= 16; ++step) {
                const f = fraction * (step / 16)
                ctx.lineTo(x(offset + phases[phase] * f), y(level(phase, f)))
            }
        }
        ctx.globalAlpha = 0.90
        ctx.strokeStyle = accent
        ctx.stroke()

        // Glow + bead
        ctx.globalAlpha = 0.24
        disk(ctx, px, py, size * 0.088, accent)
        ctx.globalAlpha = 1
        disk(ctx, px, py, size * 0.048, accent)
        ctx.restore()
    }
    function bloom(ctx, size) {
        ctx.save()
        ctx.translate(size / 2, size / 2)
        // Outer phase guide track
        ctx.globalAlpha = 0.18
        ctx.strokeStyle = track
        ctx.beginPath()
        ctx.arc(0, 0, size * 0.46, 0, Math.PI * 2)
        ctx.stroke()
        // Outer phase progress arc
        ctx.globalAlpha = 0.9
        ctx.strokeStyle = accent
        ctx.lineCap = "round"
        ctx.beginPath()
        ctx.arc(0, 0, size * 0.46, -Math.PI / 2, -Math.PI / 2 + fraction * 2 * Math.PI)
        ctx.stroke()

        // Petals
        ctx.globalAlpha = 0.44
        const reach = size * (0.06 + fullness * 0.18)
        const radius = size * (0.095 + fullness * 0.095)
        for (let i = 0; i < 6; ++i) {
            disk(ctx, 0, -reach, radius, accent)
            ctx.rotate(Math.PI / 3)
        }
        ctx.globalAlpha = 0.95
        disk(ctx, 0, 0, radius * 0.56, accent)
        ctx.restore()
    }
    onStyleNameChanged: requestPaint()
    onAccentChanged: requestPaint()
    onTrackChanged: requestPaint()
    onPhasesChanged: requestPaint()
    onPhaseChanged: requestPaint()
    onFractionChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        ctx.clearRect(0, 0, width, height)
        const size = Math.min(width, height)
        ctx.translate((width - size) / 2, (height - size) / 2)
        ctx.strokeStyle = track
        ctx.lineWidth = Math.max(1.5, size * 0.025)
        if (styleName === "Box") box(ctx, size)
        else if (styleName === "Wave") wave(ctx, size)
        else if (styleName === "Bloom") bloom(ctx, size)
        else circle(ctx, size)
    }
}
