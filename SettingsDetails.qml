import QtQuick
import QtQuick.Layouts
import qs.sdk

// The same options below the plugin in Settings > Plugins
SettingsPage {
    id: root

    Loader {
        Layout.fillWidth: true
        active: root.plugin !== null && root.plugin.main !== null
        sourceComponent: OptionsView { plugin: root.plugin }
    }
}
