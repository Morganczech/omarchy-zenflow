import QtQuick
import QtTest
import ".." as Zen
import "../Breathing.js" as Breathing

TestCase {
    name: "Breathing"
    Zen.Session { id: session }
    function cleanup() { session.stop() }

    function test_presets() {
        compare(Breathing.presets.length, 4)
        for (const p of Breathing.presets) verify(Breathing.valid(p))
        const relaxation = Breathing.presets[0]
        compare(Breathing.position(relaxation, 4000).phase, 2)
        compare(Breathing.position(relaxation, 9999).left, 1)
        compare(Breathing.position(relaxation, 10000).cycles, 1)
        compare(Breathing.position(Breathing.presets[1], 12000).phase, 3)
    }
    function test_customEntries() {
        const good = {name: "My rhythm", phases: [2, 0, 3, 0]}
        compare(Breathing.customs([null, {}, good, good, Breathing.presets[0]]).length, 1)
        verify(!Breathing.valid({name: "Invalid", phases: [0, 0, 4, 0]}))
        compare(Breathing.customs("broken").length, 0)
    }
    function test_session() {
        session.start(Breathing.presets[0], 1, true)
        compare(session.total, 10000)
        session.sample(session.lastSample + 1370)
        compare(session.elapsed, 1370)
        session.sample(session.lastSample + 10000)
        compare(session.status, "paused")
        compare(session.elapsed, 1370)
        session.resume()
        while (session.status === "running") session.sample(session.lastSample + 1000)
        compare(session.elapsed, 10000)
        compare(session.position.cycles, 1)
        session.restart()
        compare(session.elapsed, 0)
        compare(session.status, "running")
        session.pause()
        compare(session.status, "paused")
        session.start(Breathing.presets[2], 2, false)
        compare(session.total, 120000)
        session.stop()
        compare(session.status, "idle")
    }
}
