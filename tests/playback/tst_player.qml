import QtQuick
import QtTest
import "../.." as Zen

TestCase {
    name: "Audio"
    Zen.AudioEngine { id: engine; hub: ({prefs: {volume: 0, fadeMs: 0, repeatTrack: false}}) }
    function test_missing() {
        const url = "file:///nonexistent-zenflow-test/track.wav"
        engine.playList([url], url)
        tryVerify(() => engine.error.length > 0)
        verify(!engine.playing)
    }
    function test_damaged() {
        const url = String(Qt.resolvedUrl("damaged.wav"))
        engine.playList([url], url)
        tryVerify(() => engine.error.length > 0)
        verify(!engine.playing)
    }
    function test_sleepAndGain() {
        engine.setSleep(5)
        verify(engine.sleepActive)
        engine.stop()
        verify(!engine.sleepActive)
        compare(engine.gain, 0)
        engine.fade(1, "")
        compare(engine.gain, 1)
    }
}
