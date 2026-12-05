import QtQuick

Item {
    id: timer
    property string status: "idle"
    property int duration: 0
    property int remaining: 0
    property double deadline: 0
    property var focusScreen: null
    signal started()
    signal completed()
    readonly property string clock: {
        const seconds = Math.ceil(remaining / 1000)
        return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
    }

    function start(minutes: int) {
        if (status !== "idle" || minutes < 1 || minutes > 180) return
        duration = minutes * 60000
        remaining = duration
        resume()
        started()
    }
    function resume() {
        if (remaining <= 0 || status === "running") return
        deadline = Date.now() + remaining
        status = "running"
    }
    function sample(now: double) {
        if (status !== "running") return
        remaining = Math.min(remaining, Math.max(0, deadline - now))
        if (remaining === 0) {
            status = "done"
            completed()
        }
    }
    function pause() {
        sample(Date.now())
        if (status === "running") status = "paused"
    }
    function stop() {
        status = "idle"
        remaining = 0
        focusScreen = null
    }
    Timer {
        interval: 200
        repeat: true
        running: timer.status === "running"
        onTriggered: timer.sample(Date.now())
    }
}
