pragma ComponentBehavior: Bound
import "Strings.js" as Strings
import QtQuick
import qs.Ui as Ui
import qs.Commons as Commons

Ui.BarWidget {
    id: root
    function trLabel(key: string): string { return Strings.translate(root.session?.profile?.language, key) }
    moduleName: "gruut.zenflow"
    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight
    // The host types these evolving interfaces as QObject on 4.5.
    readonly property var presentation: root
    readonly property var barApi: root.bar
    readonly property var themeFont: Commons.Style.font
    readonly property var session: barApi?.shell?.serviceFor(moduleName) ?? null
    function writePreference(key: string, value: var): bool {
        const updated = Object.assign({}, settings)
        updated[key] = value
        return barApi?.shell?.updateEntryInline(moduleName, updated) === true
    }
    property string chartOrigin: ""
    function showCharts() {
        chartOrigin = page
        page = "Weekly charts"
    }
    property bool opened: false
    property string page: ""
    readonly property var modes: ["Breathing", "Meditation", "Soundscapes", "Mindful Break"]
    readonly property var descriptions: [
        root.trLabel("Follow a timed breathing pattern."),
        root.trLabel("Set aside time for a quiet meditation."),
        root.trLabel("Listen to sounds from your local library."),
        root.trLabel("Schedule reminders to rest your eyes and stretch.")
    ]
    readonly property string defaultPage: String(setting("defaultPage", ""))
    property bool saveFailed: false

    function open() {
        if (session?.breaks?.showBreathing) {
            session.breaks.showBreathing = false
            page = "Breathing"
        } else page = modes.includes(defaultPage) ? defaultPage : ""
        saveFailed = false
        opened = true
    }
    function close() { opened = false }

    function saveDefault(value: string) {
        if (value === defaultPage) {
            saveFailed = false
            return
        }
        const updated = Object.assign({}, settings, { defaultPage: value })
        saveFailed = !barApi?.shell?.updateEntryInline(moduleName, updated)
    }

    readonly property string barTime: {
        if (["running", "paused"].includes(session?.status)) return ""
        const meditation = session?.meditation
        if (["running", "paused"].includes(meditation?.status) && !meditation.focusScreen
                && !session.audio.prefs.hideMeditationTime) return meditation.clock
        if (!session?.breaks?.activeBreak) return session?.audio?.backend?.sleepActive ? session.audio.backend.sleepClock : ""
        const seconds = session.breaks.breakSeconds
        return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
    }

    Ui.BarIconButton {
        id: button
        anchors.fill: parent
        bar: root.bar
        text: root.barTime ? "" : "󰌪"
        labelText: root.vertical && root.barTime ? " " : root.barTime
        fixedWidth: !root.vertical && root.barTime ? clockMetrics.advanceWidth + Commons.Style.space(14)
            : root.vertical ? -1 : slotSize
        fixedHeight: root.vertical && root.barTime ? Commons.Style.space(56)
            : root.vertical ? slotSize : -1
        TextMetrics {
            id: clockMetrics
            font.family: button.fontFamily
            font.pixelSize: button.fontSize
            text: root.barTime
        }
        Text {
            anchors.centerIn: parent
            visible: root.vertical && root.barTime !== ""
            text: root.barTime
            rotation: -90
            color: button.foreground
            font.family: button.fontFamily
            font.pixelSize: button.fontSize
        }
        tooltipText: "ZenFlow"
        interactive: !root.presentation.underFullscreen
        foreground: root.presentation.barForeground ?? root.barApi?.barForeground ?? Commons.Color.foreground
        onPressed: mouseButton => {
            if (mouseButton === Qt.LeftButton)
                root.opened ? root.close() : root.open()
        }
    }

    function openFocus() {
        if (!panel.screen || !session?.meditation) return
        const target = panel.screen
        close()
        session.meditation.focusScreen = target
    }

    Ui.KeyboardPanel {
        id: panel
        anchorItem: button
        bar: root.bar
        owner: root
        open: root.opened
        contentWidth: fittedContentWidth(Commons.Style.space(340))
        contentHeight: fittedContentHeight(loadedContentHeight)
        focusTarget: loadedContent
        content: Flickable {
            id: scroll
            implicitHeight: body.implicitHeight
            contentHeight: body.implicitHeight
            contentWidth: width
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            Keys.onEscapePressed: root.close()
            Connections {
                target: root
                function onPageChanged() { scroll.contentY = 0 }
            }
            Column {
                id: body
                width: scroll.width
                spacing: Commons.Style.space(6)
                Row {
                    width: parent.width
                    spacing: Commons.Style.space(8)
                    Ui.Button {
                        visible: root.page !== ""
                        text: "‹"
                        tooltipText: root.trLabel("Back")
                        Accessible.name: root.trLabel("Back")
                        focusable: true
                        onClicked: root.page = root.page === "Weekly charts" ? root.chartOrigin : ""
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.trLabel(root.page) || "ZenFlow"
                        color: Commons.Color.foreground
                        font.family: root.themeFont.family
                        font.pixelSize: root.themeFont.body
                        font.bold: true
                    }
                }
                Text {
                    width: parent.width
                    visible: root.page === "Settings" || root.page === "Mindful Break"
                    wrapMode: Text.WordWrap
                    color: Commons.Color.foreground
                    font.family: root.themeFont.family
                    font.pixelSize: root.themeFont.body
                    text: root.page === "Settings" ? root.trLabel("Open ZenFlow on") :
                          (root.descriptions[root.modes.indexOf(root.page)] || "")
                }
                Loader {
                    width: parent.width
                    active: root.page === "Breathing"
                    visible: active
                    height: (item as Item)?.implicitHeight ?? 0
                    sourceComponent: BreathingView { host: root }
                }
                Loader {
                    width: parent.width
                    active: root.page === "Soundscapes"
                    visible: active
                    height: (item as Item)?.implicitHeight ?? 0
                    sourceComponent: Soundscapes { hub: root.session?.audio }
                }
                Loader {
                    width: parent.width
                    active: root.page === "Meditation"
                    visible: active
                    height: (item as Item)?.implicitHeight ?? 0
                    sourceComponent: MeditationView { host: root }
                }
                Loader {
                    width: parent.width
                    active: root.page === "Mindful Break"
                    visible: active
                    height: (item as Item)?.implicitHeight ?? 0
                    sourceComponent: BreakView { host: root }
                }
                Loader {
                    width: parent.width
                    active: root.page === "Weekly charts"
                    visible: active
                    height: (item as Item)?.implicitHeight ?? 0
                    sourceComponent: StatsCharts { host: root }
                }
                Rectangle {
                    id: quoteCard
                    visible: root.page === ""
                    width: parent.width
                    height: quote.implicitHeight + Commons.Style.space(28)
                    radius: Commons.Style.cornerRadius
                    color: Qt.alpha(Commons.Color.accent, 0.1)
                    border.color: Qt.alpha(Commons.Color.accent, 0.25)
                    readonly property var lines: [
                        "Take a moment for yourself.",
                        "A quiet minute is enough to begin.",
                        "Let the next breath set the pace.",
                        "Make room for a little rest."
                    ]
                    property int index: 0
                    readonly property bool animate: root.setting("reducedMotion", false) !== true
                    Text {
                        id: quote
                        anchors.centerIn: parent
                        width: parent.width - Commons.Style.space(26)
                        text: "“" + root.trLabel(quoteCard.lines[quoteCard.index]) + "”"
                        wrapMode: Text.WordWrap
                        horizontalAlignment: Text.AlignHCenter
                        color: Commons.Color.foreground
                        font.family: root.themeFont.family
                        font.pixelSize: root.themeFont.body
                        font.italic: true
                    }
                    Timer {
                        interval: 12000
                        repeat: true
                        running: root.opened && quoteCard.visible && quoteCard.animate
                        onTriggered: crossfade.start()
                    }
                    SequentialAnimation {
                        id: crossfade
                        NumberAnimation { target: quote; property: "opacity"; to: 0; duration: 220 }
                        ScriptAction { script: quoteCard.index = (quoteCard.index + 1) % quoteCard.lines.length }
                        NumberAnimation { target: quote; property: "opacity"; to: 1; duration: 350 }
                        onStopped: quote.opacity = 1
                    }
                }
                Repeater {
                    model: root.page === "" ? root.modes.slice(0, 2) : []
                    delegate: Ui.Button {
                        required property string modelData
                        required property int index
                        width: parent.width
                        text: root.trLabel(modelData)
                        iconText: modelData === "Breathing" ? "≈" : "◉"
                        tooltipText: root.descriptions[index]
                        leftAlign: true
                        bordered: true
                        active: true
                        accent: Commons.Color.accent
                        foreground: Commons.Color.accent
                        verticalPadding: Commons.Style.space(13)
                        focusable: true
                        onClicked: root.page = modelData
                    }
                }
                Repeater {
                    model: root.page === "" ? root.modes.slice(2).concat(["Weekly charts", "Settings"]) :
                           root.page === "Settings" ? [""].concat(root.modes) : []
                    delegate: Ui.Button {
                        required property string modelData
                        width: parent.width
                        iconText: ({
                            "": "☰",
                            "Breathing": "≈",
                            "Meditation": "◉",
                            "Soundscapes": "♫",
                            "Mindful Break": "◷",
                            "Weekly charts": "󰄨",
                            "Settings": "⚙"
                        })[modelData] ?? ""
                        text: root.trLabel(modelData) || root.trLabel("Mode selection")
                        leftAlign: true
                        focusable: true
                        selected: root.page === "Settings" && modelData === root.defaultPage
                        onClicked: {
                            if (root.page === "Settings") root.saveDefault(modelData)
                            else if (modelData === "Weekly charts") root.showCharts()
                            else root.page = modelData
                        }
                    }
                }
                Loader {
                    width: parent.width
                    active: root.page === "Settings"
                    visible: active
                    height: (item as Item)?.implicitHeight ?? 0
                    sourceComponent: ProfileView { host: root }
                }
                Text {
                    visible: root.page === "Settings" && root.saveFailed
                    text: root.trLabel("Could not save your preference.")
                    color: Commons.Color.foreground
                    font.pixelSize: root.themeFont.body
                }
            }
        }
    }
}
