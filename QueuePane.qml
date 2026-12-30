import QtQuick
import QtQuick.Layouts
import qs.sdk
import "Icons.js" as Icons

// What plays next. Rows can be dragged by the grip at their right.
Item {
    id: root

    property var plugin: null
    readonly property var main: plugin.main
    readonly property var look: main.look
    property var host: null
    property bool live: true
    property var dragged: null      // the order while a row is being dragged
    readonly property var keys: (dragged || main.queue).filter(path => main.byPath[path])

    ColumnLayout {
        anchors.fill: parent
        spacing: root.plugin.s(8)

        RowLayout {
            Layout.fillWidth: true
            visible: root.keys.length > 0
            PluginText {
                Layout.fillWidth: true
                text: root.main.countText(root.keys.length) + " · " + root.main.clock(root.keys.reduce((sum, path) => sum + root.main.byPath[path].seconds, 0))
                color: root.look.sub
                font.pixelSize: root.look.f(12)
            }
            Chip {
                plugin: root.plugin
                visible: root.keys.length > 1
                size: root.plugin.s(28)
                icon: Icons.clear
                text: root.plugin.t("queue_clear", "Clear")
                onClicked: root.main.queueOnly()
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            SongList {
                id: list
                anchors.fill: parent
                anchors.rightMargin: root.plugin.s(10)
                plugin: root.plugin
                live: root.live
                keys: root.keys
                interactive: root.dragged === null

                // Opens at the song that plays
                onLiveChanged: if (live) Qt.callLater(() => positionViewAtIndex(Math.max(0, root.keys.indexOf(root.main.path) - 1), ListView.Beginning))

                delegate: SongRow {
                    id: row
                    required property string modelData
                    required property int index

                    width: ListView.view.width
                    z: grip.pressed ? 2 : 0
                    scale: grip.pressed ? 1.03 : 1
                    Behavior on scale { NumberAnimation { duration: root.look.ms(240); easing.type: Easing.OutBack } }
                    plugin: root.plugin
                    main: root.main
                    song: root.main.byPath[modelData] || null
                    order: index
                    heart: false
                    current: modelData === root.main.path
                    onClicked: current ? root.main.toggle() : root.main.queueGo(modelData)
                    onMenuRequested: (x, y) => root.host.menu(song, row, x, y)

                    TileButton {
                        plugin: root.plugin
                        present: row.hovered && !row.current && root.dragged === null
                        icon: Icons.close
                        baseColor: root.look.surface2
                        onClicked: root.main.queueTake(row.modelData)
                    }
                    PluginIcon {
                        text: Icons.grip
                        color: grip.pressed || grip.containsMouse ? root.look.accentText : root.look.sub
                        font.pixelSize: root.look.f(18)

                        MouseArea {
                            id: grip
                            anchors.fill: parent
                            anchors.margins: -root.plugin.s(7)
                            hoverEnabled: true
                            preventStealing: true
                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            onPressed: root.dragged = root.main.queue.slice()
                            onPositionChanged: mouse => {
                                if (!pressed || !root.dragged) return;
                                const y = mapToItem(list.contentItem, mouse.x, mouse.y).y;
                                const step = row.height + list.spacing;
                                const to = Math.max(0, Math.min(list.count - 1, Math.floor((y - list.originY) / step)));
                                const from = root.dragged.indexOf(row.modelData);
                                if (from < 0 || from === to) return;
                                const next = root.dragged.slice();
                                next.splice(to, 0, next.splice(from, 1)[0]);
                                root.dragged = next;
                            }
                            onReleased: {
                                const to = root.dragged ? root.dragged.indexOf(row.modelData) : -1;
                                if (to >= 0 && to !== root.main.queue.indexOf(row.modelData)) {
                                    root.main.queue = root.dragged;     // until the helper answers
                                    root.main.queuePut(row.modelData, to);
                                }
                                root.dragged = null;
                            }
                            onCanceled: root.dragged = null
                        }
                    }
                }
            }

            EmptyNote {
                anchors.centerIn: parent
                width: parent.width * 0.8
                visible: root.keys.length === 0
                plugin: root.plugin
                icon: Icons.queue
                title: root.plugin.t("queue_none", "The queue is empty")
                more: root.plugin.t("queue_none_more", "Play something, or right click a song to add it.")
            }
        }
    }
}
