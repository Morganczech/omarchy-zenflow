import QtQuick

Item {
    id: plan
    required property bool remindersOn
    required property bool resting
    required property int intervalMinutes
    required property int snoozeMinutes
    readonly property bool available: remindersOn && !resting
    property bool snoozed: false
    signal due()

    function snooze() {
        if (!available) return
        snoozed = true
        countdown.restart()
    }
    function reset() {
        countdown.stop()
        snoozed = false
        if (available) countdown.start()
    }
    onAvailableChanged: reset()
    onIntervalMinutesChanged: reset()
    onSnoozeMinutesChanged: if (snoozed) snooze()
    Component.onCompleted: reset()
    Timer {
        id: countdown
        objectName: "breakCountdown"
        interval: 60000 * (plan.snoozed ? Math.max(1, Math.min(60, plan.snoozeMinutes))
                                        : Math.max(1, Math.min(240, plan.intervalMinutes)))
        onTriggered: {
            plan.reset()
            if (plan.available) plan.due()
        }
    }
}
