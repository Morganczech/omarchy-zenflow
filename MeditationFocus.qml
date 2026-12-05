pragma ComponentBehavior: Bound
import "Strings.js" as Strings
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons as Commons
import qs.Ui as Ui

// Quickshell selects the concrete Wayland PanelWindow at runtime.
// qmllint disable uncreatable-type
PanelWindow {
    // qmllint enable uncreatable-type
    id: surface
    readonly property var themeSpace: Commons.Style.spacing
    function trLabel(key: string): string { return Strings.translate(surface.language, key) }
    required property var timer
    readonly property var themeFont: Commons.Style.font
    required property string language
    required property bool hideTime
    readonly property real progress: timer.duration ? Math.max(0, Math.min(1, 1 - timer.remaining / timer.duration)) : 0
    screen: timer.focusScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "gruut-zenflow-focus"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    color: Commons.Color.background
    Shortcut { sequence: "Escape"; onActivated: surface.timer.focusScreen = null }

    Item {
        anchors.centerIn: parent
        width: Math.max(focusRing.width, focusCol.implicitWidth)
        height: Math.max(focusRing.height, focusCol.implicitHeight)

        Canvas {
            id: focusRing
            visible: !surface.hideTime && surface.timer.status !== "done"
            anchors.centerIn: parent
            width: Commons.Style.space(260)
            height: width
            readonly property real ratio: surface.progress
            readonly property color ringColor: Commons.Color.accent
            readonly property color trackColor: Qt.alpha(Commons.Color.foreground, 0.12)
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
                ctx.lineWidth = Math.max(2, width * 0.018)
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
            id: focusCol
            anchors.centerIn: parent
            spacing: Commons.Style.space(16)
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: Qt.darker(Commons.Color.foreground, 1.3)
                font.family: surface.themeFont.family
                font.pixelSize: surface.themeFont.subtitle
                font.bold: true
                font.letterSpacing: 1.5
                textFormat: Text.PlainText
                text: (surface.timer.status === "done" ? surface.trLabel("Meditation complete") :
                      surface.timer.status === "paused" ? surface.trLabel("Paused") : surface.trLabel("Meditation")).toUpperCase()
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !surface.hideTime && surface.timer.status !== "done"
                color: Commons.Color.foreground
                font.family: surface.themeFont.family
                font.pixelSize: Commons.Style.space(48)
                font.bold: true
                textFormat: Text.PlainText
                text: surface.timer.clock
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: surface.timer.status === "done"
                color: Commons.Color.accent
                font.family: surface.themeFont.family
                font.pixelSize: Commons.Style.space(48)
                textFormat: Text.PlainText
                text: "✓"
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: surface.themeSpace.md
                Ui.Button {
                    visible: surface.timer.status !== "done"
                    focusable: true
                    bordered: true
                    iconText: surface.timer.status === "paused" ? "󰐊" : "󰏤"
                    text: surface.trLabel(surface.timer.status === "paused" ? "Resume" : "Pause")
                    onClicked: surface.timer.status === "paused" ? surface.timer.resume() : surface.timer.pause()
                }
                Ui.Button {
                    focusable: true
                    bordered: true
                    active: surface.timer.status === "done"
                    accent: Commons.Color.accent
                    foreground: surface.timer.status === "done" ? Commons.Color.accent : Commons.Color.foreground
                    text: surface.trLabel("Exit focus mode")
                    onClicked: surface.timer.focusScreen = null
                }
            }
        }
    }

    Text {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Commons.Style.space(28)
        anchors.horizontalCenter: parent.horizontalCenter
        text: surface.trLabel("Esc · Exit")
        textFormat: Text.PlainText
        color: Qt.darker(Commons.Color.foreground, 1.7)
        font.family: surface.themeFont.family
        font.pixelSize: surface.themeFont.caption
    }
}
