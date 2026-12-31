import QtQuick
import "Icons.js" as Icons

// A shelf of songs: played last, played most, loved or new. A click plays the shelf from there.
WidgetBase {
    id: root

    plannedWidth: 440
    plannedHeight: 170
    minWidth: 100
    minHeight: 80
    maxWidth: 1900
    maxHeight: 1200
    minAspect: 0.2
    maxAspect: 14
    needs: []
    library: true
    property string from: "recent"      // or "most", "loved", "new"
    property string shape: "covers"     // or "list"
    property bool heading: true
    property bool names: true
    property real tiles: 100

    readonly property var songs: !main ? [] : (from === "most" ? main.most : from === "loved" ? main.loved : from === "new" ? main.songs : main.recent).slice(0, 40)
    readonly property string label: from === "most" ? plugin.t("shelf_most", "Most played") : from === "loved" ? plugin.t("loved", "Loved")
        : from === "new" ? plugin.t("shelf_new", "New") : plugin.t("shelf_recent", "Recently played")

    face: Item {
        WidgetItems {
            anchors.fill: parent
            anchors.margins: root.u(root.card ? 10 : 0)
            widget: root
            covers: root.shape !== "list"
            names: root.names
            size: root.tiles
            heading: root.heading ? root.label : ""
            icon: root.from === "loved" ? Icons.heart : Icons.note
            empty: root.plugin.t("shelf_none", "No songs here yet")
            items: root.songs.map(song => ({ "key": song.path, "title": song.title, "more": song.artist, "cover": root.main.coverOf(song), "on": song.path === root.main.path }))
            onPicked: index => items[index].on ? root.main.toggle() : root.main.play(root.songs, index)
        }
    }
}
