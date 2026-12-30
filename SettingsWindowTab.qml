import QtQuick
import qs.sdk

// The player's own page in the Settings window
SettingsTab {
    id: root

    Loader {
        width: parent ? parent.width : 0
        active: root.plugin !== null && root.plugin.main !== null
        sourceComponent: OptionsView { plugin: root.plugin }
    }
}
