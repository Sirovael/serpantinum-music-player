import QtQuick
import qs.sdk

// What all desktop widgets share: they watch the player only while they are seen, and scale with their size
Widget {
    id: root

    // The shell sets this to the opacity of the widget, and then only the card fades
    property real surfaceOpacity: 1
    property bool card: true            // settings of each widget
    property bool controls: true

    readonly property var main: plugin ? plugin.main : null
    readonly property var look: main ? main.look : null
    readonly property bool live: visible && !previewMode && main !== null
    readonly property var song: main ? main.current : null
    readonly property bool playing: live && main.playing
    readonly property bool usable: live && !editing
    readonly property string title: song ? main.plain(song.title) : plugin.t("nothing_playing", "Nothing playing")
    readonly property string artist: song ? main.plain(song.artist) : plugin.t("nothing_playing_more", "Pick a song")
    property real plannedWidth: 400
    property real plannedHeight: 160
    readonly property real k: Math.max(0.5, Math.min(2.4, Math.min(width / plannedWidth, height / plannedHeight)))
    property real intro: 1
    property Component face: null
    property bool backdrop: true
    readonly property Item glassBackdropItem: surface.item ? surface.item.glassBackdropItem : null

    function u(value) { return value * k; }
    function openPlayer() { if (usable) main.openPopup(""); }

    property var _watched: null
    onLiveChanged: _update()
    Component.onCompleted: _update()
    Component.onDestruction: if (_watched) _watched.watchers--

    function _update() {
        const wanted = live ? main : null;
        if (wanted === _watched) return;
        if (_watched) _watched.watchers--;
        _watched = wanted;
        if (!wanted) return;
        wanted.watchers++;
        appear.restart();
    }

    NumberAnimation { id: appear; target: root; property: "intro"; from: 0; to: 1; duration: root.look ? root.look.ms(1100) : 0; easing.type: Easing.OutBack }

    Loader {
        id: surface
        anchors.fill: parent
        active: root.look !== null && root.card
        sourceComponent: Surface {
            plugin: root.plugin
            shown: root.visible
            strength: root.surfaceOpacity
            baseColor: root.look.toned(root.look.surface0, 0.12)

            Backdrop {
                anchors.fill: parent
                visible: root.backdrop
                radius: parent.radius
                plugin: root.plugin
                live: root.live
                intro: root.intro
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.look !== null
        sourceComponent: root.face
    }
}
