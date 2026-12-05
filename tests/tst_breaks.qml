import QtQuick
import QtTest
import ".." as Zen

TestCase {
    name: "Breaks"
    Zen.BreakSchedule {
        id: plan
        remindersOn: false
        resting: false
        intervalMinutes: 60
        snoozeMinutes: 5
    }
    readonly property var countdown: findChild(plan, "breakCountdown")
    SignalSpy { id: reminders; target: plan; signalName: "due" }
    function init() {
        plan.remindersOn = false
        plan.resting = false
        plan.intervalMinutes = 60
        reminders.clear()
    }
    function test_defaultAndRepeat() {
        verify(!countdown.running)
        plan.remindersOn = true
        verify(countdown.running)
        compare(countdown.interval, 3600000)
        countdown.triggered()
        compare(reminders.count, 1)
        verify(countdown.running)
    }
    function test_snoozeAndIdle() {
        plan.remindersOn = true
        plan.snooze()
        compare(countdown.interval, 300000)
        plan.resting = true
        verify(!countdown.running)
        verify(!plan.snoozed)
        plan.snooze()
        verify(!countdown.running)
        plan.resting = false
        compare(countdown.interval, 3600000)
        verify(countdown.running)
        plan.remindersOn = false
        verify(!countdown.running)
    }
    function test_intervalChange() {
        plan.remindersOn = true
        plan.snooze()
        plan.intervalMinutes = 15
        verify(!plan.snoozed)
        compare(countdown.interval, 900000)
    }
}
