import QtQuick
import QtQuick.Layouts
import qs.sdk

// A small player in the shell's system panel, when that is turned on in the settings
PanelSection {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property var look: main ? main.look : null
    readonly property bool on: look !== null && look.all.inPanel === true && main.current !== null

    // The widget parts below ask for these
    readonly property var song: main ? main.current : null
    readonly property bool live: on && active
    readonly property bool usable: on
    readonly property bool playing: main !== null && main.playing
    readonly property string title: song ? main.plain(song.title) : ""
    readonly property string artist: song ? main.plain(song.artist) : ""
    function u(value) { return plugin.s(value); }

    spacing: 0

    property bool _counted: false
    onLiveChanged: count()
    Component.onCompleted: count()
    Component.onDestruction: if (_counted) main.watchers--
    function count() {
        if (live === _counted || !main) return;
        _counted = live;
        main.watchers += live ? 1 : -1;
    }

    Loader {
        Layout.fillWidth: true
        Layout.preferredHeight: active ? root.plugin.s(62) : 0
        active: root.on
        visible: active
        sourceComponent: RowLayout {
            spacing: root.plugin.s(10)
            CookieCover {
                Layout.preferredWidth: root.plugin.s(54)
                Layout.preferredHeight: root.plugin.s(54)
                plugin: root.plugin
                source: root.main.coverOf(root.song)
                form: root.look.form(0)
                tile: root.look.all.coverStyle === "tile"
                turning: root.live && root.playing
                turnTime: root.look.turnTime
                TapHandler { onTapped: root.main.openPopup("") }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                WidgetText { Layout.fillWidth: true; widget: root; size: root.plugin.s(13) }
                SeekBar { Layout.fillWidth: true; Layout.preferredHeight: root.plugin.s(18); plugin: root.plugin; live: root.live }
            }
            WidgetControls { widget: root; size: root.plugin.s(34) }
        }
    }
}
