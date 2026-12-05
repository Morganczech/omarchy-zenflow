pragma ComponentBehavior: Bound
import "Strings.js" as Strings
import QtQuick
import qs.Ui as Ui
import qs.Commons as Commons

Column {
    id: view
    readonly property var themeSpace: Commons.Style.spacing
    readonly property var themeFont: Commons.Style.font
    function trLabel(key: string): string { return Strings.translate(view.host.session?.profile?.language, key) }
    required property var host
    readonly property var timer: host.session?.meditation
    readonly property var prefs: host.session?.audio.prefs
    readonly property var audio: host.session?.audio?.backend
    readonly property var presets: [1, 3, 5, 10, 15, 20, 30]
    property bool custom: !presets.includes(prefs?.meditationMinutes ?? 5)
    readonly property bool idle: !timer || timer.status === "idle"
    property bool optionsOpen: false
    readonly property real progress: view.timer?.duration ? Math.max(0, Math.min(1, 1 - view.timer.remaining / view.timer.duration)) : 0
    spacing: view.themeSpace.lg
    component Action: Ui.Button { focusable: true }

    // Hero Timer Card
    Ui.BorderSurface {
        width: parent.width
        implicitHeight: Commons.Style.space(132)
        radius: Commons.Style.cornerRadius
        color: Qt.alpha(Commons.Color.accent, 0.08)
        borderSpec: Commons.Border.flat(Qt.alpha(Commons.Color.accent, 0.25), 1)

        Canvas {
            id: ring
            visible: !view.idle && !!view.timer && !view.prefs?.hideMeditationTime
            anchors.centerIn: parent
            width: Commons.Style.space(112)
            height: width
            readonly property real ratio: view.progress
            readonly property color ringColor: Commons.Color.accent
            readonly property color trackColor: Qt.alpha(Commons.Color.foreground, 0.14)
            onRatioChanged: requestPaint()
            onRingColorChanged: requestPaint()
            onTrackColorChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                ctx.clearRect(0, 0, width, height)
                const cx = width / 2
                const cy = height / 2
                const r = width * 0.45
                ctx.lineWidth = Math.max(2, width * 0.04)
                ctx.lineCap = "round"
                ctx.beginPath()
                ctx.strokeStyle = trackColor
                ctx.arc(cx, cy, r, 0, Math.PI * 2)
                ctx.stroke()
                if (ratio > 0) {
                    ctx.beginPath()
                    ctx.strokeStyle = ringColor
                    ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + ratio * Math.PI * 2)
                    ctx.stroke()
                }
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: Commons.Style.space(4)
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: view.timer?.status === "done" ? Commons.Color.accent : Commons.Color.foreground
                font.family: view.host.themeFont.family
                font.pixelSize: Commons.Style.space(30)
                font.bold: true
                textFormat: Text.PlainText
                text: view.idle ? (view.prefs?.meditationMinutes ?? 5) + " min"
                    : view.timer?.status === "done" ? "✓"
                    : view.prefs?.hideMeditationTime || !view.timer ? "◉" : view.timer.clock
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: Qt.darker(Commons.Color.foreground, 1.35)
                font.family: view.host.themeFont.family
                font.pixelSize: view.themeFont.caption
                font.bold: true
                font.letterSpacing: 0.9
                textFormat: Text.PlainText
                text: view.trLabel(!view.timer ? "Loading timer…" : view.idle ? "Duration"
                    : view.timer.status === "done" ? "Meditation complete"
                    : view.timer.status === "paused" ? "Paused" : "Meditating").toUpperCase()
            }
        }
    }

    // Quick Duration Chips
    Column {
        visible: view.idle
        width: parent.width
        spacing: view.themeSpace.sm

        Ui.PanelSectionHeader {
            text: view.trLabel("Quick start")
            foreground: Commons.Color.foreground
            fontFamily: view.host.themeFont.family
        }

        Flow {
            width: parent.width
            spacing: view.themeSpace.sm
            Repeater {
                model: view.presets
                delegate: Action {
                    required property int modelData
                    bordered: true
                    selected: !view.custom && (view.prefs?.meditationMinutes ?? 5) === modelData
                    text: view.trLabel("%1 min").arg(modelData)
                    onClicked: {
                        view.custom = false
                        if (view.prefs) view.prefs.meditationMinutes = modelData
                    }
                }
            }
            Action {
                bordered: true
                selected: view.custom
                text: view.trLabel("Custom")
                onClicked: view.custom = true
            }
        }

        Ui.NumberField {
            visible: view.custom
            width: parent.width
            fieldWidth: Commons.Style.space(140)
            label: view.trLabel("Minutes")
            from: 1
            to: 180
            value: view.prefs?.meditationMinutes ?? 5
            onModified: n => { if (view.prefs) view.prefs.meditationMinutes = n }
        }
    }

    // Transport Controls
    Flow {
        width: parent.width
        visible: !!view.timer
        spacing: view.themeSpace.sm
        Action {
            width: view.idle ? parent.width : implicitWidth
            iconText: view.timer?.status === "running" ? "󰏤" : "󰐊"
            bordered: true
            active: true
            accent: Commons.Color.accent
            foreground: Commons.Color.accent
            verticalPadding: view.idle ? Commons.Style.space(9) : view.themeSpace.controlPaddingY
            text: view.idle ? view.trLabel("Start") : view.timer?.status === "paused" ? view.trLabel("Resume") : view.trLabel("Pause")
            visible: view.timer?.status !== "done"
            onClicked: {
                if (view.idle) view.timer.start(view.prefs.meditationMinutes)
                else if (view.timer.status === "paused") view.timer.resume()
                else view.timer.pause()
            }
        }
        Action {
            bordered: true
            iconText: view.timer?.status === "done" ? "✓" : "󰓛"
            visible: !view.idle
            text: view.timer?.status === "done" ? view.trLabel("Finish") : view.trLabel("Stop")
            onClicked: view.timer.stop()
        }
        Action {
            bordered: true
            visible: view.timer?.status === "running" || view.timer?.status === "paused"
            iconText: "⛶"
            text: view.trLabel("Focus mode")
            onClicked: view.host.openFocus()
        }
    }

    Ui.PanelSeparator { width: parent.width; foreground: Commons.Color.foreground }

    // Options & Soundscapes link
    Column {
        width: parent.width
        spacing: view.themeSpace.sm
        Action {
            width: parent.width
            leftAlign: true
            iconText: view.optionsOpen ? "▾" : "▸"
            text: view.trLabel("Meditation options")
            onClicked: view.optionsOpen = !view.optionsOpen
        }
        Flow {
            width: parent.width
            visible: view.optionsOpen
            enabled: !!view.prefs
            spacing: view.themeSpace.sm
            Action {
                bordered: true
                iconText: view.prefs?.hideMeditationTime ? "✓" : "○"
                text: view.trLabel("Hide time")
                selected: !!view.prefs?.hideMeditationTime
                onClicked: view.prefs.hideMeditationTime = !selected
            }
            Action {
                bordered: true
                iconText: view.prefs?.meditationStartTone ? "✓" : "○"
                text: view.trLabel("Start tone")
                selected: !!view.prefs?.meditationStartTone
                onClicked: view.prefs.meditationStartTone = !selected
            }
            Action {
                bordered: true
                iconText: view.prefs?.meditationEndTone ? "✓" : "○"
                text: view.trLabel("End tone")
                selected: !!view.prefs?.meditationEndTone
                onClicked: view.prefs.meditationEndTone = !selected
            }
        }
        Action {
            width: parent.width
            leftAlign: true
            bordered: true
            iconText: "♫"
            text: view.audio?.playing
                ? view.trLabel("Now playing") + ": " + view.host.trackTitle(view.audio.current)
                : view.trLabel("Background music…")
            onClicked: view.host.page = "Soundscapes"
        }
    }
}
