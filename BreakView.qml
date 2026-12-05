pragma ComponentBehavior: Bound
import "Strings.js" as Strings
import QtQuick
import qs.Ui as Ui
import qs.Commons as Commons

Column {
    id: view
    function trLabel(key: string): string { return Strings.translate(view.host.session?.profile?.language, key) }
    required property var host
    readonly property var breaks: host.session?.breaks
    readonly property var prefs: breaks?.prefs
    spacing: Commons.Style.space(6)
    enabled: !!breaks
    Ui.Button {
        focusable: true
        text: view.prefs?.remindersOn ? view.trLabel("Reminders on") : view.trLabel("Reminders off")
        selected: !!view.prefs?.remindersOn
        onClicked: view.prefs.remindersOn = !selected
    }
    Flow {
        width: parent.width
        visible: !view.breaks?.activeBreak
        enabled: !view.breaks?.inSession
        Repeater {
            model: ["Stretch", "Rest"]
            delegate: Ui.Button {
                required property string modelData
                text: view.trLabel(modelData)
                iconText: "▶"
                focusable: true
                onClicked: view.breaks.startBreak(modelData)
            }
        }
    }
    Ui.Button {
        visible: !!view.breaks?.activeBreak
        text: view.trLabel("Finish break") + " · " + view.trLabel(view.breaks?.activeBreak ?? "") + " · "
            + Math.floor((view.breaks?.breakSeconds ?? 0) / 60) + ":" + String((view.breaks?.breakSeconds ?? 0) % 60).padStart(2, "0")
        focusable: true
        onClicked: view.breaks.finishBreak()
    }
    Ui.NumberField {
        label: view.trLabel("Interval (minutes)")
        from: 1
        to: 240
        value: view.prefs?.intervalMinutes ?? 60
        onModified: n => view.prefs.intervalMinutes = n
    }
    Ui.NumberField {
        label: view.trLabel("Snooze (minutes)")
        from: 1
        to: 60
        value: view.prefs?.snoozeMinutes ?? 5
        onModified: n => view.prefs.snoozeMinutes = n
    }
    Ui.Button {
        focusable: true
        visible: !!view.prefs?.remindersOn
        enabled: !!view.breaks?.schedule.available
        text: view.breaks?.schedule.snoozed ? view.trLabel("Snoozed · %1 min").arg(view.prefs.snoozeMinutes) : view.trLabel("Snooze")
        onClicked: view.breaks.schedule.snooze()
    }
    Ui.Button {
        focusable: true
        text: view.trLabel("Breathe for 1 minute")
        enabled: !view.breaks?.inSession
        onClicked: if (view.breaks.breathe(false)) view.host.page = "Breathing"
    }
    Text {
        visible: text !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        color: Commons.Color.foreground
        text: view.breaks?.deliveryError ?? ""
    }
}
