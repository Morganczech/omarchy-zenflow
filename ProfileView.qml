pragma ComponentBehavior: Bound
import QtQuick
import qs.Ui as Ui
import qs.Commons as Commons

Column {
    id: view
    readonly property var themeSpace: Commons.Style.spacing
    readonly property var themeFont: Commons.Style.font
    required property var host
    readonly property var profile: host.session?.profile
    property bool confirming: false
    spacing: view.themeSpace.md
    enabled: !!profile

    Ui.Dropdown {
        width: parent.width
        label: view.host.trLabel("Language")
        value: view.profile?.language ?? "en"
        options: [{value: "en", label: "English"}, {value: "cs", label: "Čeština"}]
        onChanged: value => view.profile.language = value
    }

    Ui.PanelSeparator {
        width: parent.width
        foreground: Commons.Color.foreground
    }

    Ui.PanelSectionHeader {
        text: view.host.trLabel("Statistics")
        foreground: Commons.Color.foreground
        fontFamily: view.host.themeFont.family
    }

    Ui.Toggle {
        width: parent.width
        label: view.host.trLabel("Save completed sessions")
        description: (view.profile?.history.length ?? 0) > 0
            ? view.host.trLabel("Recorded sessions: %1").arg(view.profile.history.length)
            : view.host.trLabel(checked ? "Enabled" : "Off")
        checked: !!view.profile?.recording
        onClicked: view.profile.recording = !checked
    }

    Flow {
        width: parent.width
        spacing: view.themeSpace.sm
        visible: (view.profile?.history.length ?? 0) > 0
        Ui.Button {
            focusable: true
            bordered: true
            foreground: view.confirming ? Commons.Color.urgent : Commons.Color.foreground
            accent: view.confirming ? Commons.Color.urgent : Commons.Color.accent
            text: view.host.trLabel(view.confirming ? "Confirm deletion" : "Clear history")
            onClicked: {
                if (view.confirming) view.profile.clearHistory()
                view.confirming = !view.confirming
            }
        }
        Ui.Button {
            visible: view.confirming
            focusable: true
            bordered: true
            text: view.host.trLabel("Cancel")
            onClicked: view.confirming = false
        }
    }
}
