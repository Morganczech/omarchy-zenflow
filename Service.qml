pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Session {
    id: serviceRoot
    readonly property alias profile: userProfile
    Profile { id: userProfile }
    onStatusChanged: if (status === "done") userProfile.record("Breathing", total)
    property var shell: null
    readonly property alias breaks: breakReminders
    BreakReminders { id: breakReminders; session: serviceRoot }
    readonly property alias audio: audioHub
    AudioHub {
        id: audioHub
        language: userProfile.language
        exercising: serviceRoot.status === "running"
        phase: serviceRoot.position.phase
    }
    readonly property alias meditation: meditationClock
    MeditationTimer {
        id: meditationClock
        onStarted: if (audioHub.prefs.meditationStartTone) audioHub.backend?.chime()
        onCompleted: {
            userProfile.record("Meditation", duration)
            if (audioHub.prefs.meditationEndTone) audioHub.backend?.chime()
        }
    }
    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (!Quickshell.screens.includes(meditationClock.focusScreen)) meditationClock.focusScreen = null
        }
    }
    Loader {
        active: !!meditationClock.focusScreen
        sourceComponent: MeditationFocus {
            timer: meditationClock
            language: userProfile.language
            hideTime: audioHub.prefs.hideMeditationTime
        }
    }
    Process {
        id: lockProbe
        command: ["omarchy-hyprland-session-locked"]
        onExited: (exitCode, exitStatus) => {
            if (serviceRoot.status === "running" && exitCode !== 1) serviceRoot.pause()
        }
    }
    Timer {
        interval: 2000
        repeat: true
        triggeredOnStart: true
        running: serviceRoot.status === "running"
        onTriggered: lockProbe.running = true
    }
}
