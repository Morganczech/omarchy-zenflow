import QtQuick
import "Breathing.js" as Breathing

Item {
    id: session
    property string status: "idle"
    property var pattern: Breathing.presets[0]
    property int total: 0
    property int elapsed: 0
    property double lastSample: 0
    readonly property var position: Breathing.position(pattern, elapsed)

    function start(selected: var, limit: int, byCycles: bool) {
        if (!Breathing.valid(selected) || limit < 1 || limit > 120) return
        pattern = {name: selected.name, phases: selected.phases.slice()}
        total = limit * (byCycles ? Breathing.cycleMs(pattern) : 60000)
        restart()
    }
    function restart() {
        if (total <= 0) return
        elapsed = 0
        resume()
    }
    function resume() {
        lastSample = Date.now()
        status = "running"
    }
    function sample(now: double) {
        if (status !== "running") return
        const delta = now - lastSample
        if (delta < 0 || delta > 2000) {
            status = "paused"
            return
        }
        lastSample = now
        elapsed = Math.min(total, elapsed + delta)
        if (elapsed === total) status = "done"
    }
    function pause() {
        sample(Date.now())
        if (status === "running") status = "paused"
    }
    function stop() {
        status = "idle"
        elapsed = 0
        total = 0
    }
    Timer {
        interval: 100
        repeat: true
        running: session.status === "running"
        onTriggered: session.sample(Date.now())
    }
}
