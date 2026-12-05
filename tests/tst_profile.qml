import QtQuick
import QtTest
import QtCore
import ".." as Zen
import "../Strings.js" as Strings
import "../AudioLibrary.js" as Library

TestCase {
    name: "Profile"
    Zen.Profile {
        id: profile
        storageLocation: StandardPaths.writableLocation(StandardPaths.TempLocation) + "/zenflow-test-" + Date.now() + "-" + Math.random() + ".ini"
    }
    function init() { profile.clearHistory(); profile.recording = false }
    function test_optIn() {
        profile.record("Breathing", 5000)
        compare(profile.history.length, 0)
        profile.recording = true
        profile.record("Breathing", 65000)
        profile.record("Meditation", 120000)
        compare(profile.summary(0, "Breathing"), "1 × · 1:05")
        compare(profile.summary(Date.now() + 1000, "Meditation"), "0 × · 0:00")
        profile.recording = false
        profile.record("Meditation", 60000)
        compare(profile.history.length, 2)
        profile.clearHistory()
        compare(profile.history.length, 0)
    }
    Zen.Session {
        id: session
        onStatusChanged: if (status === "done") profile.record("Breathing", total)
    }
    function test_completedExerciseAndBreaks() {
        profile.recording = true
        session.start({name: "Short", phases: [1, 0, 1, 0]}, 1, true)
        session.sample(session.lastSample + 2000)
        compare(profile.summary(0, "Breathing"), "1 × · 0:02")
        profile.record("Stretch", 45000)
        profile.record("Rest", 60000)
        compare(profile.summary(0, "Stretch"), "1 × · 0:45")
        compare(profile.summary(0, "Rest"), "1 × · 1:00")
        session.stop()
    }
    function test_translation() {
        compare(Strings.translate("cs", "Inhale"), "Nádech")
        compare(Strings.translate("cs", "Gruut"), "Gruut")
        compare(Strings.translate("unknown", "Box"), "Box")
    }
    function test_pack() {
        const music = "file:///test/a.ogg"
        compare(Library.packTracks([music]), [])
        compare(Library.packTracks([music, music, "file:///test/LICENSE.md", "https://example.test/t.mp3"]), [music])
    }
}
