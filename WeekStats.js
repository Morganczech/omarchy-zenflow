function week(history, today, offset) {
    const monday = new Date(today)
    monday.setHours(0, 0, 0, 0)
    monday.setDate(monday.getDate() - (monday.getDay() + 6) % 7 + offset * 7)
    const days = []
    const totals = {Breathing: 0, Meditation: 0, Stretch: 0, Rest: 0}
    let count = 0
    for (let i = 0; i < 7; ++i) {
        const date = new Date(monday)
        date.setDate(date.getDate() + i)
        days.push({date: date, ms: 0, modes: {Breathing: 0, Meditation: 0, Stretch: 0, Rest: 0}})
    }
    const end = new Date(days[6].date)
    end.setDate(end.getDate() + 1)
    for (const row of history) {
        if (row.at < monday.getTime() || row.at >= end.getTime()) continue
        const day = days[(new Date(row.at).getDay() + 6) % 7]
        day.ms += row.ms
        day.modes[row.mode] += row.ms
        totals[row.mode] += row.ms
        ++count
    }
    const best = {}
    for (const mode of Object.keys(totals)) {
        best[mode] = days.reduce((top, day) =>
            day.modes[mode] > (top?.modes[mode] ?? 0) ? day : top, null)
    }
    return {best: best, days: days, totals: totals, count: count, ms: days.reduce((sum, day) => sum + day.ms, 0),
            max: Math.max(1, ...days.map(day => day.ms))}
}

function duration(ms) {
    const s = Math.round(ms / 1000)
    if (s >= 3600) return Math.floor(s / 3600) + " h " + Math.floor(s % 3600 / 60) + " min"
    if (s >= 60) return Math.floor(s / 60) + " min" + (s % 60 ? " " + s % 60 + " s" : "")
    return s + " s"
}
