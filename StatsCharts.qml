pragma ComponentBehavior: Bound
import QtQuick
import qs.Ui as Ui
import qs.Commons as Commons
import "WeekStats.js" as Stats

Column {
    id: view
    readonly property var themeSpace: Commons.Style.spacing
    readonly property var themeFont: Commons.Style.font
    required property var host
    readonly property var profile: host.session?.profile
    property int offset: 0
    property date today: new Date()
    readonly property var week: Stats.week(profile?.history ?? [], today, offset)
    readonly property var locale: Qt.locale(profile?.language === "cs" ? "cs_CZ" : "en_GB")
    readonly property color ink: Commons.Color.foreground
    readonly property color accent: Commons.Color.accent
    spacing: view.themeSpace.lg

    readonly property var colors: ["#4aa3ef", "#d18cf0", "#55bd88", "#efa757"]

    function compactDuration(ms: double): string {
        const s = Math.round(ms / 1000)
        if (s >= 3600) return Math.floor(s / 3600) + "h" + Math.floor(s % 3600 / 60) + "m"
        if (s >= 60) return Math.floor(s / 60) + "m"
        return s + "s"
    }

    function isToday(dateObj: date): bool {
        return dateObj.getFullYear() === today.getFullYear()
            && dateObj.getMonth() === today.getMonth()
            && dateObj.getDate() === today.getDate()
    }

    component Label: Text {
        color: view.ink
        textFormat: Text.PlainText
        font.family: view.host.themeFont.family
        font.pixelSize: view.host.themeFont.body
    }

    // Opt-in recording banner
    Ui.BorderSurface {
        visible: !!view.profile && !view.profile.recording
        width: parent.width
        implicitHeight: optInCol.implicitHeight + Commons.Style.space(18)
        radius: Commons.Style.cornerRadius
        color: Qt.alpha(view.accent, 0.08)
        borderSpec: Commons.Border.flat(Qt.alpha(view.accent, 0.25), 1)
        Column {
            id: optInCol
            anchors.centerIn: parent
            width: parent.width - Commons.Style.space(20)
            spacing: view.themeSpace.sm
            Label {
                width: parent.width
                wrapMode: Text.WordWrap
                color: Qt.darker(view.ink, 1.25)
                font.pixelSize: view.themeFont.bodySmall
                text: view.host.trLabel("Session recording is off.")
            }
            Ui.Button {
                width: parent.width
                focusable: true
                bordered: true
                active: true
                accent: view.accent
                foreground: view.accent
                text: view.host.trLabel("Enable local statistics")
                onClicked: view.profile.recording = true
            }
        }
    }

    // Week navigation bar
    Item {
        width: parent.width
        height: Math.max(prevBtn.implicitHeight, weekRange.implicitHeight)
        Ui.PanelActionButton {
            id: prevBtn
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            iconText: "‹"
            fontSize: view.themeFont.heading
            tooltipText: view.host.trLabel("Previous week")
            Accessible.name: tooltipText
            bordered: true
            focusable: true
            onClicked: --view.offset
        }
        Row {
            id: weekRange
            anchors.centerIn: parent
            spacing: view.themeSpace.sm
            Label {
                anchors.verticalCenter: parent.verticalCenter
                font.bold: true
                text: view.week.days[0].date.toLocaleDateString(view.locale, "d MMM") + " – "
                    + view.week.days[6].date.toLocaleDateString(view.locale, "d MMM yyyy")
            }
            Ui.Button {
                visible: view.offset !== 0
                anchors.verticalCenter: parent.verticalCenter
                verticalPadding: Commons.Style.space(2)
                horizontalPadding: Commons.Style.space(6)
                fontSize: view.themeFont.caption
                bordered: true
                focusable: true
                text: view.host.trLabel("This week")
                onClicked: view.offset = 0
            }
        }
        Ui.PanelActionButton {
            id: nextBtn
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            iconText: "›"
            fontSize: view.themeFont.heading
            tooltipText: view.host.trLabel("Next week")
            Accessible.name: tooltipText
            bordered: true
            enabled: view.offset < 0
            opacity: enabled ? 1 : 0.35
            focusable: true
            onClicked: ++view.offset
        }
    }

    // Ring + Mode Breakdown Card
    Ui.BorderSurface {
        width: parent.width
        implicitHeight: summaryRow.implicitHeight + Commons.Style.space(18)
        radius: Commons.Style.cornerRadius
        color: Qt.alpha(view.ink, 0.03)
        borderSpec: Commons.Border.flat(Qt.alpha(view.ink, 0.12), 1)

        Row {
            id: summaryRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Commons.Style.space(12)
            anchors.rightMargin: Commons.Style.space(12)
            spacing: view.themeSpace.lg

            Canvas {
                id: ring
                width: Commons.Style.space(100)
                height: width
                readonly property var totals: view.week.totals
                readonly property var segmentColors: view.colors
                onTotalsChanged: requestPaint()
                onSegmentColorsChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    ctx.clearRect(0, 0, width, height)
                    ctx.lineWidth = width * 0.11
                    ctx.lineCap = "round"
                    ctx.beginPath()
                    ctx.strokeStyle = Qt.alpha(view.ink, 0.14)
                    ctx.arc(width / 2, height / 2, width * 0.41, 0, Math.PI * 2)
                    ctx.stroke()

                    let angle = -Math.PI / 2
                    function arc(color, portion) {
                        const end = angle + portion * 2 * Math.PI
                        ctx.beginPath()
                        ctx.strokeStyle = color
                        ctx.arc(width / 2, height / 2, width * 0.41, angle, end)
                        ctx.stroke()
                        angle = end
                    }
                    if (view.week.ms > 0) {
                        (view.profile?.modes ?? []).forEach((mode, i) => {
                            if (totals[mode]) arc(segmentColors[i], totals[mode] / view.week.ms)
                        })
                    }
                }
                Column {
                    anchors.centerIn: parent
                    spacing: Commons.Style.space(1)
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        font.pixelSize: view.themeFont.title
                        font.bold: true
                        text: String(view.week.count)
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        font.pixelSize: view.themeFont.caption
                        color: Qt.darker(view.ink, 1.45)
                        text: view.host.trLabel("Sessions")
                    }
                }
            }

            Column {
                width: parent.width - ring.width - parent.spacing
                anchors.verticalCenter: parent.verticalCenter
                spacing: Commons.Style.space(5)
                Label {
                    font.pixelSize: view.themeFont.title
                    font.bold: true
                    text: Stats.duration(view.week.ms)
                }
                Repeater {
                    model: view.profile?.modes ?? []
                    delegate: Item {
                        required property string modelData
                        required property int index
                        width: parent.width
                        implicitHeight: Math.max(modeNameLbl.implicitHeight, modeValLbl.implicitHeight)
                        Row {
                            anchors.left: parent.left
                            anchors.right: modeValLbl.left
                            anchors.rightMargin: view.themeSpace.xs
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Commons.Style.space(6)
                            Rectangle {
                                width: Commons.Style.space(7)
                                height: Commons.Style.space(7)
                                radius: width / 2
                                anchors.verticalCenter: parent.verticalCenter
                                color: view.colors[index]
                            }
                            Label {
                                id: modeNameLbl
                                width: parent.width - Commons.Style.space(13)
                                elide: Text.ElideRight
                                font.pixelSize: view.themeFont.bodySmall
                                text: view.host.trLabel(modelData)
                            }
                        }
                        Label {
                            id: modeValLbl
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            font.pixelSize: view.themeFont.bodySmall
                            font.bold: (view.week.totals[modelData] ?? 0) > 0
                            color: (view.week.totals[modelData] ?? 0) > 0 ? view.ink : Qt.darker(view.ink, 1.55)
                            text: Stats.duration(view.week.totals[modelData])
                        }
                    }
                }
            }
        }
    }

    // Time per day bar chart
    Column {
        width: parent.width
        spacing: view.themeSpace.sm
        Ui.PanelSectionHeader {
            text: view.host.trLabel("Time per day")
            foreground: view.ink
            fontFamily: view.host.themeFont.family
        }
        Row {
            width: parent.width
            Repeater {
                model: view.week.days
                delegate: Column {
                    id: dayColumn
                    required property var modelData
                    readonly property bool todayCol: view.isToday(modelData.date)
                    width: parent.width / 7
                    spacing: Commons.Style.space(4)
                    Item {
                        width: parent.width
                        height: Commons.Style.space(76)
                        Rectangle {
                            anchors.fill: parent
                            anchors.leftMargin: parent.width * 0.24
                            anchors.rightMargin: parent.width * 0.24
                            radius: Math.min(Commons.Style.space(4), width / 2)
                            color: Qt.alpha(view.ink, 0.06)
                        }
                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width * 0.52
                            radius: Math.min(Commons.Style.space(4), width / 2)
                            height: dayColumn.modelData.ms ? Math.max(Commons.Style.space(4), parent.height * dayColumn.modelData.ms / view.week.max) : 2
                            color: dayColumn.modelData.ms ? view.accent : Qt.alpha(view.ink, 0.22)
                        }
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        font.pixelSize: view.themeFont.caption
                        font.bold: dayColumn.todayCol
                        color: dayColumn.todayCol ? view.accent : Qt.darker(view.ink, 1.35)
                        text: dayColumn.modelData.date.toLocaleDateString(view.locale, "ddd")
                    }
                    Label {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        font.pixelSize: view.themeFont.caption
                        color: dayColumn.modelData.ms ? view.ink : Qt.darker(view.ink, 1.65)
                        text: dayColumn.modelData.ms ? view.compactDuration(dayColumn.modelData.ms) : "–"
                    }
                }
            }
        }
    }

    Label {
        width: parent.width
        visible: view.week.count === 0 && !!view.profile?.recording
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignHCenter
        color: Qt.darker(view.ink, 1.45)
        font.pixelSize: view.themeFont.bodySmall
        text: view.host.trLabel("No completed sessions this week.")
    }

    // Best days
    Column {
        visible: view.week.count > 0
        width: parent.width
        spacing: view.themeSpace.xs
        Ui.PanelSectionHeader {
            text: view.host.trLabel("Best days")
            foreground: view.ink
            fontFamily: view.host.themeFont.family
        }
        Repeater {
            model: (view.profile?.modes ?? []).filter(mode => view.week.best[mode])
            delegate: Ui.BorderSurface {
                required property string modelData
                readonly property var day: view.week.best[modelData]
                readonly property int modeIndex: (view.profile?.modes ?? []).indexOf(modelData)
                width: parent.width
                implicitHeight: bestRow.implicitHeight + Commons.Style.space(12)
                radius: Commons.Style.cornerRadius
                color: Qt.alpha(view.ink, 0.03)
                borderSpec: Commons.Border.flat(Qt.alpha(view.ink, 0.10), 1)
                Item {
                    id: bestRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Commons.Style.space(10)
                    anchors.rightMargin: Commons.Style.space(10)
                    implicitHeight: Math.max(bestLeft.implicitHeight, bestDur.implicitHeight)
                    Row {
                        id: bestLeft
                        anchors.left: parent.left
                        anchors.right: bestDur.left
                        anchors.rightMargin: view.themeSpace.sm
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: view.themeSpace.sm
                        Rectangle {
                            width: Commons.Style.space(8)
                            height: Commons.Style.space(8)
                            radius: width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: view.colors[modeIndex] ?? view.accent
                        }
                        Label {
                            width: parent.width - Commons.Style.space(16)
                            elide: Text.ElideRight
                            font.pixelSize: view.themeFont.bodySmall
                            text: view.host.trLabel(modelData) + " · " + day.date.toLocaleDateString(view.locale, "ddd d MMM")
                        }
                    }
                    Label {
                        id: bestDur
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        font.pixelSize: view.themeFont.bodySmall
                        font.bold: true
                        text: Stats.duration(day.modes[modelData])
                    }
                }
            }
        }
    }
}
