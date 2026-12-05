import QtQuick
import QtTest
import "../WeekStats.js" as Stats

TestCase {
    name: "WeekStats"
    function test_boundaries() {
        const date = new Date(2026, 11, 5)
        const rows = [
            {at: new Date(2026, 10, 29, 23, 59).getTime(), mode: "Breathing", ms: 5000},
            {at: new Date(2026, 10, 30).getTime(), mode: "Breathing", ms: 12000},
            {at: new Date(2026, 11, 6, 23, 59).getTime(), mode: "Meditation", ms: 60000},
            {at: new Date(2026, 11, 7).getTime(), mode: "Meditation", ms: 90000}
        ]
        const result = Stats.week(rows, date, 0)
        compare(result.count, 2)
        compare(result.ms, 72000)
        compare(result.days[0].ms, 12000)
        compare(result.days[6].ms, 60000)
        compare(Stats.week(rows, date, -1).count, 1)
        compare(Stats.week([], date, 0).ms, 0)
    }
}
