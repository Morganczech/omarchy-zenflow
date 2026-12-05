pragma ComponentBehavior: Bound
import "Strings.js" as Strings
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons as Commons
import qs.Ui as Ui

// Quickshell selects the concrete Wayland PanelWindow at runtime.
// qmllint disable uncreatable-type
PanelWindow {
    // qmllint enable uncreatable-type
    id: surface
    function trLabel(key: string): string { return Strings.translate(surface.language, key) }
    required property var timer
    readonly property var themeFont: Commons.Style.font
    required property string language
    required property bool hideTime
    screen: timer.focusScreen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "gruut-zenflow-focus"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    color: Commons.Color.background
    Shortcut { sequence: "Escape"; onActivated: surface.timer.focusScreen = null }
    Column {
        anchors.centerIn: parent
        spacing: Commons.Style.space(16)
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: Commons.Color.foreground
            font.family: surface.themeFont.family
            font.pixelSize: Commons.Style.space(26)
            text: surface.timer.status === "done" ? surface.trLabel("Meditation complete") :
                  surface.timer.status === "paused" ? surface.trLabel("Paused") : surface.trLabel("Meditation")
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !surface.hideTime && surface.timer.status !== "done"
            color: Commons.Color.foreground
            font.pixelSize: Commons.Style.space(36)
            text: surface.timer.clock
        }
        Ui.Button {
            anchors.horizontalCenter: parent.horizontalCenter
            focusable: true
            text: surface.trLabel("Exit focus mode")
            onClicked: surface.timer.focusScreen = null
        }
    }
}
