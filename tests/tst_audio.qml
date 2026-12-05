import QtQuick
import QtTest
import ".." as Zen
import "../AudioLibrary.js" as Library

TestCase {
    name: "Library"
    Zen.AudioHub { id: hub; exercising: false; phase: 0 }
    function test_lazy() { verify(!hub.backend); verify(!hub.unavailable) }
    Component {
        id: freshHub
        Zen.AudioHub { exercising: false; phase: 0 }
    }
    function test_persistence() {
        const tracks = [{url: "file:///test/music.ogg", category: "Forest"}]
        hub.saveTracks(tracks)
        const reopened = createTemporaryObject(freshHub, null)
        verify(reopened)
        compare(reopened.tracks, tracks)
    }
    function test_library() {
        const good = "file:///music/Calm%20water.flac"
        compare(Library.merge([], [good,good,"https://host/foo.mp3","file://host/a.wav","file:///tmp/%2e%2e/a.mp3","file:///x.m3u","file:///%2Fhost/a.wav"], "Ocean"), [{url: good, category: "Ocean"}])
        compare(Library.merge(null, ["file:///tmp/a.opus"], "unknown")[0].category, "Custom Library")
    }
}
