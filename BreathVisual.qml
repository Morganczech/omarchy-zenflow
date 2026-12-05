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
    function box(ctx, size) {
        const edge = size * 0.72
        const start = (size - edge) / 2
        ctx.strokeRect(start, start, edge, edge)
        const travel = outlineProgress * 4
        const side = Math.floor(travel) % 4
        const part = travel % 1
        const x = [part, 1, 1 - part, 0][side]
        const y = [0, part, 1, 1 - part][side]
        disk(ctx, start + x * edge, start + y * edge, size * 0.055, accent)
    }
    function wave(ctx, size) {
        const duration = phases.reduce((sum, n) => sum + n, 0)
        const x = seconds => size * (0.06 + 0.88 * seconds / duration)
        const y = amplitude => size * (0.80 - 0.60 * amplitude)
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
        ctx.stroke()
        const before = phases.slice(0, phase).reduce((sum, n) => sum + n, 0)
        disk(ctx, x(before + phases[phase] * fraction), y(fullness), size * 0.05, accent)
    }
    function bloom(ctx, size) {
        ctx.translate(size / 2, size / 2)
        ctx.globalAlpha = 0.55
        const reach = size * (0.06 + fullness * 0.19)
        const radius = size * (0.10 + fullness * 0.10)
        for (let i = 0; i < 6; ++i) {
            disk(ctx, 0, -reach, radius, accent)
            ctx.rotate(Math.PI / 3)
        }
        ctx.globalAlpha = 1
        disk(ctx, 0, 0, radius * 0.55, accent)
        // The flower holds its size during a breath hold. The outer arc
        // continues to show elapsed time within the current phase.
        ctx.beginPath()
        ctx.arc(0, 0, size * 0.47, -Math.PI / 2, -Math.PI / 2 + fraction * 2 * Math.PI)
        ctx.stroke()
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
        ctx.lineWidth = Math.max(1, size * 0.025)
        if (styleName === "Box") box(ctx, size)
        else if (styleName === "Wave") wave(ctx, size)
        else if (styleName === "Bloom") bloom(ctx, size)
        else disk(ctx, size / 2, size / 2, size * (0.22 + 0.25 * fullness), accent)
    }
}
