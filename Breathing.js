const presets = [
    {name: "Relaxation", phases: [4, 0, 6, 0]},
    {name: "Box Breathing", phases: [4, 4, 4, 4]},
    {name: "4-7-8", phases: [4, 7, 8, 0]},
    {name: "Balanced Breathing", phases: [5, 0, 5, 0]}
]

function valid(pattern) {
    return pattern && typeof pattern.name === "string" && pattern.name.trim().length > 0
        && pattern.name.length <= 48 && Array.isArray(pattern.phases) && pattern.phases.length === 4
        && pattern.phases.every((n, i) => Number.isInteger(n) && n >= (i % 2 ? 0 : 1) && n <= 60)
}

function customs(entries) {
    const seen = new Set(presets.map(p => p.name))
    return (Array.isArray(entries) ? entries : []).filter(p => {
        if (!valid(p) || seen.has(p.name)) return false
        seen.add(p.name)
        return true
    })
}

function cycleMs(pattern) {
    return pattern.phases.reduce((sum, n) => sum + n, 0) * 1000
}

function position(pattern, elapsed) {
    const length = cycleMs(pattern)
    let offset = elapsed % length
    for (let i = 0; i < 4; ++i) {
        const duration = pattern.phases[i] * 1000
        if (offset < duration)
            return {phase: i, fraction: offset / duration, left: Math.ceil((duration - offset) / 1000),
                    cycles: Math.floor(elapsed / length)}
        offset -= duration
    }
}
