pragma ComponentBehavior: Bound
import "Strings.js" as Strings
import QtQuick
import qs.Ui as Ui
import qs.Commons as Commons

Column {
    id: view
    function trLabel(key: string): string { return Strings.translate(view.host.session?.profile?.language, key) }
    required property var host
    readonly property var timer: host.session?.meditation
    readonly property var prefs: host.session?.audio.prefs
    readonly property var presets: [1, 3, 5, 10, 15, 20, 30]
    property bool custom: !presets.includes(prefs?.meditationMinutes ?? 5)
    readonly property bool idle: timer?.status === "idle"
    property bool optionsOpen: false
    spacing: Commons.Style.space(10)
    component Action: Ui.Button { focusable: true }
    Rectangle {
        width: parent.width
        height: Commons.Style.space(124)
        radius: Commons.Style.space(12)
        color: Qt.alpha(Commons.Color.accent, 0.08)
        Column {
            anchors.centerIn: parent
            spacing: Commons.Style.space(7)
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: Commons.Color.foreground
                font.family: view.host.themeFont.family
                font.pixelSize: Commons.Style.space(34)
                text: view.idle ? (view.prefs?.meditationMinutes ?? 5) + " min"
                    : view.prefs?.hideMeditationTime || !view.timer ? "◉" : view.timer.clock
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: Commons.Color.foreground
                font.family: view.host.themeFont.family
                font.pixelSize: view.host.themeFont.body
                text: view.trLabel(!view.timer ? "Loading timer…" : view.idle ? "Duration"
                    : view.timer.status === "done" ? "Meditation complete"
                    : view.timer.status === "paused" ? "Paused" : "Meditating")
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
            visible: !view.idle && !!view.timer && !view.prefs?.hideMeditationTime
                width: Commons.Style.space(112)
                height: Commons.Style.space(3)
                color: Qt.alpha(Commons.Color.foreground, 0.25)
                Rectangle {
                    height: parent.height
                    width: parent.width * (view.timer?.duration ? 1 - view.timer.remaining / view.timer.duration : 0)
                    color: Commons.Color.accent
                }
            }
        }
    }
    Ui.Dropdown {
        width: parent.width
        visible: view.idle
        label: view.trLabel("Duration")
        options: view.presets.map(n => ({value: String(n), label: view.trLabel("%1 min").arg(n)}))
            .concat([{value: "custom", label: view.trLabel("Custom")}])
        value: view.custom ? "custom" : String(view.prefs?.meditationMinutes ?? 5)
        onChanged: value => {
            view.custom = value === "custom"
            if (!view.custom) view.prefs.meditationMinutes = Number(value)
        }
    }
    Ui.NumberField {
        visible: view.custom && view.idle
        label: view.trLabel("Minutes")
        from: 1
        to: 180
        value: view.prefs?.meditationMinutes ?? 5
        onModified: n => view.prefs.meditationMinutes = n
    }
    Flow {
        width: parent.width
        visible: !!view.timer
        Action {
            iconText: view.timer?.status === "running" ? "Ⅱ" : "▶"
            bordered: true
            active: true
            foreground: Commons.Color.accent
            text: view.idle ? view.trLabel("Start") : view.timer?.status === "paused" ? view.trLabel("Resume") : view.trLabel("Pause")
            visible: view.timer?.status !== "done"
            onClicked: {
                if (view.idle) view.timer.start(view.prefs.meditationMinutes)
                else if (view.timer.status === "paused") view.timer.resume()
                else view.timer.pause()
            }
        }
        Action {
            iconText: view.timer?.status === "done" ? "✓" : "■"
            visible: !view.idle
            text: view.timer?.status === "done" ? view.trLabel("Finish") : view.trLabel("Stop")
            onClicked: view.timer.stop()
        }
        Action {
            visible: view.timer?.status === "running" || view.timer?.status === "paused"
            iconText: "⛶"
            text: view.trLabel("Focus mode")
            onClicked: view.host.openFocus()
        }
    }
    Action {
        iconText: view.optionsOpen ? "▾" : "▸"
        text: view.trLabel("Meditation options")
        onClicked: view.optionsOpen = !view.optionsOpen
    }
    Flow {
        width: parent.width
        visible: view.optionsOpen
        enabled: !!view.prefs
        Action { text: view.trLabel("Hide time"); selected: !!view.prefs?.hideMeditationTime; onClicked: view.prefs.hideMeditationTime = !selected }
        Action { text: view.trLabel("Start tone"); selected: !!view.prefs?.meditationStartTone; onClicked: view.prefs.meditationStartTone = !selected }
        Action { text: view.trLabel("End tone"); selected: !!view.prefs?.meditationEndTone; onClicked: view.prefs.meditationEndTone = !selected }
    }
    Action { iconText: "♫"; text: view.trLabel("Background music…"); onClicked: view.host.page = "Soundscapes" }
}
