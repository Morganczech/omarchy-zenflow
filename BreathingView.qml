pragma ComponentBehavior: Bound
import "Strings.js" as Strings
import QtQuick
import qs.Ui as Ui
import qs.Commons as Commons
import "Breathing.js" as Breathing

Column {
    id: view
    readonly property var themeSpace: Commons.Style.spacing
    readonly property var themeFont: Commons.Style.font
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
    property var draft: [4, 0, 6, 0]
    property string error: ""
    readonly property var labels: [view.trLabel("Inhale"), view.trLabel("Hold after inhale"), view.trLabel("Exhale"), view.trLabel("Hold after exhale")]
    readonly property var shortLabels: [view.trLabel("Inhale"), view.trLabel("Hold"), view.trLabel("Exhale"), view.trLabel("Hold")]
    spacing: view.themeSpace.lg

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

    // Idle Setup
    Column {
        visible: view.idle && !view.editing
        width: parent.width
        spacing: view.themeSpace.md

        Row {
            width: parent.width
            spacing: view.themeSpace.sm
            Ui.Dropdown {
                width: parent.width - actionsRow.width - parent.spacing
                label: view.trLabel("Exercise")
                value: view.pattern.name
                options: view.choices.map(p => ({value: p.name, label: view.exerciseLabel(p.name)}))
                onChanged: value => {
                    view.selected = value
                    view.write("exercise", value)
                }
            }
            Row {
                id: actionsRow
                anchors.bottom: parent.bottom
                spacing: view.themeSpace.xs
                Action {
                    iconText: "+"
                    tooltipText: view.trLabel("New")
                    Accessible.name: tooltipText
                    bordered: true
                    onClicked: view.edit(false)
                }
                Action {
                    iconText: "✎"
                    tooltipText: view.trLabel("Edit")
                    Accessible.name: tooltipText
                    bordered: true
                    visible: view.custom.some(p => p.name === view.pattern.name)
                    onClicked: view.edit(true)
                }
            }
        }

        // 4-phase rhythm pills
        Row {
            id: phasePillsRow
            width: parent.width
            spacing: view.themeSpace.xs
            Repeater {
                model: 4
                delegate: Ui.BorderSurface {
                    id: phasePill
                    required property int index
                    readonly property int secs: view.pattern.phases[index] ?? 0
                    width: (phasePillsRow.width - phasePillsRow.spacing * 3) / 4
                    implicitHeight: phaseCol.implicitHeight + Commons.Style.space(8)
                    radius: Commons.Style.cornerRadius
                    color: secs > 0 ? Qt.alpha(Commons.Color.accent, 0.08) : Qt.alpha(Commons.Color.foreground, 0.03)
                    borderSpec: Commons.Border.flat(Qt.alpha(secs > 0 ? Commons.Color.accent : Commons.Color.foreground, secs > 0 ? 0.25 : 0.12), 1)
                    Column {
                        id: phaseCol
                        anchors.centerIn: parent
                        spacing: Commons.Style.space(1)
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: view.shortLabels[phasePill.index]
                            textFormat: Text.PlainText
                            color: Qt.darker(Commons.Color.foreground, phasePill.secs > 0 ? 1.3 : 1.7)
                            font.family: view.host.themeFont.family
                            font.pixelSize: view.themeFont.caption
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: phasePill.secs + " s"
                            textFormat: Text.PlainText
                            color: phasePill.secs > 0 ? Commons.Color.foreground : Qt.darker(Commons.Color.foreground, 1.7)
                            font.family: view.host.themeFont.family
                            font.pixelSize: view.themeFont.bodySmall
                            font.bold: phasePill.secs > 0
                        }
                    }
                }
            }
        }

        Ui.PanelSeparator { width: parent.width; foreground: Commons.Color.foreground }

        Ui.PanelSectionHeader {
            text: view.trLabel("Session limit")
            foreground: Commons.Color.foreground
            fontFamily: view.host.themeFont.family
        }

        Row {
            width: parent.width
            spacing: view.themeSpace.sm
            Ui.ButtonGroup {
                id: limitGroup
                anchors.verticalCenter: parent.verticalCenter
                options: [
                    { value: "cycles", label: view.trLabel("Cycles") },
                    { value: "minutes", label: view.trLabel("Minutes") }
                ]
                value: view.byCycles ? "cycles" : "minutes"
                onChanged: value => view.byCycles = value === "cycles"
            }
            Ui.NumberField {
                width: Math.max(Commons.Style.space(88), parent.width - limitGroup.width - parent.spacing)
                fieldWidth: width
                from: 1
                to: 120
                value: view.limit
                onModified: value => view.limit = value
            }
        }

        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            color: Qt.darker(Commons.Color.foreground, 1.45)
            font.family: view.host.themeFont.family
            font.pixelSize: view.themeFont.caption
            text: view.trLabel("Breathe comfortably. Stop if you feel dizzy or uncomfortable.")
        }

        Action {
            width: parent.width
            iconText: view.session ? "▶" : ""
            bordered: !!view.session
            active: !!view.session
            accent: Commons.Color.accent
            foreground: view.session ? Commons.Color.accent : Commons.Color.foreground
            verticalPadding: Commons.Style.space(9)
            text: view.session ? view.trLabel("Start") : view.trLabel("Waiting for session service")
            enabled: !!view.session
            onClicked: view.session.start(view.pattern, view.limit, view.byCycles)
        }
    }

    // Pattern Editor
    Column {
        visible: view.editing
        width: parent.width
        spacing: view.themeSpace.md

        Row {
            width: parent.width
            spacing: view.themeSpace.sm
            Text {
                width: parent.width - cyclePreview.width - parent.spacing
                anchors.verticalCenter: parent.verticalCenter
                text: view.trLabel(view.original !== "" ? "Edit pattern" : "New pattern")
                textFormat: Text.PlainText
                color: Commons.Color.foreground
                font.family: view.host.themeFont.family
                font.pixelSize: view.themeFont.subtitle
                font.bold: true
            }
            Text {
                id: cyclePreview
                anchors.verticalCenter: parent.verticalCenter
                text: view.trLabel("%1 s / cycle").arg(view.draft.reduce((s, n) => s + (Number(n) || 0), 0))
                textFormat: Text.PlainText
                color: Commons.Color.accent
                font.family: view.host.themeFont.family
                font.pixelSize: view.themeFont.caption
                font.bold: true
            }
        }

        Ui.TextField {
            id: nameInput
            width: parent.width
            placeholderText: view.trLabel("Exercise name")
            maximumLength: 48
        }

        Grid {
            width: parent.width
            columns: 2
            columnSpacing: view.themeSpace.sm
            rowSpacing: view.themeSpace.sm
            Repeater {
                model: view.editing ? 4 : 0
                delegate: Ui.NumberField {
                    required property int index
                    readonly property real cellWidth: (parent.width - view.themeSpace.sm) / 2
                    width: cellWidth
                    fieldWidth: cellWidth
                    label: view.labels[index]
                    from: index % 2 ? 0 : 1
                    to: 60
                    value: view.draft[index]
                    onModified: value => {
                        const next = view.draft.slice()
                        next[index] = value
                        view.draft = next
                    }
                }
            }
        }

        Flow {
            width: parent.width
            spacing: view.themeSpace.sm
            Action {
                text: view.trLabel("Save")
                bordered: true
                active: true
                accent: Commons.Color.accent
                foreground: Commons.Color.accent
                onClicked: view.save()
            }
            Action {
                text: view.trLabel("Cancel")
                bordered: true
                onClicked: { view.editing = false; view.error = "" }
            }
            Action {
                text: view.trLabel("Delete")
                bordered: true
                foreground: Commons.Color.urgent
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

    // Active / Done Exercise View
    Column {
        id: progress
        visible: !view.idle
        width: parent.width
        spacing: view.themeSpace.md
        readonly property var pos: view.session?.position

        Ui.BorderSurface {
            width: parent.width
            implicitHeight: heroCol.implicitHeight + Commons.Style.space(22)
            radius: Commons.Style.cornerRadius
            color: Qt.alpha(Commons.Color.accent, 0.08)
            borderSpec: Commons.Border.flat(Qt.alpha(Commons.Color.accent, 0.25), 1)

            Column {
                id: heroCol
                anchors.centerIn: parent
                width: parent.width - Commons.Style.space(24)
                spacing: view.themeSpace.md

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: view.exerciseLabel(view.session?.pattern.name ?? "").toUpperCase()
                    textFormat: Text.PlainText
                    color: Qt.darker(Commons.Color.foreground, 1.4)
                    font.family: view.host.themeFont.family
                    font.pixelSize: view.themeFont.caption
                    font.bold: true
                    font.letterSpacing: 1.1
                }

                Loader {
                    active: view.visible && view.host.opened && !view.reduced && !view.idle && view.session.status !== "done"
                    visible: active
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Commons.Style.space(132)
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

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: view.session?.status === "done"
                        ? "✓  " + view.trLabel("Complete")
                        : view.labels[progress.pos?.phase ?? 0] + " · " + (progress.pos?.left ?? 0) + " s"
                    textFormat: Text.PlainText
                    color: view.session?.status === "done" ? Commons.Color.accent : Commons.Color.foreground
                    font.family: view.host.themeFont.family
                    font.pixelSize: view.themeFont.heading
                    font.bold: true
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: view.trLabel("%1 remaining · %2 cycles completed")
                        .arg(view.clock((view.session?.total ?? 0) - (view.session?.elapsed ?? 0)))
                        .arg(progress.pos?.cycles ?? 0)
                    textFormat: Text.PlainText
                    color: Qt.darker(Commons.Color.foreground, 1.35)
                    font.family: view.host.themeFont.family
                    font.pixelSize: view.themeFont.bodySmall
                }
            }
        }

        Rectangle {
            width: parent.width
            height: Commons.Style.space(5)
            radius: height / 2
            color: Qt.alpha(Commons.Color.foreground, 0.16)
            Rectangle {
                height: parent.height
                radius: parent.radius
                width: parent.width * (view.session?.total ? view.session.elapsed / view.session.total : 0)
                color: Commons.Color.accent
            }
        }

        Flow {
            width: parent.width
            spacing: view.themeSpace.sm
            Action {
                visible: view.session?.status !== "done"
                bordered: true
                active: true
                accent: Commons.Color.accent
                foreground: Commons.Color.accent
                iconText: view.session?.status === "paused" ? "󰐊" : "󰏤"
                text: view.session?.status === "paused" ? view.trLabel("Resume") : view.trLabel("Pause")
                onClicked: view.session.status === "paused" ? view.session.resume() : view.session.pause()
            }
            Action {
                bordered: true
                iconText: "󰑐"
                text: view.trLabel("Restart")
                onClicked: view.session.restart()
            }
            Action {
                bordered: true
                iconText: view.session?.status === "done" ? "✓" : "󰓛"
                text: view.session?.status === "done" ? view.trLabel("Finish") : view.trLabel("Stop")
                onClicked: view.session.stop()
            }
        }
    }

    Ui.PanelSeparator {
        visible: !view.editing
        width: parent.width
        foreground: Commons.Color.foreground
    }

    // Visualization & Accessibility
    Column {
        visible: !view.editing
        width: parent.width
        spacing: view.themeSpace.md

        Ui.PanelSectionHeader {
            visible: !view.reduced
            text: view.trLabel("Visualization")
            foreground: Commons.Color.foreground
            fontFamily: view.host.themeFont.family
        }

        Ui.ButtonGroup {
            visible: !view.reduced
            options: view.visualStyles.map(k => ({ value: k, label: view.trLabel(k) }))
            value: view.visualStyle
            onChanged: value => view.write("visualStyle", value)
        }

        Ui.Toggle {
            width: parent.width
            label: view.trLabel("Reduced motion")
            description: view.trLabel(view.reduced ? "Enabled" : "Off")
            checked: view.reduced
            onClicked: view.write("reducedMotion", !view.reduced)
        }
    }

    Caption {
        visible: view.error !== ""
        text: view.error
        color: Commons.Color.urgent
    }
}
