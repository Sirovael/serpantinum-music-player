import QtQuick
import "Icons.js" as Icons

// All playlists. A click plays one.
WidgetBase {
    id: root

    plannedWidth: 320
    plannedHeight: 240
    minWidth: 100
    minHeight: 80
    maxWidth: 1400
    maxHeight: 1200
    minAspect: 0.2
    maxAspect: 8
    needs: []
    library: true
    property string shape: "covers"     // or "list"
    property bool heading: false
    property bool names: true
    property bool mixed: false
    property real tiles: 100

    face: Item {
        WidgetItems {
            anchors.fill: parent
            anchors.margins: root.u(root.card ? 10 : 0)
            widget: root
            covers: root.shape !== "list"
            names: root.names
            size: root.tiles
            heading: root.heading ? root.plugin.t("tab_playlists", "Playlists") : ""
            icon: Icons.playlist
            empty: root.plugin.t("playlists_none", "No playlists yet")
            items: root.main.playlists.map(list => {
                const songs = root.main.songsOf(list);
                return { "key": list.id, "title": list.name, "more": root.main.countText(songs.length), "cover": root.main.faceOf(list), "on": root.main.playsNow(songs) };
            })
            onPicked: index => {
                const songs = root.main.songsOf(root.main.playlists.find(list => list.id === items[index].key));
                if (songs.length === 0) root.main.openTab("playlists");
                else if (items[index].on) root.main.toggle();
                else if (root.mixed) root.main.playMixed(songs);
                else root.main.play(songs, 0);
            }
        }
    }
}
