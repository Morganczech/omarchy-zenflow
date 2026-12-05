pragma ComponentBehavior: Bound
import QtQuick
import qs.Ui as Ui
import qs.Commons as Commons

Column {
    id: view
    required property var host
    readonly property var profile: host.session?.profile
    property bool confirming: false
    spacing: Commons.Style.space(5)
    enabled: !!profile
    Ui.Dropdown {
        width: parent.width
        label: view.host.trLabel("Language")
        value: view.profile?.language ?? "en"
        options: [{value: "en", label: "English"}, {value: "cs", label: "Čeština"}]
        onChanged: value => view.profile.language = value
    }
    Ui.Toggle {
        width: parent.width
        label: view.host.trLabel("Save completed sessions")
        description: view.host.trLabel(checked ? "Enabled" : "Off")
        checked: !!view.profile?.recording
        onClicked: view.profile.recording = !checked
    }
    Flow {
        width: parent.width
        visible: (view.profile?.history.length ?? 0) > 0
        Ui.Button {
            focusable: true
            text: view.host.trLabel(view.confirming ? "Confirm deletion" : "Clear history")
            onClicked: {
                if (view.confirming) view.profile.clearHistory()
                view.confirming = !view.confirming
            }
        }
        Ui.Button {
            visible: view.confirming
            focusable: true
            text: view.host.trLabel("Cancel")
            onClicked: view.confirming = false
        }
    }
}
