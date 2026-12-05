pragma ComponentBehavior: Bound
import "Strings.js" as Strings
import QtQuick
import QtCore
import Quickshell.Io
import Quickshell.Wayland
import "Breathing.js" as Breathing

Item {
    id: breaks
    function trLabel(key: string): string { return Strings.translate(breaks.session.profile?.language, key) }
    required property var session
    readonly property alias prefs: saved
    readonly property alias schedule: plan
    property string activeBreak: ""
    property double breakStarted: 0
    property int breakSeconds: 0
    function startBreak(mode: string) {
        if (inSession || !["Rest", "Stretch"].includes(mode)) return
        breakStarted = Date.now()
        breakSeconds = 0
        activeBreak = mode
    }
    function finishBreak() {
        if (!activeBreak) return
        session.profile.record(activeBreak, Math.max(0, Date.now() - breakStarted))
        activeBreak = ""
    }
    Timer {
        interval: 1000
        repeat: true
        running: breaks.activeBreak !== ""
        onTriggered: breaks.breakSeconds = Math.max(0, Math.floor((Date.now() - breaks.breakStarted) / 1000))
    }
    property bool eyeBreak: true
    property string deliveryError: ""
    property bool showBreathing: false
    readonly property bool inSession: activeBreak !== "" || ["running", "paused"].includes(session.status)
        || ["running", "paused"].includes(session.meditation.status)
    function breathe(fromNotification: bool): bool {
        if (inSession) return false
        session.start(Breathing.presets[0], 1, false)
        if (fromNotification) {
            showBreathing = true
            session.shell?.summon("gruut.zenflow", "{}")
        }
        return true
    }
    Settings {
        id: saved
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/zenflow/reminders.ini"
        property bool remindersOn: false
        property int intervalMinutes: 60
        property int snoozeMinutes: 5
    }
    IdleMonitor {
        id: activity
        enabled: saved.remindersOn
        timeout: 300
        respectInhibitors: false
    }
    BreakSchedule {
        id: plan
        remindersOn: saved.remindersOn
        resting: activity.isIdle || breaks.inSession
        intervalMinutes: saved.intervalMinutes
        snoozeMinutes: saved.snoozeMinutes
        onDue: if (!notice.running) checkLock.running = true
        onAvailableChanged: if (!available) {
            checkLock.running = false
            notice.running = false
        }
    }
    Process {
        id: checkLock
        command: ["omarchy-hyprland-session-locked"]
        onExited: (code, status) => {
            if (code !== 1 || status !== 0 || !plan.available) return
            notice.command = ["timeout", "45s", "notify-send", "--transient", "--urgency=normal",
                "--expire-time=15000", "--app-name=ZenFlow",
                "--action=" + (breaks.eyeBreak ? "Rest" : "Stretch") + "=" + breaks.trLabel(breaks.eyeBreak ? "Rest" : "Stretch"),
                "--action=breathe=" + breaks.trLabel("Breathe for 1 minute"),
                "--action=snooze=" + breaks.trLabel("Snooze %1 min").arg(saved.snoozeMinutes),
                breaks.trLabel("Mindful Break"), breaks.eyeBreak ? breaks.trLabel("Look away from the screen and rest your eyes.")
                                                      : breaks.trLabel("Take a moment to stand up and stretch.")]
            breaks.eyeBreak = !breaks.eyeBreak
            breaks.deliveryError = ""
            notice.running = true
        }
    }
    Process {
        id: notice
        stdout: SplitParser {
            onRead: line => {
                if (!plan.available) return
                if (["Rest", "Stretch"].includes(line.trim())) breaks.startBreak(line.trim())
                else if (line.trim() === "snooze") plan.snooze()
                else if (line.trim() === "breathe") breaks.breathe(true)
            }
        }
        onExited: (code, status) => {
            if (plan.available && status === 0 && code !== 0 && code !== 124)
                breaks.deliveryError = breaks.trLabel("Could not deliver the desktop reminder.")
        }
    }
}
