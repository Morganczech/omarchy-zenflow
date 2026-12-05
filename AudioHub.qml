import QtQuick
import QtCore
import "AudioLibrary.js" as Library

Item {
    id: hub
    property string language: "en"
    readonly property alias prefs: saved
    readonly property var tracks: Library.merge(readTracks(), [], "")
    function readTracks() {
        try {
            return saved.libraryJson ? JSON.parse(saved.libraryJson) : saved.tracks
        } catch (_) {
            return saved.tracks
        }
    }
    function saveTracks(tracks) {
        saved.libraryJson = JSON.stringify(tracks)
        saved.setValue("libraryJson", saved.libraryJson)
        saved.sync()
    }
    readonly property var backend: loader.item
    readonly property bool unavailable: loader.status === Loader.Error
    property bool requested: false
    required property bool exercising
    required property int phase
    onPhaseChanged: if (exercising && saved.cues && backend) backend.chime()
    onExercisingChanged: if (exercising && saved.cues && backend) backend.chime()

    Settings {
        id: saved
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/zenflow/audio.ini"
        property var tracks: []
        property string libraryJson: ""
        property int volume: 45
        property int cueVolume: 35
        property int meditationMinutes: 5
        property bool hideMeditationTime: false
        property bool meditationStartTone: false
        property bool meditationEndTone: false
        property bool cues: false
        property bool repeatTrack: false
        property int fadeMs: 800
    }
    Loader {
        id: loader
        active: hub.requested || saved.cues || saved.meditationStartTone || saved.meditationEndTone
        source: "AudioEngine.qml"
        onLoaded: {
            hub.backend.hub = hub
            if (hub.exercising && saved.cues) hub.backend.chime()
        }
    }
}
