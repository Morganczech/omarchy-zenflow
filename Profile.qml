import QtQuick
import QtCore

Item {
    id: profile
    property alias language: saved.language
    property alias recording: saved.recording
    readonly property var history: {
        try {
            const rows = JSON.parse(saved.entries)
            return Array.isArray(rows) ? rows.filter(r => r && profile.modes.includes(r.mode)
                && Number.isFinite(r.at) && Number.isFinite(r.ms) && r.ms > 0) : []
        } catch (_) { return [] }
    }
    readonly property var modes: ["Breathing", "Meditation", "Stretch", "Rest"]
    function record(mode: string, ms: double) {
        if (recording && ms > 0 && profile.modes.includes(mode))
        {
            saved.entries = JSON.stringify(history.concat([{at: Date.now(), mode: mode, ms: ms}]))
            saved.sync()
        }
    }
    function clearHistory() { saved.entries = "[]"; saved.sync() }
    function summary(since: double, mode: string): string {
        const rows = history.filter(r => r.at >= since && r.mode === mode)
        const seconds = Math.round(rows.reduce((sum, r) => sum + r.ms, 0) / 1000)
        return rows.length + " × · " + Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
    }
    property url storageLocation: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/zenflow/profile.ini"
    Settings {
        id: saved
        location: profile.storageLocation
        property string language: "en"
        property bool recording: false
        property string entries: "[]"
    }
}
