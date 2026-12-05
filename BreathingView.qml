pragma ComponentBehavior: Bound
import "Strings.js" as Strings
import QtQuick
import qs.Ui as Ui
import qs.Commons as Commons
import "Breathing.js" as Breathing

Column {
    id: view
    function trLabel(key: string): string { return Strings.translate(view.host.session?.profile?.language, key) }
    required property var host
    readonly property var session: host.session
    readonly property var custom: Breathing.customs(host.setting("breathingPresets", []))
    readonly property var choices: Breathing.presets.concat(custom)
    property string selected: host.setting("exercise", "Relaxation")
    readonly property var pattern: choices.find(p => p.name === selected) || choices[0]
    readonly property bool idle: !session || session.status === "idle"
    readonly property bool reduced: host.setting("reducedMotion", false) === true
    readonly property var visualStyles: ["Circle", "Bloom", "Box", "Wave"]
    readonly property string visualStyle: {
        const saved = host.setting("visualStyle", "Circle")
        return visualStyles.includes(saved) ? saved : "Circle"
    }
    property bool byCycles: true
    property int limit: 3
    property bool editing: false
    property string original: ""
    property var draft: []
    property string error: ""
    readonly property var labels: [view.trLabel("Inhale"), view.trLabel("Hold after inhale"), view.trLabel("Exhale"), view.trLabel("Hold after exhale")]
    spacing: Commons.Style.space(5)

    function exerciseLabel(name: string): string {
        return Breathing.presets.some(p => p.name === name) ? trLabel(name) : name
    }
    function edit(existing: bool) {
        original = existing ? pattern.name : ""
        nameInput.text = original
        draft = pattern.phases.slice()
        error = ""
        editing = true
    }
    function write(key: string, value: var): bool {
        if (host.setting(key, undefined) === value) {
            error = ""
            return true
        }
        const ok = host.writePreference(key, value)
        error = ok ? "" : view.trLabel("Could not save your preference.")
        return ok
    }
    function save() {
        const entry = {name: nameInput.text.trim(), phases: draft.slice()}
        if (!Breathing.valid(entry) || choices.some(p => p.name === entry.name && p.name !== original)) {
            error = view.trLabel("Choose a unique name and valid phase lengths.")
            return
        }
        const entries = custom.filter(p => p.name !== original).concat([entry])
        if (write("breathingPresets", entries)) {
            selected = entry.name
            editing = false
        }
    }
    function clock(ms: int): string {
        const seconds = Math.ceil(ms / 1000)
        return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
    }
    component Caption: Text {
        width: view.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        color: Commons.Color.foreground
        font.family: view.host.themeFont.family
        font.pixelSize: view.host.themeFont.body
    }
    component Action: Ui.Button { focusable: true }

    Column {
        visible: view.idle && !view.editing
        width: parent.width
        spacing: view.spacing
        Ui.Dropdown {
            width: parent.width
            label: view.trLabel("Exercise")
            value: view.pattern.name
            options: view.choices.map(p => ({value: p.name, label: view.exerciseLabel(p.name)}))
            onChanged: value => {
                view.selected = value
                view.write("exercise", value)
            }
        }
        Caption { text: view.pattern.phases.join(" · ") + view.trLabel(" seconds") }
        Flow {
            width: parent.width
            Action { text: view.trLabel("New"); onClicked: view.edit(false) }
            Action { text: view.trLabel("Edit"); visible: view.custom.some(p => p.name === view.pattern.name); onClicked: view.edit(true) }
        }
        Ui.Dropdown {
            width: parent.width
            label: view.trLabel("Session limit")
            value: view.byCycles ? "cycles" : "minutes"
            options: [{value: "cycles", label: view.trLabel("Cycles")}, {value: "minutes", label: view.trLabel("Minutes")}]
            onChanged: value => view.byCycles = value === "cycles"
        }
        Ui.NumberField { from: 1; to: 120; value: view.limit; onModified: value => view.limit = value }
        Caption { text: view.trLabel("Breathe comfortably. Stop if you feel dizzy or uncomfortable.") }
        Action {
            iconText: !!view.session ? "▶" : ""
            bordered: !!view.session
            active: !!view.session
            foreground: !!view.session ? Commons.Color.accent : Commons.Color.foreground
            text: view.session ? view.trLabel("Start") : view.trLabel("Waiting for session service")
            enabled: !!view.session
            onClicked: view.session.start(view.pattern, view.limit, view.byCycles)
        }
    }
    Column {
        visible: view.editing
        width: parent.width
        spacing: view.spacing
        Ui.TextField { id: nameInput; width: parent.width; placeholderText: view.trLabel("Exercise name"); maximumLength: 48 }
        Grid {
            columns: 2
            spacing: view.spacing
            Repeater {
                model: view.editing ? 4 : 0
                delegate: Ui.NumberField {
                    required property int index
                    label: view.labels[index]
                    from: index % 2 ? 0 : 1
                    to: 60
                    value: view.draft[index]
                    onModified: value => view.draft[index] = value
                }
            }
        }
        Flow {
            width: parent.width
            Action { text: view.trLabel("Save"); onClicked: view.save() }
            Action { text: view.trLabel("Cancel"); onClicked: { view.editing = false; view.error = "" } }
            Action {
                text: view.trLabel("Delete")
                visible: view.original !== ""
                onClicked: {
                    if (view.write("breathingPresets", view.custom.filter(p => p.name !== view.original))) {
                        view.selected = "Relaxation"
                        view.editing = false
                    }
                }
            }
        }
    }
    Column {
        visible: !view.idle
        width: parent.width
        spacing: view.spacing
        readonly property var pos: view.session?.position
        id: progress
        Caption { text: view.exerciseLabel(view.session?.pattern.name ?? "") }
        Loader {
            active: view.visible && view.host.opened && !view.reduced && !view.idle && view.session.status !== "done"
            visible: active
            anchors.horizontalCenter: parent.horizontalCenter
            width: Commons.Style.space(84)
            height: width
            sourceComponent: BreathVisual {
                styleName: view.visualStyle
                phases: view.session.pattern.phases
                phase: progress.pos.phase
                fraction: progress.pos.fraction
                accent: Commons.Color.accent
                track: Commons.Color.foreground
            }
        }
        Caption {
            text: view.session?.status === "done" ? view.trLabel("Complete") :
                  view.labels[progress.pos?.phase ?? 0] + " · " + (progress.pos?.left ?? 0) + " s"
        }
        Caption {
            text: view.trLabel("%1 remaining · %2 cycles completed").arg(view.clock((view.session?.total ?? 0) - (view.session?.elapsed ?? 0))).arg(progress.pos?.cycles ?? 0)
        }
        Rectangle {
            width: parent.width
            height: Commons.Style.space(3)
            color: Commons.Color.foreground
            Rectangle {
                height: parent.height
                width: parent.width * (view.session?.total ? view.session.elapsed / view.session.total : 0)
                color: Commons.Color.accent
            }
        }
        Flow {
            width: parent.width
            Action {
                visible: view.session?.status !== "done"
                text: view.session?.status === "paused" ? view.trLabel("Resume") : view.trLabel("Pause")
                onClicked: view.session.status === "paused" ? view.session.resume() : view.session.pause()
            }
            Action { text: view.trLabel("Restart"); onClicked: view.session.restart() }
            Action { text: view.session?.status === "done" ? view.trLabel("Finish") : view.trLabel("Stop"); onClicked: view.session.stop() }
        }
    }
    Ui.Dropdown {
        width: parent.width
        visible: !view.editing && !view.reduced
        label: view.trLabel("Visualization")
        value: view.visualStyle
        options: view.visualStyles.map(k => ({value: k, label: view.trLabel(k)}))
        onChanged: value => view.write("visualStyle", value)
    }
    Action {
        visible: !view.editing
        text: view.trLabel("Reduced motion")
        selected: view.reduced
        onClicked: view.write("reducedMotion", !view.reduced)
    }
    Caption { visible: view.error !== ""; text: view.error }
}
