pragma ComponentBehavior: Bound
import QtQuick
import qs.Ui as Ui
import qs.Commons as Commons
import "WeekStats.js" as Stats

Column {
    id: view
    required property var host
    readonly property var profile: host.session?.profile
    property int offset: 0
    property date today: new Date()
    readonly property var week: Stats.week(profile?.history ?? [], today, offset)
    readonly property var locale: Qt.locale(profile?.language === "cs" ? "cs_CZ" : "en_GB")
    readonly property color ink: Commons.Color.foreground
    readonly property color accent: Commons.Color.accent
    spacing: Commons.Style.space(12)

    readonly property var colors: ["#4aa3ef", "#d18cf0", "#55bd88", "#efa757"]
    Ui.Button {
        visible: !!view.profile && !view.profile.recording
        focusable: true
        bordered: true
        text: view.host.trLabel("Enable local statistics")
        onClicked: view.profile.recording = true
    }
    component Label: Text {
        color: view.ink
        font.family: view.host.themeFont.family
        font.pixelSize: view.host.themeFont.body
    }
    Row {
        spacing: Commons.Style.space(4)
        Ui.Button {
            text: "‹"
            tooltipText: view.host.trLabel("Previous week")
            Accessible.name: tooltipText
            focusable: true
            onClicked: --view.offset
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: view.week.days[0].date.toLocaleDateString(view.locale, "d MMM") + " – "
                + view.week.days[6].date.toLocaleDateString(view.locale, "d MMM yyyy")
        }
        Ui.Button {
            text: "›"
            tooltipText: view.host.trLabel("Next week")
            Accessible.name: tooltipText
            enabled: view.offset < 0
            focusable: true
            onClicked: ++view.offset
        }
    }
    Row {
        spacing: Commons.Style.space(12)
        Canvas {
            id: ring
            width: Commons.Style.space(96)
            height: width
            readonly property var totals: view.week.totals
            readonly property var segmentColors: view.colors
            onTotalsChanged: requestPaint()
            onSegmentColorsChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.lineWidth = width * 0.10
                let angle = -Math.PI / 2
                function arc(color, portion) {
                    const end = angle + portion * 2 * Math.PI
                    ctx.beginPath()
                    ctx.strokeStyle = color
                    ctx.arc(width / 2, height / 2, width * 0.43, angle, end)
                    ctx.stroke()
                    angle = end
                }
                if (!view.week.ms) arc(Qt.alpha(view.ink, 0.18), 1)
                else (view.profile?.modes ?? []).forEach((mode, i) => {
                    if (totals[mode]) arc(segmentColors[i], totals[mode] / view.week.ms)
                })
            }
            Label { anchors.centerIn: parent; text: String(view.week.count) }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Commons.Style.space(4)
            Label { font.bold: true; text: Stats.duration(view.week.ms) }
            Repeater {
                model: view.profile?.modes ?? []
                delegate: Label {
                    required property string modelData
                    required property int index
                    textFormat: Text.StyledText
                    text: "<font color='" + view.colors[index] + "'>●</font> "
                        + view.host.trLabel(modelData) + " · " + Stats.duration(view.week.totals[modelData])
                }
            }
        }
    }
    Label { text: view.host.trLabel("Time per day"); font.bold: true }
    Row {
        width: parent.width
        Repeater {
            model: view.week.days
            delegate: Column {
                id: dayColumn
                required property var modelData
                width: view.width / 7
                spacing: Commons.Style.space(3)
                Item {
                    width: parent.width
                    height: Commons.Style.space(70)
                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width * 0.52
                        height: dayColumn.modelData.ms ? Math.max(2, parent.height * dayColumn.modelData.ms / view.week.max) : 1
                        color: dayColumn.modelData.ms ? view.accent : Qt.alpha(view.ink, 0.3)
                    }
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: dayColumn.modelData.date.toLocaleDateString(view.locale, "ddd")
                }
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: dayColumn.modelData.ms ? Stats.duration(dayColumn.modelData.ms) : "–"
                }
            }
        }
    }
    Label {
        width: parent.width
        visible: view.week.count === 0
        wrapMode: Text.Wrap
        text: view.host.trLabel(view.profile?.recording ? "No completed sessions this week." : "Session recording is off.")
    }
    Label {
        visible: view.week.count > 0
        text: view.host.trLabel("Best days")
        font.bold: true
    }
    Repeater {
        model: (view.profile?.modes ?? []).filter(mode => view.week.best[mode])
        delegate: Label {
            required property string modelData
            readonly property var day: view.week.best[modelData]
            width: parent.width
            wrapMode: Text.Wrap
            text: "★  " + view.host.trLabel(modelData) + " · "
                + day.date.toLocaleDateString(view.locale, "ddd d MMM") + " · "
                + Stats.duration(day.modes[modelData])
        }
    }
}
