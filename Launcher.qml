pragma ComponentBehavior: Bound
import "Strings.js" as Strings
import QtQuick
import qs.Ui as Ui
import qs.Commons as Commons

Ui.BarWidget {
    id: root
    readonly property var themeSpace: Commons.Style.spacing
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
    readonly property var modeIcons: ["󰖝", "◉", "♫", "◷"]
    readonly property var descriptions: [
        root.trLabel("Follow a timed breathing pattern."),
        root.trLabel("Set aside time for a quiet meditation."),
        root.trLabel("Listen to sounds from your local library."),
        root.trLabel("Schedule reminders to rest your eyes and stretch.")
    ]
    readonly property string defaultPage: String(setting("defaultPage", ""))
    property bool saveFailed: false

    readonly property bool breathingActive: ["running", "paused"].includes(session?.status)
    readonly property bool meditationActive: ["running", "paused"].includes(session?.meditation?.status)
    readonly property bool breakActive: !!session?.breaks?.activeBreak
    readonly property bool audioPlaying: !!session?.audio?.backend?.playing
    readonly property bool audioPaused: !!session?.audio?.backend?.paused
    readonly property bool hasActiveSession: breathingActive || meditationActive || breakActive || audioPlaying

    function formatClock(seconds: int): string {
        const safe = Math.max(0, seconds)
        return Math.floor(safe / 60) + ":" + String(safe % 60).padStart(2, "0")
    }

    function trackTitle(url: string): string {
        const name = decodeURIComponent(String(url || "").split("/").pop() || "")
        return name.replace(/\.(opus|ogg|mp3|flac|wav)$/i, "")
    }

    readonly property string breathingClock: {
        if (!breathingActive) return ""
        const rem = Math.max(0, (session?.total ?? 0) - (session?.elapsed ?? 0))
        return formatClock(Math.ceil(rem / 1000))
    }

    readonly property string breakClock: breakActive ? formatClock(session?.breaks?.breakSeconds ?? 0) : ""

    readonly property string activeModePage: {
        if (breathingActive) return "Breathing"
        if (meditationActive) return "Meditation"
        if (breakActive) return "Mindful Break"
        if (audioPlaying || audioPaused) return "Soundscapes"
        return ""
    }

    readonly property string activeBannerTitle: {
        if (breathingActive) {
            const labels = [trLabel("Inhale"), trLabel("Hold after inhale"), trLabel("Exhale"), trLabel("Hold after exhale")]
            const pos = session?.position
            const phaseText = session?.status === "paused" ? trLabel("Paused") : (labels[pos?.phase ?? 0] || trLabel("Breathing"))
            return phaseText + " · " + breathingClock
        }
        if (meditationActive) {
            const m = session?.meditation
            const state = m?.status === "paused" ? trLabel("Paused") : trLabel("Meditating")
            return session?.audio?.prefs?.hideMeditationTime ? state : (state + " · " + (m?.clock ?? ""))
        }
        if (breakActive) {
            return trLabel(session?.breaks?.activeBreak ?? "") + " · " + breakClock
        }
        if (audioPlaying || audioPaused) {
            const title = trackTitle(session?.audio?.backend?.current ?? "")
            return (audioPaused ? trLabel("Paused") : trLabel("Now playing")) + (title ? " · " + title : "")
        }
        return ""
    }

    function modeBadge(modeName: string): string {
        if (modeName === "Breathing" && breathingActive) return breathingClock
        if (modeName === "Meditation" && meditationActive)
            return session?.audio?.prefs?.hideMeditationTime ? trLabel("Active session") : (session?.meditation?.clock ?? "")
        if (modeName === "Soundscapes") {
            if (audioPlaying) return trLabel("Now playing")
            const count = session?.audio?.tracks?.length ?? 0
            return count > 0 ? trLabel("%1 tracks").arg(count) : ""
        }
        if (modeName === "Mindful Break") {
            if (breakActive) return breakClock
            if (session?.breaks?.prefs?.remindersOn)
                return trLabel("Every %1 min").arg(session.breaks.prefs.intervalMinutes)
        }
        return ""
    }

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
        if (breathingActive) return breathingClock
        const meditation = session?.meditation
        if (meditationActive && !meditation?.focusScreen && !session?.audio?.prefs?.hideMeditationTime)
            return meditation?.clock ?? ""
        if (breakActive) return breakClock
        if (session?.audio?.backend?.sleepActive) return session.audio.backend.sleepClock
        return ""
    }

    readonly property string barTooltip: {
        if (breathingActive) return "ZenFlow · " + trLabel("Breathing") + " (" + breathingClock + ")"
        if (meditationActive) return "ZenFlow · " + trLabel("Meditation") + (session?.audio?.prefs?.hideMeditationTime ? "" : " (" + (session?.meditation?.clock ?? "") + ")")
        if (breakActive) return "ZenFlow · " + trLabel(session?.breaks?.activeBreak ?? "") + " (" + breakClock + ")"
        if (audioPlaying) {
            const title = trackTitle(session?.audio?.backend?.current ?? "")
            return "ZenFlow · " + (title || trLabel("Soundscapes"))
        }
        if (session?.breaks?.prefs?.remindersOn) return "ZenFlow · " + trLabel("Reminders on")
        return "ZenFlow"
    }

    Ui.BarIconButton {
        id: button
        anchors.fill: parent
        bar: root.bar
        text: root.barTime ? "" : "󰌪"
        labelText: root.vertical && root.barTime ? " " : root.barTime
        active: root.hasActiveSession
        useActiveColor: true
        activeColor: Commons.Color.accent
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
            color: root.hasActiveSession ? Commons.Color.accent : button.foreground
            font.family: button.fontFamily
            font.pixelSize: button.fontSize
        }
        tooltipText: root.barTooltip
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
        contentWidth: fittedContentWidth(Commons.Style.space(360))
        contentHeight: fittedContentHeight(loadedContentHeight, Commons.Style.space(600))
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
                spacing: root.themeSpace.lg

                // Home hero header
                Ui.PanelHero {
                    visible: root.page === ""
                    width: parent.width
                    title: "ZenFlow"
                    meta: root.activeBannerTitle || root.trLabel("Mindful workspace")
                    foreground: Commons.Color.foreground
                    fontFamily: root.themeFont.family
                    iconComponent: Text {
                        text: "󰌪"
                        textFormat: Text.PlainText
                        color: Commons.Color.accent
                        font.family: root.themeFont.family
                        font.pixelSize: root.themeFont.display
                    }
                    trailingControl: Row {
                        spacing: root.themeSpace.xs
                        Ui.PanelActionButton {
                            iconText: "󰄨"
                            tooltipText: root.trLabel("Weekly charts")
                            Accessible.name: tooltipText
                            focusable: true
                            onClicked: root.showCharts()
                        }
                        Ui.PanelActionButton {
                            iconText: "⚙"
                            tooltipText: root.trLabel("Settings")
                            Accessible.name: tooltipText
                            focusable: true
                            onClicked: root.page = "Settings"
                        }
                    }
                }

                // Subpage navigation header
                Item {
                    visible: root.page !== ""
                    width: parent.width
                    height: Math.max(backBtn.implicitHeight, pageTitle.implicitHeight)
                    Ui.PanelActionButton {
                        id: backBtn
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        iconText: "‹"
                        fontSize: root.themeFont.heading
                        tooltipText: root.trLabel("Back")
                        Accessible.name: tooltipText
                        focusable: true
                        onClicked: root.page = root.page === "Weekly charts" ? root.chartOrigin : ""
                    }
                    Text {
                        id: pageTitle
                        anchors.left: backBtn.right
                        anchors.leftMargin: root.themeSpace.md
                        anchors.right: quickRight.left
                        anchors.rightMargin: root.themeSpace.sm
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.trLabel(root.page) || "ZenFlow"
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Commons.Color.foreground
                        font.family: root.themeFont.family
                        font.pixelSize: root.themeFont.title
                        font.bold: true
                    }
                    Row {
                        id: quickRight
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: root.themeSpace.xs
                        Ui.PanelActionButton {
                            visible: root.page === "Breathing" || root.page === "Meditation"
                            iconText: "♫"
                            tooltipText: root.trLabel("Soundscapes")
                            Accessible.name: tooltipText
                            hoverColor: Commons.Color.accent
                            focusable: true
                            onClicked: root.page = "Soundscapes"
                        }
                        Ui.PanelActionButton {
                            visible: root.page !== "Weekly charts" && root.page !== "Settings"
                            iconText: "󰄨"
                            tooltipText: root.trLabel("Weekly charts")
                            Accessible.name: tooltipText
                            focusable: true
                            onClicked: root.showCharts()
                        }
                    }
                }

                Ui.PanelSeparator {
                    width: parent.width
                    foreground: Commons.Color.foreground
                }

                // Active session quick card on Home
                Ui.BorderSurface {
                    id: activeCard
                    visible: root.page === "" && root.activeModePage !== ""
                    width: parent.width
                    implicitHeight: activeRow.implicitHeight + Commons.Style.space(14)
                    radius: Commons.Style.cornerRadius
                    color: activeArea.containsMouse ? Qt.alpha(Commons.Color.accent, 0.16) : Qt.alpha(Commons.Color.accent, 0.10)
                    borderSpec: Commons.Border.flat(Qt.alpha(Commons.Color.accent, 0.35), 1)

                    MouseArea {
                        id: activeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.page = root.activeModePage
                    }

                    Row {
                        id: activeRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: Commons.Style.space(12)
                        anchors.rightMargin: Commons.Style.space(10)
                        spacing: root.themeSpace.md

                        Rectangle {
                            width: Commons.Style.space(8)
                            height: Commons.Style.space(8)
                            radius: width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: Commons.Color.accent
                        }

                        Column {
                            width: parent.width - Commons.Style.space(8) - quickControlBtn.width - parent.spacing * 2
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Commons.Style.space(1)
                            Text {
                                text: root.trLabel("Active session").toUpperCase()
                                textFormat: Text.PlainText
                                color: Commons.Color.accent
                                font.family: root.themeFont.family
                                font.pixelSize: root.themeFont.caption
                                font.bold: true
                                font.letterSpacing: 0.8
                            }
                            Text {
                                width: parent.width
                                text: root.activeBannerTitle
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: Commons.Color.foreground
                                font.family: root.themeFont.family
                                font.pixelSize: root.themeFont.body
                                font.bold: true
                            }
                        }

                        Ui.PanelActionButton {
                            id: quickControlBtn
                            anchors.verticalCenter: parent.verticalCenter
                            focusable: true
                            bordered: true
                            hoverColor: Commons.Color.accent
                            iconText: {
                                if (root.breathingActive) return root.session?.status === "paused" ? "󰐊" : "󰏤"
                                if (root.meditationActive) return root.session?.meditation?.status === "paused" ? "󰐊" : "󰏤"
                                if (root.breakActive) return "✓"
                                return root.audioPlaying ? "󰏤" : "󰐊"
                            }
                            tooltipText: {
                                if (root.breathingActive) return root.trLabel(root.session?.status === "paused" ? "Resume" : "Pause")
                                if (root.meditationActive) return root.trLabel(root.session?.meditation?.status === "paused" ? "Resume" : "Pause")
                                if (root.breakActive) return root.trLabel("Finish break")
                                return root.trLabel(root.audioPlaying ? "Pause" : "Resume")
                            }
                            onClicked: {
                                if (root.breathingActive) {
                                    if (root.session.status === "paused") root.session.resume()
                                    else root.session.pause()
                                } else if (root.meditationActive) {
                                    if (root.session.meditation.status === "paused") root.session.meditation.resume()
                                    else root.session.meditation.pause()
                                } else if (root.breakActive) {
                                    root.session.breaks.finishBreak()
                                } else if (root.session?.audio?.backend) {
                                    if (root.audioPlaying) root.session.audio.backend.fade(0, "pause")
                                    else root.session.audio.backend.resume()
                                }
                            }
                        }
                    }
                }

                // Mode cards on Home
                Column {
                    visible: root.page === ""
                    width: parent.width
                    spacing: root.themeSpace.md
                    Repeater {
                        model: root.page === "" ? root.modes : []
                        delegate: Ui.BorderSurface {
                            id: modeCard
                            required property string modelData
                            required property int index
                            readonly property bool _focused: activeFocus
                            readonly property bool _hot: cardArea.containsMouse
                            readonly property string badgeText: root.modeBadge(modelData)

                            width: parent.width
                            implicitHeight: cardRow.implicitHeight + Commons.Style.space(16)
                            radius: Commons.Style.cornerRadius
                            activeFocusOnTab: true
                            color: Commons.Style.controlFill(_focused, _hot, Commons.Color.foreground, Commons.Color.accent)
                            borderSpec: Commons.Border.controlSpec(_focused ? "focus" : (_hot ? "hover-cursor" : "normal"), Commons.Color.foreground, Commons.Color.accent)

                            Behavior on color { ColorAnimation { duration: Commons.Style.duration(100) } }
                            scale: cardArea.pressed ? 0.985 : 1
                            Behavior on scale { NumberAnimation { duration: Commons.Style.duration(140); easing.type: Easing.OutCubic } }

                            Keys.onReturnPressed: root.page = modeCard.modelData
                            Keys.onEnterPressed: root.page = modeCard.modelData
                            Keys.onSpacePressed: root.page = modeCard.modelData

                            MouseArea {
                                id: cardArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.page = modeCard.modelData
                            }

                            Row {
                                id: cardRow
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: Commons.Style.space(10)
                                anchors.rightMargin: Commons.Style.space(10)
                                spacing: root.themeSpace.lg

                                Rectangle {
                                    id: iconBadge
                                    width: Commons.Style.space(32)
                                    height: Commons.Style.space(32)
                                    radius: Commons.Style.cornerRadius > 0 ? Math.min(Commons.Style.cornerRadius, Commons.Style.space(8)) : 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: Qt.alpha(Commons.Color.accent, modeCard._hot ? 0.22 : 0.14)
                                    Text {
                                        anchors.centerIn: parent
                                        text: root.modeIcons[modeCard.index] ?? ""
                                        textFormat: Text.PlainText
                                        color: Commons.Color.accent
                                        font.family: root.themeFont.family
                                        font.pixelSize: root.themeFont.iconLarge
                                    }
                                }

                                Column {
                                    width: parent.width - iconBadge.width - trailingMeta.width - parent.spacing * 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: Commons.Style.space(2)
                                    Text {
                                        width: parent.width
                                        text: root.trLabel(modeCard.modelData)
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        color: Commons.Color.foreground
                                        font.family: root.themeFont.family
                                        font.pixelSize: root.themeFont.subtitle
                                        font.bold: true
                                    }
                                    Text {
                                        width: parent.width
                                        text: root.descriptions[modeCard.index] ?? ""
                                        textFormat: Text.PlainText
                                        wrapMode: Text.WordWrap
                                        color: Qt.darker(Commons.Color.foreground, 1.45)
                                        font.family: root.themeFont.family
                                        font.pixelSize: root.themeFont.caption
                                    }
                                }

                                Row {
                                    id: trailingMeta
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: root.themeSpace.xs
                                    Ui.BorderSurface {
                                        visible: modeCard.badgeText !== ""
                                        anchors.verticalCenter: parent.verticalCenter
                                        implicitWidth: badgeLabel.implicitWidth + Commons.Style.space(10)
                                        implicitHeight: badgeLabel.implicitHeight + Commons.Style.space(4)
                                        radius: Commons.Style.cornerRadius
                                        color: Qt.alpha(Commons.Color.accent, 0.12)
                                        borderSpec: Commons.Border.flat(Qt.alpha(Commons.Color.accent, 0.3), 1)
                                        Text {
                                            id: badgeLabel
                                            anchors.centerIn: parent
                                            text: modeCard.badgeText
                                            textFormat: Text.PlainText
                                            color: Commons.Color.accent
                                            font.family: root.themeFont.family
                                            font.pixelSize: root.themeFont.caption
                                            font.bold: true
                                        }
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "›"
                                        textFormat: Text.PlainText
                                        color: Qt.darker(Commons.Color.foreground, 1.5)
                                        font.family: root.themeFont.family
                                        font.pixelSize: root.themeFont.title
                                    }
                                }
                            }
                        }
                    }
                }

                // Subtle mindful quote footer on Home
                Item {
                    id: quoteCard
                    visible: root.page === ""
                    width: parent.width
                    implicitHeight: quote.implicitHeight + Commons.Style.space(12)
                    readonly property var lines: [
                        "Take a moment for yourself.",
                        "A quiet minute is enough to begin.",
                        "Let the next breath set the pace.",
                        "Make room for a little rest."
                    ]
                    property int index: 0
                    readonly property bool animate: root.setting("reducedMotion", false) !== true && !Commons.Style.reduceMotion

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: quote.top
                        anchors.bottom: quote.bottom
                        width: Commons.Style.space(2)
                        radius: width / 2
                        color: Qt.alpha(Commons.Color.accent, 0.5)
                    }
                    Text {
                        id: quote
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: Commons.Style.space(10)
                        anchors.verticalCenter: parent.verticalCenter
                        text: "“" + root.trLabel(quoteCard.lines[quoteCard.index]) + "”"
                        textFormat: Text.PlainText
                        wrapMode: Text.WordWrap
                        color: Qt.darker(Commons.Color.foreground, 1.35)
                        font.family: root.themeFont.family
                        font.pixelSize: root.themeFont.bodySmall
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

                // Subpage Views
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

                // Settings Page
                Column {
                    visible: root.page === "Settings"
                    width: parent.width
                    spacing: root.themeSpace.lg

                    Ui.PanelSectionHeader {
                        text: root.trLabel("General")
                        foreground: Commons.Color.foreground
                        fontFamily: root.themeFont.family
                    }

                    Ui.Dropdown {
                        width: parent.width
                        label: root.trLabel("Open ZenFlow on")
                        value: root.defaultPage
                        options: [{ value: "", label: root.trLabel("Mode selection") }]
                            .concat(root.modes.map(m => ({ value: m, label: root.trLabel(m) })))
                        onChanged: value => root.saveDefault(value)
                    }

                    Loader {
                        width: parent.width
                        active: root.page === "Settings"
                        visible: active
                        height: (item as Item)?.implicitHeight ?? 0
                        sourceComponent: ProfileView { host: root }
                    }

                    Text {
                        visible: root.saveFailed
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: root.trLabel("Could not save your preference.")
                        textFormat: Text.PlainText
                        color: Commons.Color.urgent
                        font.family: root.themeFont.family
                        font.pixelSize: root.themeFont.bodySmall
                    }
                }
            }
        }
    }
}
