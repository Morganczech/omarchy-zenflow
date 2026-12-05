import "Strings.js" as Strings
import QtQuick
import QtMultimedia
import "AudioLibrary.js" as Library

Item {
    id: engine
    function trLabel(key: string): string { return Strings.translate(engine.hub?.language, key) }
    property var hub
    property var queue: []
    property int index: -1
    property string error: ""
    property real gain: 0
    property string pending: ""
    readonly property bool playing: music.playbackState === MediaPlayer.PlayingState
    readonly property bool paused: music.playbackState === MediaPlayer.PausedState
    readonly property bool hasOutput: devices.audioOutputs.length > 0
    readonly property string current: queue[index] || ""
    readonly property int remainingMinutes: sleep.interval / 60000
    property double sleepDeadline: 0
    property int sleepSeconds: 0
    readonly property string sleepClock: Math.floor(sleepSeconds / 60) + ":" + String(sleepSeconds % 60).padStart(2, "0")
    readonly property bool sleepActive: sleep.running

    function playList(urls, selected) {
        const safe = urls.filter(url => Library.local(url, false))
        if (!safe.includes(selected)) return
        queue = safe
        select(safe.indexOf(selected))
    }
    function select(i) {
        ramp.stop()
        pending = ""
        music.stop()
        index = i
        error = ""
        music.source = current
        gain = 0
        music.play()
        fade(1, "")
    }
    function step(direction) {
        if (queue.length) select((index + direction + queue.length) % queue.length)
    }
    function resume() {
        ramp.stop()
        pending = ""
        music.play()
        fade(1, "")
    }
    function fade(level, action) {
        ramp.stop()
        pending = action
        ramp.from = gain
        ramp.to = level
        ramp.duration = Math.max(0, Math.min(5000, hub?.prefs.fadeMs ?? 800))
        if (!ramp.duration || gain === level) { gain = level; finishFade(); return }
        ramp.start()
    }
    function finishFade() {
        const action = pending
        pending = ""
        if (action === "pause") music.pause()
        if (action === "stop") { music.stop(); sleep.stop() }
    }
    function stop() {
        sleep.stop()
        fade(0, "stop")
    }
    function setSleep(minutes) {
        sleep.stop()
        if (minutes > 0 && minutes <= 180) {
            sleep.interval = minutes * 60000
            sleepDeadline = Date.now() + sleep.interval
            sleepSeconds = minutes * 60
            sleep.start()
        }
    }
    function chime() {
        if (!hasOutput) return
        cue.stop()
        cue.play()
    }
    NumberAnimation { id: ramp; target: engine; property: "gain"; onFinished: engine.finishFade() }
    Timer { id: sleep; onTriggered: engine.stop() }
    Timer {
        interval: 250
        repeat: true
        running: engine.sleepActive
        onTriggered: engine.sleepSeconds = Math.max(0, Math.ceil((engine.sleepDeadline - Date.now()) / 1000))
    }
    MediaDevices { id: devices }
    MediaPlayer {
        id: music
        audioOutput: AudioOutput { volume: engine.gain * Math.max(0, Math.min(100, engine.hub?.prefs.volume ?? 45)) / 100 }
        onErrorOccurred: (code, message) => {
            engine.error = message || engine.trLabel("Cannot play this file.")
            ramp.stop()
            engine.pending = ""
            sleep.stop()
        }
        onMediaStatusChanged: {
            if (mediaStatus !== MediaPlayer.EndOfMedia || engine.pending !== "") return
            if (engine.hub?.prefs.repeatTrack) engine.select(engine.index)
            else if (engine.index + 1 < engine.queue.length) engine.step(1)
            else sleep.stop()
        }
    }
    MediaPlayer {
        id: cue
        source: Qt.resolvedUrl("assets/audio/cue.wav")
        audioOutput: AudioOutput { volume: Math.max(0, Math.min(100, engine.hub?.prefs.cueVolume ?? 35)) / 100 }
    }
}
