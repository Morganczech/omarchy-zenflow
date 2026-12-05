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
    function trLabel(key: string): string { return Strings.translate(view.hub?.language, key) }
    required property var hub
    readonly property var player: hub?.backend
    readonly property var prefs: hub?.prefs
    property string category: hub?.tracks[0]?.category ?? Library.categories[0]
    readonly property var tracks: (hub?.tracks ?? []).filter(t => t.category === category)
    property string selected: ""
    readonly property string track: tracks.some(t => t.url === selected) ? selected : tracks[0]?.url ?? ""
    readonly property var upcoming: player?.current
        ? player.queue.slice(player.index + 1) : tracks.map(t => t.url)
    property bool configuring: false
    property string feedback: ""
    property bool importingPack: false
    property string importCategory: ""
    spacing: Commons.Style.space(5)
    onHubChanged: if (hub) hub.requested = true
    Component.onCompleted: if (hub) hub.requested = true

    function importTracks(urls, group) {
        const updated = Library.merge(hub.tracks, urls, group)
        const added = updated.length - hub.tracks.length
        hub.saveTracks(updated)
        feedback = added ? view.trLabel("Added %1 tracks.").arg(added) : view.trLabel("No new supported tracks.")
    }
    function title(url) { return decodeURIComponent(String(url).split("/").pop()) }
    component Action: Ui.Button { focusable: true }
    component Caption: Text {
        width: view.width
        textFormat: Text.PlainText
        wrapMode: Text.WrapAnywhere
        color: Commons.Color.foreground
        font.family: Commons.Style.font.family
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
    Caption {
        visible: !view.player || !view.player.hasOutput || !!view.player.error
        text: view.hub?.unavailable ? view.trLabel("Qt Multimedia is unavailable.") :
              !view.player ? view.trLabel("Loading audio…") : view.player.error || view.trLabel("No audio output is available.")
    }
    Column {
        visible: !view.configuring
        width: parent.width
        spacing: view.spacing
        Ui.Dropdown {
            width: parent.width
            label: view.trLabel("Library")
            value: view.category
            options: Library.categories.map(k => ({value: k, label: view.trLabel(k)}))
            onChanged: value => { view.category = value; view.feedback = "" }
        }
        Ui.Dropdown {
            width: parent.width
            visible: view.tracks.length > 0
            label: view.trLabel("Track")
            value: view.track
            options: view.tracks.map(t => ({value: t.url, label: view.title(t.url)}))
            onChanged: value => view.selected = value
        }
        Rectangle {
            visible: !!view.player?.current && view.player.current !== view.track
            width: parent.width
            height: Commons.Style.space(52)
            radius: Commons.Style.space(8)
            color: Qt.alpha(Commons.Color.accent, 0.1)
            Caption {
                anchors.centerIn: parent
                width: parent.width - Commons.Style.space(16)
                wrapMode: Text.NoWrap
                maximumLineCount: 1
                elide: Text.ElideMiddle
                text: "♫  " + view.title(view.player?.current || view.track)
            }
        }
        Flow {
            width: parent.width
            Action { iconText: "󰒮"; tooltipText: view.trLabel("Previous"); Accessible.name: tooltipText; enabled: !!view.player?.current; onClicked: view.player.step(-1) }
            Action {
                readonly property bool same: !!view.track && view.track === view.player?.current
                iconText: same && view.player.playing ? "Ⅱ" : "▶"
                bordered: true
                text: same && view.player.playing ? view.trLabel("Pause") : same && view.player.paused ? view.trLabel("Resume") : view.trLabel("Play")
                enabled: !!view.track && !!view.player?.hasOutput
                onClicked: {
                    if (same && view.player.playing) view.player.fade(0, "pause")
                    else if (same && view.player.paused) view.player.resume()
                    else view.player.playList(view.tracks.map(t => t.url), view.track)
                }
            }
            Action { iconText: "󰒭"; tooltipText: view.trLabel("Next"); Accessible.name: tooltipText; enabled: !!view.player?.current; onClicked: view.player.step(1) }
            Action { iconText: "󰓛"; tooltipText: view.trLabel("Stop"); Accessible.name: tooltipText; enabled: !!view.player?.current; onClicked: view.player.stop() }
        }
        Action {
            iconText: "󰑖"; text: view.trLabel("Repeat track")
            selected: !!view.prefs?.repeatTrack
            enabled: !!view.prefs
            onClicked: view.prefs.repeatTrack = !view.prefs.repeatTrack
        }
        Ui.Dropdown {
            width: parent.width
            label: view.trLabel("Sleep timer") + (view.player?.sleepActive ? " · " + view.player.sleepClock : "")
            enabled: !!view.player
            options: [0, 5, 15, 30, 60].map(n => ({value: String(n), label: n ? view.trLabel("%1 min").arg(n) : view.trLabel("Off")}))
            value: String(view.player?.sleepActive ? view.player.remainingMinutes : 0)
            onChanged: value => view.player.setSleep(Number(value))
        }
        Caption {
            visible: view.upcoming.length > 0
            text: view.trLabel(view.player?.current ? "Up next" : "Tracks")
            font.bold: true
        }
        ListView {
            width: parent.width
            visible: count > 0
            height: Math.min(contentHeight, Commons.Style.space(140))
            clip: true
            model: view.upcoming
            delegate: Action {
                required property string modelData
                width: ListView.view.width
                text: view.title(modelData)
                leftAlign: true
                enabled: !!view.player?.hasOutput
                onClicked: {
                    const queue = view.player.current ? view.player.queue : view.upcoming
                    view.player.playList(queue, modelData)
                }
            }
        }
        Rectangle {
            visible: view.upcoming.length > 0
            width: parent.width
            height: 1
            color: Qt.alpha(Commons.Color.foreground, 0.24)
        }
        Flow {
            width: parent.width
            enabled: !!view.hub
            Action { iconText: "󰈔"; text: view.trLabel("Add files"); onClicked: files.open() }
            Action { iconText: "󰉋"; text: view.trLabel("Add folder"); onClicked: { view.importingPack = false; directories.open() } }
        }
        Action {
            iconText: "󰏗"; text: view.trLabel("Import sound pack")
            enabled: !!view.hub
            onClicked: { view.importingPack = true; directories.open() }
        }
        Caption { visible: view.feedback !== ""; text: view.feedback }
    }
    Column {
        visible: view.configuring
        spacing: view.spacing
        enabled: !!view.prefs
        Ui.NumberField { label: view.trLabel("Music volume (%)"); to: 100; value: view.prefs?.volume ?? 45; onModified: n => view.prefs.volume = n }
        Action { iconText: "󰕾"; text: view.trLabel("Breathing cues"); selected: !!view.prefs?.cues; onClicked: view.prefs.cues = !view.prefs.cues }
        Ui.NumberField { label: view.trLabel("Cue volume (%)"); to: 100; value: view.prefs?.cueVolume ?? 35; onModified: n => view.prefs.cueVolume = n }
        Ui.NumberField { label: view.trLabel("Fade (ms)"); to: 5000; stepSize: 100; value: view.prefs?.fadeMs ?? 800; onModified: n => view.prefs.fadeMs = n }
    }
    Action {
        iconText: view.configuring ? "♫" : "⚙"
        text: view.configuring ? view.trLabel("Player") : view.trLabel("Audio settings")
        onClicked: view.configuring = !view.configuring
    }
}
