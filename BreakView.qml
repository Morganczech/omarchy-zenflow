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
    readonly property var breaks: host.session?.breaks
    readonly property var prefs: breaks?.prefs
    spacing: view.themeSpace.lg
    enabled: !!breaks

    function formatClock(seconds: int): string {
        const safe = Math.max(0, seconds)
        return Math.floor(safe / 60) + ":" + String(safe % 60).padStart(2, "0")
    }

    Ui.Toggle {
        width: parent.width
        label: view.trLabel(view.prefs?.remindersOn ? "Reminders on" : "Reminders off")
        description: view.breaks?.schedule.snoozed
            ? view.trLabel("Snoozed · %1 min").arg(view.prefs?.snoozeMinutes ?? 5)
            : view.prefs?.remindersOn
                ? view.trLabel("Every %1 min").arg(view.prefs?.intervalMinutes ?? 60)
                : view.trLabel("Off")
        checked: !!view.prefs?.remindersOn
        onClicked: view.prefs.remindersOn = !checked
    }

    // Active break hero card
    Ui.BorderSurface {
        visible: !!view.breaks?.activeBreak
        width: parent.width
        implicitHeight: activeBreakCol.implicitHeight + Commons.Style.space(22)
        radius: Commons.Style.cornerRadius
        color: Qt.alpha(Commons.Color.accent, 0.10)
        borderSpec: Commons.Border.flat(Qt.alpha(Commons.Color.accent, 0.30), 1)

        Column {
            id: activeBreakCol
            anchors.centerIn: parent
            width: parent.width - Commons.Style.space(24)
            spacing: view.themeSpace.md

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: view.trLabel(view.breaks?.activeBreak ?? "").toUpperCase()
                textFormat: Text.PlainText
                color: Commons.Color.accent
                font.family: view.host.themeFont.family
                font.pixelSize: view.themeFont.caption
                font.bold: true
                font.letterSpacing: 1.0
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: view.formatClock(view.breaks?.breakSeconds ?? 0)
                textFormat: Text.PlainText
                color: Commons.Color.foreground
                font.family: view.host.themeFont.family
                font.pixelSize: Commons.Style.space(32)
                font.bold: true
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: view.breaks?.activeBreak === "Rest"
                    ? view.trLabel("Look away from the screen and rest your eyes.")
                    : view.trLabel("Take a moment to stand up and stretch.")
                textFormat: Text.PlainText
                color: Qt.darker(Commons.Color.foreground, 1.35)
                font.family: view.host.themeFont.family
                font.pixelSize: view.themeFont.bodySmall
            }

            Ui.Button {
                width: parent.width
                focusable: true
                bordered: true
                active: true
                accent: Commons.Color.accent
                foreground: Commons.Color.accent
                iconText: "✓"
                text: view.trLabel("Finish break")
                onClicked: view.breaks.finishBreak()
            }
        }
    }

    // Quick break actions when idle
    Column {
        visible: !view.breaks?.activeBreak
        width: parent.width
        spacing: view.themeSpace.sm

        Ui.PanelSectionHeader {
            text: view.trLabel("Quick start")
            foreground: Commons.Color.foreground
            fontFamily: view.host.themeFont.family
        }

        Row {
            id: quickBreakRow
            width: parent.width
            spacing: view.themeSpace.sm
            enabled: !view.breaks?.inSession
            Repeater {
                model: ["Stretch", "Rest"]
                delegate: Ui.Button {
                    required property string modelData
                    width: (quickBreakRow.width - quickBreakRow.spacing) / 2
                    text: view.trLabel(modelData)
                    iconText: modelData === "Stretch" ? "󰳟" : "󰈈"
                    bordered: true
                    focusable: true
                    onClicked: view.breaks.startBreak(modelData)
                }
            }
        }

        Ui.Button {
            width: parent.width
            leftAlign: true
            bordered: true
            focusable: true
            iconText: "󰲗"
            text: view.trLabel("Breathe for 1 minute")
            enabled: !view.breaks?.inSession
            onClicked: if (view.breaks.breathe(false)) view.host.page = "Breathing"
        }
    }

    Ui.PanelSeparator { width: parent.width; foreground: Commons.Color.foreground }

    // Schedule settings
    Column {
        width: parent.width
        spacing: view.themeSpace.md

        Ui.PanelSectionHeader {
            text: view.trLabel("Schedule")
            foreground: Commons.Color.foreground
            fontFamily: view.host.themeFont.family
        }

        Row {
            width: parent.width
            spacing: view.themeSpace.sm
            Ui.NumberField {
                readonly property real cellWidth: (parent.width - parent.spacing) / 2
                width: cellWidth
                fieldWidth: cellWidth
                label: view.trLabel("Interval (minutes)")
                from: 1
                to: 240
                value: view.prefs?.intervalMinutes ?? 60
                onModified: n => view.prefs.intervalMinutes = n
            }
            Ui.NumberField {
                readonly property real cellWidth: (parent.width - parent.spacing) / 2
                width: cellWidth
                fieldWidth: cellWidth
                label: view.trLabel("Snooze (minutes)")
                from: 1
                to: 60
                value: view.prefs?.snoozeMinutes ?? 5
                onModified: n => view.prefs.snoozeMinutes = n
            }
        }

        Ui.Button {
            width: parent.width
            bordered: true
            focusable: true
            visible: !!view.prefs?.remindersOn
            enabled: !!view.breaks?.schedule.available
            selected: !!view.breaks?.schedule.snoozed
            iconText: "󰒲"
            text: view.breaks?.schedule.snoozed ? view.trLabel("Snoozed · %1 min").arg(view.prefs.snoozeMinutes) : view.trLabel("Snooze")
            onClicked: view.breaks.schedule.snooze()
        }
    }

    Text {
        visible: text !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        color: Commons.Color.urgent
        font.family: view.host.themeFont.family
        font.pixelSize: view.themeFont.bodySmall
        text: view.breaks?.deliveryError ?? ""
    }
}
