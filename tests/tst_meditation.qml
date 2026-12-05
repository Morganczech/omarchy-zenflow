import QtQuick
import QtTest
import ".." as Zen

TestCase {
    name: "Meditation"
    Zen.MeditationTimer { id: timer }
    SignalSpy { id: starts; target: timer; signalName: "started" }
    SignalSpy { id: ends; target: timer; signalName: "completed" }
    function init() { timer.stop(); starts.clear(); ends.clear() }
    function test_deadline() {
        timer.start(3)
        compare(timer.clock, "3:00")
        timer.start(180)
        compare(starts.count, 1)
        timer.sample(timer.deadline - 42001)
        compare(timer.clock, "0:43")
        timer.pause()
        compare(timer.status, "paused")
        timer.sample(timer.deadline + 1)
        compare(timer.remaining, 42001)
        timer.resume()
        timer.sample(timer.deadline)
        compare(timer.clock, "0:00")
        compare(timer.status, "done")
        timer.sample(timer.deadline + 1000)
        compare(ends.count, 1)
    }
    function test_focusExit() {
        timer.start(1)
        timer.focusScreen = timer
        timer.focusScreen = null
        compare(timer.status, "running")
        timer.focusScreen = timer
        timer.stop()
        compare(timer.focusScreen, null)
        compare(ends.count, 0)
    }
    function test_limits() {
        timer.start(0)
        timer.start(181)
        compare(starts.count, 0)
        timer.start(180)
        compare(timer.clock, "180:00")
    }
}
