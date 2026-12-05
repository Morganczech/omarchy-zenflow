import QtQuick
import QtTest
import "../Breathing.js" as Breathing
import ".." as Zen

Item {
    width: 100
    height: 100
    Zen.BreathVisual {
        id: visual
        anchors.fill: parent
        styleName: "Bloom"
        accent: "#fc5632"
        track: "#5680db"
        phases: [4, 4, 4, 4]
        phase: 0
        fraction: 0
    }
    SignalSpy { id: paints; target: visual; signalName: "painted" }
    TestCase {
        name: "Visuals"
        when: windowShown
        function rendered() {
            paints.clear()
            visual.requestPaint()
            tryVerify(() => paints.count > 0)
            waitForRendering(visual, 100)
            return grabImage(visual)
        }
        function test_frames_data() {
            return ["Circle", "Bloom", "Box", "Wave"].map(style => ({tag: style, style: style}))
        }
        function test_frames(row) {
            visual.styleName = row.style
            visual.phase = 0
            visual.fraction = 0
            const start = rendered()
            visual.fraction = 0.9
            const inhale = rendered()
            verify(!start.equals(inhale))
            wait(150)
            verify(inhale.equals(grabImage(visual)))
            compare(paints.count, 1)
        }
        function test_customBloom() {
            const pattern = {name: "Gruut", phases: [6, 6, 4, 4]}
            visual.styleName = "Bloom"
            visual.phases = pattern.phases
            for (const [ms, stage, remaining, size] of [
                [0, 0, 6, 0], [1500, 0, 5, 0.25], [6000, 1, 6, 1],
                [9000, 1, 3, 1], [12000, 2, 4, 1], [15000, 2, 1, 0.25],
                [16000, 3, 4, 0], [20000, 0, 6, 0]
            ]) {
                const pos = Breathing.position(pattern, ms)
                compare(pos.phase, stage)
                compare(pos.left, remaining)
                visual.phase = pos.phase
                visual.fraction = pos.fraction
                compare(visual.fullness, size)
            }
            visual.phase = 1
            visual.fraction = 0.25
            const hold = rendered()
            visual.fraction = 0.75
            verify(!hold.equals(rendered()))
        }
        function test_phaseTransitions() {
            visual.phases = [4, 0, 6, 0]
            visual.phase = 0
            visual.fraction = 1
            compare(visual.outlineProgress, 0.5)
            visual.phase = 2
            visual.fraction = 0
            compare(visual.outlineProgress, 0.5)
            compare(visual.fullness, 1)
            visual.fraction = 1
            compare(visual.outlineProgress, 1)
            compare(visual.fullness, 0)
            visual.phases = [4, 7, 8, 0]
            visual.phase = 1
            visual.fraction = 0.5
            compare(visual.fullness, 1)
            compare(visual.outlineProgress, 0.5)
        }
    }
}
