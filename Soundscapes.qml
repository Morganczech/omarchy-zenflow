pragma ComponentBehavior: Bound
import "Strings.js" as Strings
import QtQuick
import QtQuick.Dialogs
import Qt.labs.folderlistmodel
import qs.Ui as Ui
import qs.Commons as Commons
import "AudioLibrary.js" as Library

Column {
    id: view
    readonly property var themeSpace: Commons.Style.spacing
    readonly property var themeFont: Commons.Style.font
    function trLabel(key: string): string { return Strings.translate(view.hub?.language, key) }
    required property var hub
    readonly property var player: hub?.backend
    readonly property var prefs: hub?.prefs
    property string category: hub?.tracks[0]?.category ?? Library.categories[0]
    readonly property var tracks: (hub?.tracks ?? []).filter(t => t.category === category)
    property string selected: ""
    readonly property string track: tracks.some(t => t.url === selected) ? selected : tracks[0]?.url ?? ""
    readonly property string shown: tracks.some(t => t.url === player?.current) ? player.current : track
    readonly property var libraryUrls: tracks.map(t => t.url)
    property bool configuring: false
    property string feedback: ""
    property bool importingPack: false
    property string importCategory: ""
    spacing: view.themeSpace.md
    onHubChanged: if (hub) hub.requested = true
    Component.onCompleted: if (hub) hub.requested = true

    function importTracks(urls, group) {
        const updated = Library.merge(hub.tracks, urls, group)
        const added = updated.length - hub.tracks.length
        hub.saveTracks(updated)
        feedback = added ? view.trLabel("Added %1 tracks.").arg(added) : view.trLabel("No new supported tracks.")
    }
    function removeTrack(url: string) {
        if (!hub) return
        if (player?.current === url) player.stop()
        if (selected === url) selected = ""
        hub.saveTracks((hub.tracks ?? []).filter(t => t.url !== url))
        feedback = ""
    }
    function title(url: string): string {
        return decodeURIComponent(String(url).split("/").pop() || "")
    }
    function displayTitle(url: string): string {
        return title(url).replace(/\.(opus|ogg|mp3|flac|wav)$/i, "")
    }
    component Action: Ui.Button { focusable: true }
    component Caption: Text {
        width: view.width
        textFormat: Text.PlainText
        wrapMode: Text.WrapAnywhere
        color: Commons.Color.foreground
        font.family: view.themeFont.family
        font.pixelSize: view.themeFont.body
    }
    Connections {
        target: view.player ?? null
        function onCurrentChanged() {
            if (view.tracks.some(t => t.url === view.player.current))
                view.selected = view.player.current
        }
    }
    FileDialog {
        id: files
        fileMode: FileDialog.OpenFiles
        nameFilters: [view.trLabel("Audio (*.opus *.ogg *.mp3 *.flac *.wav)"), view.trLabel("All files (*)")]
        onAccepted: view.importTracks(selectedFiles, view.category)
    }
    FolderDialog {
        id: directories
        onAccepted: {
            const url = Library.local(selectedFolder, true)
            if (!url) return
            view.importCategory = view.category
            if (String(scan.folder) === url && scan.status === FolderListModel.Ready) scan.collect()
            else scan.folder = url
        }
    }
    FolderListModel {
        id: scan
        folder: ""
        showDirs: false
        showDotAndDotDot: false
        function collect() {
            if (!view.importCategory) return
            const urls = []
            for (let i = 0; i < count; ++i) urls.push(get(i, "fileUrl"))
            const accepted = view.importingPack ? Library.packTracks(urls) : urls
            if (view.importingPack && !accepted.length)
                view.feedback = view.trLabel("Choose a pack folder containing LICENSE.md and supported tracks.")
            else view.importTracks(accepted, view.importCategory)
            view.importCategory = ""
        }
        onStatusChanged: if (status === FolderListModel.Ready) collect()
    }

    // Backend / output warning banner
    Ui.BorderSurface {
        visible: !view.player || !view.player.hasOutput || !!view.player.error
        width: parent.width
        implicitHeight: warnText.implicitHeight + Commons.Style.space(12)
        radius: Commons.Style.cornerRadius
        color: Qt.alpha(Commons.Color.urgent, 0.12)
        borderSpec: Commons.Border.flat(Qt.alpha(Commons.Color.urgent, 0.35), 1)
        Text {
            id: warnText
            anchors.centerIn: parent
            width: parent.width - Commons.Style.space(16)
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            color: Commons.Color.foreground
            font.family: view.themeFont.family
            font.pixelSize: view.themeFont.bodySmall
            text: view.hub?.unavailable ? view.trLabel("Qt Multimedia is unavailable.") :
                  !view.player ? view.trLabel("Loading audio…") : view.player.error || view.trLabel("No audio output is available.")
        }
    }

    // Mode switcher row
    Row {
        width: parent.width
        spacing: view.themeSpace.sm
        Ui.Dropdown {
            visible: !view.configuring
            width: parent.width - settingsToggle.width - parent.spacing
            label: view.trLabel("Library")
            value: view.category
            options: Library.categories.map(k => ({value: k, label: view.trLabel(k)}))
            onChanged: value => { view.category = value; view.feedback = "" }
        }
        Ui.PanelSectionHeader {
            visible: view.configuring
            width: parent.width - settingsToggle.width - parent.spacing
            anchors.verticalCenter: parent.verticalCenter
            text: view.trLabel("Audio settings")
            foreground: Commons.Color.foreground
            fontFamily: view.themeFont.family
        }
        Action {
            id: settingsToggle
            anchors.bottom: parent.bottom
            bordered: true
            iconText: view.configuring ? "♫" : "⚙"
            tooltipText: view.configuring ? view.trLabel("Player") : view.trLabel("Audio settings")
            Accessible.name: tooltipText
            onClicked: view.configuring = !view.configuring
        }
    }

    // Player View
    Column {
        visible: !view.configuring
        width: parent.width
        spacing: view.themeSpace.md

        // Empty state card
        Ui.BorderSurface {
            visible: view.tracks.length === 0
            width: parent.width
            implicitHeight: emptyCol.implicitHeight + Commons.Style.space(22)
            radius: Commons.Style.cornerRadius
            color: Qt.alpha(Commons.Color.foreground, 0.04)
            borderSpec: Commons.Border.flat(Qt.alpha(Commons.Color.foreground, 0.14), 1)
            Column {
                id: emptyCol
                anchors.centerIn: parent
                width: parent.width - Commons.Style.space(24)
                spacing: view.themeSpace.xs
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "󰝚"
                    textFormat: Text.PlainText
                    color: Qt.darker(Commons.Color.foreground, 1.5)
                    font.family: view.themeFont.family
                    font.pixelSize: view.themeFont.display
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: view.trLabel("No tracks in this library.")
                    textFormat: Text.PlainText
                    color: Commons.Color.foreground
                    font.family: view.themeFont.family
                    font.pixelSize: view.themeFont.body
                    font.bold: true
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: view.trLabel("Add files or a folder to start listening.")
                    textFormat: Text.PlainText
                    color: Qt.darker(Commons.Color.foreground, 1.45)
                    font.family: view.themeFont.family
                    font.pixelSize: view.themeFont.caption
                }
            }
        }

        // Now playing / selected card
        Ui.BorderSurface {
            visible: view.shown !== ""
            width: parent.width
            implicitHeight: nowCol.implicitHeight + Commons.Style.space(16)
            radius: Commons.Style.cornerRadius
            color: Qt.alpha(Commons.Color.accent, 0.10)
            borderSpec: Commons.Border.flat(Qt.alpha(Commons.Color.accent, 0.28), 1)

            Column {
                id: nowCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Commons.Style.space(12)
                anchors.rightMargin: Commons.Style.space(12)
                spacing: Commons.Style.space(3)

                Row {
                    width: parent.width
                    spacing: view.themeSpace.sm
                    Text {
                        width: parent.width - (sleepBadge.visible ? sleepBadge.width + parent.spacing : 0)
                        anchors.verticalCenter: parent.verticalCenter
                        text: view.trLabel(view.player?.playing ? "Now playing" : view.player?.paused ? "Paused" : "Selected").toUpperCase()
                        textFormat: Text.PlainText
                        color: Commons.Color.accent
                        font.family: view.themeFont.family
                        font.pixelSize: view.themeFont.caption
                        font.bold: true
                        font.letterSpacing: 0.9
                    }
                    Text {
                        id: sleepBadge
                        visible: !!view.player?.sleepActive
                        anchors.verticalCenter: parent.verticalCenter
                        text: "◷ " + (view.player?.sleepClock ?? "")
                        textFormat: Text.PlainText
                        color: Qt.darker(Commons.Color.foreground, 1.35)
                        font.family: view.themeFont.family
                        font.pixelSize: view.themeFont.caption
                        font.bold: true
                    }
                }
                Text {
                    width: parent.width
                    text: "♫  " + view.displayTitle(view.shown)
                    textFormat: Text.PlainText
                    elide: Text.ElideMiddle
                    color: Commons.Color.foreground
                    font.family: view.themeFont.family
                    font.pixelSize: view.themeFont.subtitle
                    font.bold: true
                }
            }
        }

        // Transport bar
        Item {
            visible: view.tracks.length > 0
            width: parent.width
            height: transport.implicitHeight
            Row {
                id: transport
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: view.themeSpace.sm
                // Glyphs stay in playback order in every language.
                LayoutMirroring.enabled: false
                LayoutMirroring.childrenInherit: true
                Action { iconText: "󰒮"; tooltipText: view.trLabel("Previous"); Accessible.name: tooltipText; bordered: true; enabled: !!view.player?.current; opacity: enabled ? 1 : 0.4; onClicked: view.player.step(-1) }
                Action {
                    readonly property bool same: !!view.track && view.track === view.player?.current
                    readonly property string actionLabel: same && view.player.playing ? view.trLabel("Pause") : same && view.player.paused ? view.trLabel("Resume") : view.trLabel("Play")
                    iconText: same && view.player.playing ? "󰏤" : "󰐊"
                    tooltipText: actionLabel
                    Accessible.name: actionLabel
                    bordered: true
                    active: same && !!view.player?.playing
                    accent: Commons.Color.accent
                    foreground: same && !!view.player?.playing ? Commons.Color.accent : Commons.Color.foreground
                    enabled: !!view.track && !!view.player?.hasOutput
                    opacity: enabled ? 1 : 0.4
                    onClicked: {
                        if (same && view.player.playing) view.player.fade(0, "pause")
                        else if (same && view.player.paused) view.player.resume()
                        else view.player.playList(view.libraryUrls, view.track)
                    }
                }
                Action { iconText: "󰒭"; tooltipText: view.trLabel("Next"); Accessible.name: tooltipText; bordered: true; enabled: !!view.player?.current; opacity: enabled ? 1 : 0.4; onClicked: view.player.step(1) }
                Action { iconText: "󰓛"; tooltipText: view.trLabel("Stop"); Accessible.name: tooltipText; bordered: true; enabled: !!view.player?.current; opacity: enabled ? 1 : 0.4; onClicked: view.player.stop() }
                Action {
                    iconText: "󰑖"
                    tooltipText: view.trLabel("Repeat track")
                    Accessible.name: tooltipText
                    bordered: true
                    selected: !!view.prefs?.repeatTrack
                    enabled: !!view.prefs
                    opacity: enabled ? 1 : 0.4
                    onClicked: view.prefs.repeatTrack = !view.prefs.repeatTrack
                }
            }
        }

        // Inline Music Volume Slider
        Column {
            visible: view.tracks.length > 0
            width: parent.width
            spacing: view.themeSpace.xxs
            enabled: !!view.prefs
            Item {
                width: parent.width
                implicitHeight: Math.max(volHeader.implicitHeight, volPct.implicitHeight)
                Ui.PanelSectionHeader {
                    id: volHeader
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: view.trLabel("Music volume (%)")
                    foreground: Commons.Color.foreground
                    fontFamily: view.themeFont.family
                }
                Text {
                    id: volPct
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: (view.prefs?.volume ?? 45) + "%"
                    textFormat: Text.PlainText
                    color: Qt.darker(Commons.Color.foreground, 1.35)
                    font.family: view.themeFont.family
                    font.pixelSize: view.themeFont.caption
                    font.bold: true
                }
            }
            Ui.PanelSlider {
                width: parent.width
                minimum: 0
                maximum: 100
                step: 5
                integer: true
                value: view.prefs?.volume ?? 45
                trackColor: Qt.alpha(Commons.Color.foreground, 0.18)
                fillColor: Commons.Color.accent
                knobColor: Commons.Color.foreground
                tickColor: Commons.Color.background
                onMoved: v => { if (view.prefs) view.prefs.volume = Math.round(v) }
            }
        }

        Ui.Dropdown {
            visible: view.tracks.length > 0 || !!view.player?.sleepActive
            width: parent.width
            label: view.trLabel("Sleep timer") + (view.player?.sleepActive ? " · " + view.player.sleepClock : "")
            enabled: !!view.player
            options: [0, 5, 15, 30, 60].map(n => ({value: String(n), label: n ? view.trLabel("%1 min").arg(n) : view.trLabel("Off")}))
            value: String(view.player?.sleepActive ? view.player.remainingMinutes : 0)
            onChanged: value => view.player.setSleep(Number(value))
        }

        Ui.PanelSectionHeader {
            visible: view.tracks.length > 0
            text: view.trLabel("Tracks")
            foreground: Commons.Color.foreground
            fontFamily: view.themeFont.family
        }

        ListView {
            width: parent.width
            visible: count > 0
            height: Math.min(contentHeight, Commons.Style.space(150))
            spacing: view.themeSpace.xs
            clip: true
            model: view.libraryUrls
            delegate: Ui.BorderSurface {
                id: trackRow
                required property string modelData
                readonly property bool isActive: modelData === view.shown
                readonly property bool isPlayingHere: modelData === view.player?.current && !!view.player?.playing
                readonly property bool _hot: rowMouse.containsMouse

                width: ListView.view.width
                implicitHeight: Commons.Style.space(32)
                radius: Commons.Style.cornerRadius
                color: isActive ? Commons.Style.selectedFillFor(Commons.Color.foreground, Commons.Color.accent)
                    : (_hot ? Commons.Style.hoverFillFor(Commons.Color.foreground, Commons.Color.accent) : "transparent")
                borderSpec: isActive ? Commons.Border.controlSpec("selected", Commons.Color.foreground, Commons.Color.accent)
                    : (_hot ? Commons.Border.controlSpec("hover-cursor", Commons.Color.foreground, Commons.Color.accent) : Commons.Border.none())

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    anchors.rightMargin: removeBtn.width + view.themeSpace.sm
                    hoverEnabled: true
                    enabled: !!view.player?.hasOutput
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        view.selected = trackRow.modelData
                        view.player.playList(view.libraryUrls, trackRow.modelData)
                    }
                }

                Row {
                    anchors.left: parent.left
                    anchors.right: removeBtn.left
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Commons.Style.space(8)
                    anchors.rightMargin: Commons.Style.space(6)
                    spacing: view.themeSpace.sm
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: trackRow.isPlayingHere ? "♫" : (trackRow.isActive ? "▶" : "•")
                        textFormat: Text.PlainText
                        color: trackRow.isActive ? Commons.Color.accent : Qt.darker(Commons.Color.foreground, 1.5)
                        font.family: view.themeFont.family
                        font.pixelSize: view.themeFont.bodySmall
                    }
                    Text {
                        width: parent.width - Commons.Style.space(16)
                        anchors.verticalCenter: parent.verticalCenter
                        text: view.displayTitle(trackRow.modelData)
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: trackRow.isActive ? Commons.Color.foreground : Commons.Color.foreground
                        font.family: view.themeFont.family
                        font.pixelSize: view.themeFont.body
                        font.bold: trackRow.isActive
                    }
                }

                Ui.PanelActionButton {
                    id: removeBtn
                    anchors.right: parent.right
                    anchors.rightMargin: Commons.Style.space(4)
                    anchors.verticalCenter: parent.verticalCenter
                    iconText: "✕"
                    fontSize: view.themeFont.iconSmall
                    hoverColor: Commons.Color.urgent
                    tooltipText: view.trLabel("Remove track")
                    Accessible.name: tooltipText
                    opacity: trackRow._hot || trackRow.isActive ? 0.9 : 0.45
                    onClicked: view.removeTrack(trackRow.modelData)
                }
            }
        }

        Ui.PanelSeparator {
            width: parent.width
            foreground: Commons.Color.foreground
        }

        Row {
            width: parent.width
            spacing: view.themeSpace.sm
            Action {
                width: (parent.width - parent.spacing) / 2
                iconText: "󰈔"
                text: view.trLabel("Add files")
                bordered: true
                enabled: !!view.hub
                onClicked: files.open()
            }
            Action {
                width: (parent.width - parent.spacing) / 2
                iconText: "󰉋"
                text: view.trLabel("Add folder")
                bordered: true
                enabled: !!view.hub
                onClicked: { view.importingPack = false; directories.open() }
            }
        }
        Action {
            width: parent.width
            iconText: "󰏗"
            text: view.trLabel("Import sound pack")
            leftAlign: true
            bordered: true
            enabled: !!view.hub
            onClicked: { view.importingPack = true; directories.open() }
        }
        Caption {
            visible: view.feedback !== ""
            text: view.feedback
            color: Qt.darker(Commons.Color.foreground, 1.3)
            font.pixelSize: view.themeFont.bodySmall
        }
    }

    // Audio Settings View
    Column {
        visible: view.configuring
        width: parent.width
        spacing: view.themeSpace.md
        enabled: !!view.prefs

        Column {
            width: parent.width
            spacing: view.themeSpace.xxs
            Item {
                width: parent.width
                implicitHeight: Math.max(sVolHdr.implicitHeight, sVolVal.implicitHeight)
                Ui.PanelSectionHeader {
                    id: sVolHdr
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: view.trLabel("Music volume (%)")
                    foreground: Commons.Color.foreground
                    fontFamily: view.themeFont.family
                }
                Text {
                    id: sVolVal
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: (view.prefs?.volume ?? 45) + "%"
                    textFormat: Text.PlainText
                    color: Qt.darker(Commons.Color.foreground, 1.35)
                    font.family: view.themeFont.family
                    font.pixelSize: view.themeFont.caption
                    font.bold: true
                }
            }
            Ui.PanelSlider {
                width: parent.width
                minimum: 0
                maximum: 100
                step: 5
                integer: true
                value: view.prefs?.volume ?? 45
                trackColor: Qt.alpha(Commons.Color.foreground, 0.18)
                fillColor: Commons.Color.accent
                knobColor: Commons.Color.foreground
                tickColor: Commons.Color.background
                onMoved: v => { if (view.prefs) view.prefs.volume = Math.round(v) }
            }
        }

        Ui.Toggle {
            width: parent.width
            label: view.trLabel("Breathing cues")
            description: view.trLabel(checked ? "Enabled" : "Off")
            checked: !!view.prefs?.cues
            onClicked: view.prefs.cues = !checked
        }

        Column {
            width: parent.width
            spacing: view.themeSpace.xxs
            Item {
                width: parent.width
                implicitHeight: Math.max(sCueHdr.implicitHeight, sCueVal.implicitHeight)
                Ui.PanelSectionHeader {
                    id: sCueHdr
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: view.trLabel("Cue volume (%)")
                    foreground: Commons.Color.foreground
                    fontFamily: view.themeFont.family
                }
                Text {
                    id: sCueVal
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: (view.prefs?.cueVolume ?? 35) + "%"
                    textFormat: Text.PlainText
                    color: Qt.darker(Commons.Color.foreground, 1.35)
                    font.family: view.themeFont.family
                    font.pixelSize: view.themeFont.caption
                    font.bold: true
                }
            }
            Ui.PanelSlider {
                width: parent.width
                minimum: 0
                maximum: 100
                step: 5
                integer: true
                value: view.prefs?.cueVolume ?? 35
                trackColor: Qt.alpha(Commons.Color.foreground, 0.18)
                fillColor: Commons.Color.accent
                knobColor: Commons.Color.foreground
                tickColor: Commons.Color.background
                onMoved: v => { if (view.prefs) view.prefs.cueVolume = Math.round(v) }
            }
        }

        Column {
            width: parent.width
            spacing: view.themeSpace.xxs
            Item {
                width: parent.width
                implicitHeight: Math.max(sFadeHdr.implicitHeight, sFadeVal.implicitHeight)
                Ui.PanelSectionHeader {
                    id: sFadeHdr
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: view.trLabel("Fade (ms)")
                    foreground: Commons.Color.foreground
                    fontFamily: view.themeFont.family
                }
                Text {
                    id: sFadeVal
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: (view.prefs?.fadeMs ?? 800) + " ms"
                    textFormat: Text.PlainText
                    color: Qt.darker(Commons.Color.foreground, 1.35)
                    font.family: view.themeFont.family
                    font.pixelSize: view.themeFont.caption
                    font.bold: true
                }
            }
            Ui.PanelSlider {
                width: parent.width
                minimum: 0
                maximum: 5000
                step: 100
                integer: true
                value: view.prefs?.fadeMs ?? 800
                trackColor: Qt.alpha(Commons.Color.foreground, 0.18)
                fillColor: Commons.Color.accent
                knobColor: Commons.Color.foreground
                tickColor: Commons.Color.background
                onMoved: v => { if (view.prefs) view.prefs.fadeMs = Math.round(v) }
            }
        }
    }
}
