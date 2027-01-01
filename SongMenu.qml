import QtQuick
import qs.sdk
import "Icons.js" as Icons

// What a right click on a song opens. The items grow out of the pointer.
Item {
    id: root

    property var plugin: null
    readonly property var main: plugin.main
    readonly property var look: main.look
    property var song: null
    property var last: null
    property var more: []           // items of the list that opened it: { icon, text, run }
    property point at: Qt.point(0, 0)
    readonly property bool open: song !== null
    property real reveal: open ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: root.look.ms(root.open ? 380 : 140); easing.type: root.open ? Easing.OutBack : Easing.InCubic; easing.overshoot: root.look.over(1.1) } }
    signal pickRequested(var song)
    signal artistRequested(string artist)

    visible: reveal > 0.01

    function show(wanted, item, x, y, extra) {
        if (!wanted || !wanted.path) return;
        last = wanted;
        more = extra || [];
        at = item.mapToItem(root, x, y);
        song = wanted;
    }

    readonly property var items: {
        if (!last) return [];
        const own = main.byPath[last.path] || last;
        const others = own.artist !== "" && main.songs.some(song => song.path !== own.path && song.artist === own.artist);
        return [
            { "icon": Icons.playNext, "text": plugin.t("play_next", "Play next"), "run": () => main.queueNext(own) },
            { "icon": Icons.queue, "text": plugin.t("queue_add", "Add to queue"), "run": () => main.queueAdd(own) },
            { "icon": own.loved ? Icons.heart : Icons.heartOff, "text": own.loved ? plugin.t("unlove", "Remove from loved") : plugin.t("love", "Love"), "run": () => main.love(own) },
            { "icon": Icons.playlistAdd, "text": plugin.t("add_to_playlist", "Add to playlist"), "run": () => root.pickRequested(own) }
        ].concat(own.path.indexOf("jellyfin:") === 0 ? [] : [{ "icon": Icons.folder, "text": plugin.t("show_file", "Show in folder"), "run": () => main.show(own) }], others ? [{ "icon": Icons.artist, "text": plugin.t("more_by", "More by {artist}").replace("{artist}", own.artist), "run": () => root.artistRequested(own.artist) }] : [], more);
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: root.song = null
        onWheel: wheel => root.song = null
    }

    Surface {
        id: card
        plugin: root.plugin
        shown: root.visible
        // It covers other cards, so it is lighter than they are and can't be as see-through
        baseColor: root.look.surface1
        color: Qt.alpha(baseColor, Math.max(0.98, root.look.see))
        width: root.plugin.s(218)
        height: column.height + root.plugin.s(12)
        x: Math.max(0, Math.min(root.width - width, root.at.x))
        y: Math.max(0, Math.min(root.height - height, root.at.y))
        opacity: Math.min(1, root.reveal * 1.4)
        scale: 0.7 + 0.3 * root.reveal
        transformOrigin: Item.TopLeft

        Column {
            id: column
            x: root.plugin.s(6)
            y: root.plugin.s(6)
            width: parent.width - 2 * x

            Repeater {
                model: root.items
                Rectangle {
                    id: line
                    required property var modelData
                    required property int index
                    width: column.width
                    height: root.plugin.s(34)
                    radius: Math.max(0, root.look.radius - root.plugin.s(4))
                    color: Qt.alpha(root.look.accent, area.containsMouse ? 0.24 : 0)
                    Behavior on color { ColorAnimation { duration: root.look.ms(140) } }

                    PluginIcon {
                        id: glyph
                        x: root.plugin.s(10) + (area.containsMouse ? root.plugin.s(3) : 0)
                        Behavior on x { NumberAnimation { duration: root.look.ms(260); easing.type: Easing.OutBack } }
                        anchors.verticalCenter: parent.verticalCenter
                        text: line.modelData.icon
                        color: root.look.accentText
                        font.pixelSize: root.look.f(15)
                    }
                    PluginText {
                        anchors.left: glyph.right
                        anchors.leftMargin: root.plugin.s(10)
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: line.modelData.text
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.pixelSize: root.look.f(12.5)
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.song = null;
                            line.modelData.run();
                        }
                    }
                }
            }
        }
    }
}
