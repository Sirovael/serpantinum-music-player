import QtQuick
import "Icons.js" as Icons

// The songs that come next. A click goes to one.
WidgetBase {
    id: root

    plannedWidth: 300
    plannedHeight: 300
    minWidth: 150
    minHeight: 100
    maxWidth: 900
    maxHeight: 1200
    minAspect: 0.25
    maxAspect: 4
    needs: []
    property bool heading: true
    property bool now: true
    property bool art: true
    property bool names: true
    property real rows: 100

    readonly property var coming: !main ? [] : main.queue.slice(Math.max(0, main.queue.indexOf(main.path) + (now ? 0 : 1)), 60 + Math.max(0, main.queue.indexOf(main.path)))

    face: Item {
        WidgetItems {
            anchors.fill: parent
            anchors.margins: root.u(root.card ? 10 : 0)
            widget: root
            covers: false
            art: root.art
            names: root.names
            size: root.rows
            heading: root.heading ? root.plugin.t("up_next", "Up next") : ""
            icon: Icons.queue
            empty: root.plugin.t(root.song ? "up_next_none" : "queue_none", root.song ? "Nothing comes after this song" : "The queue is empty")
            items: root.coming.map(path => root.main.byPath[path]).filter(song => song).map(song => ({
                "key": song.path, "title": song.title, "more": song.artist, "cover": root.main.coverOf(song), "on": song.path === root.main.path
            }))
            onPicked: index => items[index].on ? root.main.toggle() : root.main.queueGo(items[index].key)
        }
    }
}
