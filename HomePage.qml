import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.sdk
import "Icons.js" as Icons

// The first page: go on where you stopped, some numbers, and shelves of covers
Item {
    id: root

    property var plugin: null
    property var main: null
    property var host: null
    readonly property var look: main.look
    property bool live: true
    property real intro: 1

    readonly property var hero: main.current || main.byPath[main.lastPath] || main.recent[0] || main.songs[0] || null
    readonly property bool resumes: main.current !== null || (hero !== null && hero.path === main.lastPath)
    readonly property real rest: main.current === null && resumes ? main.lastPosition : 0

    readonly property string greeting: {
        const hour = new Date().getHours();
        return hour < 5 ? plugin.t("hello_night", "Still up?") : hour < 12 ? plugin.t("hello_morning", "Good morning") : hour < 18 ? plugin.t("hello_day", "Good afternoon") : plugin.t("hello_evening", "Good evening");
    }

    onLiveChanged: if (live) appear.restart()
    NumberAnimation { id: appear; target: root; property: "intro"; from: 0; to: 1; duration: root.look.ms(900); easing.type: Easing.OutBack; easing.overshoot: root.look.over(1) }
    function stage(order) { return Math.max(0, Math.min(1.1, intro * (1 + order * 0.3) - order * 0.3)); }

    Flickable {
        id: flick
        anchors.fill: parent
        visible: root.main.songs.length > 0
        contentHeight: column.height
        clip: true
        layer.enabled: contentHeight > height + 1
        layer.effect: Fade { view: flick; room: root.plugin.s(26) }
        boundsBehavior: Flickable.DragAndOvershootBounds

        Column {
            id: column
            width: flick.width
            spacing: root.plugin.s(12)

            Card {
                width: parent.width
                height: root.plugin.s(150)
                plugin: root.plugin
                baseColor: root.look.panel
                scale: 0.92 + 0.08 * root.stage(0)
                opacity: Math.min(1, root.stage(0) * 1.4)

                Backdrop {
                    anchors.fill: parent
                    radius: parent.radius
                    plugin: root.plugin
                    live: root.live
                }
                SoundLine {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: parent.height * 0.6
                    plugin: root.plugin
                    live: root.live
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: root.plugin.s(14)
                    spacing: root.plugin.s(16)

                    CookieCover {
                        Layout.preferredWidth: root.plugin.s(118)
                        Layout.preferredHeight: root.plugin.s(118)
                        plugin: root.plugin
                        source: root.main.coverOf(root.hero)
                        form: root.look.form(1)
                        tile: root.look.all.coverStyle === "tile"
                        turning: root.live && root.main.playing
                        turnTime: root.look.turnTime
                        spin: (1 - root.stage(0)) * -160
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: root.plugin.s(2)
                        PluginText {
                            text: root.main.playing ? root.plugin.t("now_playing", "Now playing") : root.greeting
                            color: root.look.accentText
                            font.pixelSize: root.look.f(12)
                            font.weight: Font.Bold
                        }
                        SlidingText {
                            Layout.fillWidth: true
                            look: root.look
                            text: root.hero ? root.main.plain(root.hero.title) : ""
                            live: root.live
                            way: root.main.way
                            color: root.look.text
                            font.family: root.plugin.theme.fontFamily
                            font.pixelSize: root.look.f(22)
                            font.weight: Font.Black
                        }
                        PluginText {
                            Layout.fillWidth: true
                            text: root.hero ? root.hero.artist : ""
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: root.look.sub
                            font.pixelSize: root.look.f(13)
                        }
                        Row {
                            Layout.topMargin: root.plugin.s(8)
                            spacing: root.plugin.s(8)
                            Chip {
                                plugin: root.plugin
                                on: true
                                size: root.plugin.s(34)
                                icon: root.main.playing ? Icons.pause : Icons.play
                                text: root.main.playing ? root.plugin.t("pause", "Pause") : root.resumes ? root.plugin.t("resume", "Go on") + (root.rest > 0 ? " · " + root.main.clock(root.rest) : "") : root.plugin.t("play", "Play")
                                onClicked: root.resumes ? root.main.toggle() : root.main.play([root.hero], 0)
                            }
                            Chip {
                                plugin: root.plugin
                                size: root.plugin.s(34)
                                icon: Icons.shuffle
                                text: root.plugin.t("shuffle_all", "Shuffle all")
                                onClicked: root.main.playMixed(root.main.songs)
                            }
                        }
                    }
                }
            }

            Row {
                id: numbers
                width: parent.width
                spacing: root.plugin.s(10)
                readonly property var items: [
                    { "icon": Icons.note, "value": String(root.main.songs.length), "text": root.plugin.t("tab_songs", "Songs"), "tab": 2 },
                    { "icon": Icons.playlist, "value": String(root.main.playlists.length), "text": root.plugin.t("tab_playlists", "Playlists"), "tab": 3 },
                    { "icon": Icons.heart, "value": String(root.main.loved.length), "text": root.plugin.t("loved", "Loved"), "tab": 2 },
                    { "icon": Icons.history, "value": root.main.daysText(root.main.listened), "text": root.plugin.t("listened", "Listened"), "tab": 4 }
                ]
                Repeater {
                    model: numbers.items.length
                    Card {
                        id: number
                        required property int index
                        readonly property var item: numbers.items[index]
                        width: (numbers.width - 3 * numbers.spacing) / 4
                        height: root.plugin.s(58)
                        plugin: root.plugin
                        baseColor: area.containsMouse ? root.look.surface1 : root.look.surface0
                        scale: Math.max(0, root.stage(1 + index * 0.6)) * (area.pressed ? 0.95 : 1)

                        Cookie {
                            id: badge
                            x: root.plugin.s(9)
                            anchors.verticalCenter: parent.verticalCenter
                            width: root.plugin.s(36)
                            height: width
                            color: Qt.alpha(root.look.accent, 0.26)
                            form: root.look.form(number.index)
                            rotation: area.containsMouse ? 120 : 0
                            Behavior on rotation { NumberAnimation { duration: root.look.ms(900); easing.type: Easing.OutBack } }
                        }
                        PluginIcon {
                            anchors.centerIn: badge
                            text: number.item.icon
                            color: root.look.accentText
                            font.pixelSize: root.look.f(17)
                        }
                        Column {
                            anchors.left: badge.right
                            anchors.leftMargin: root.plugin.s(8)
                            anchors.right: parent.right
                            anchors.rightMargin: root.plugin.s(6)
                            anchors.verticalCenter: parent.verticalCenter
                            PluginText {
                                width: parent.width
                                text: number.item.value
                                elide: Text.ElideRight
                                font.pixelSize: root.look.f(16)
                                font.weight: Font.Black
                            }
                            PluginText {
                                width: parent.width
                                text: number.item.text
                                elide: Text.ElideRight
                                color: root.look.sub
                                font.pixelSize: root.look.f(10.5)
                            }
                        }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (number.index === 2) root.host.wantLoved();
                                root.host.show(number.item.tab);
                            }
                        }
                    }
                }
            }

            component Shelf: Column {
                id: shelf
                property string title: ""
                property string icon: ""
                property var list: []
                width: column.width
                visible: list.length > 0
                spacing: root.plugin.s(4)

                RowLayout {
                    width: parent.width
                    spacing: root.plugin.s(7)
                    PluginIcon { text: shelf.icon; color: root.look.accentText; font.pixelSize: root.look.f(17) }
                    PluginText {
                        Layout.fillWidth: true
                        text: shelf.title
                        font.pixelSize: root.look.f(14.5)
                        font.weight: Font.Black
                    }
                    Chip {
                        plugin: root.plugin
                        size: root.plugin.s(26)
                        icon: Icons.play
                        text: root.plugin.t("play", "Play")
                        textSize: 10.5
                        onClicked: root.main.play(shelf.list, 0)
                    }
                }

                ListView {
                    id: line
                    property bool fresh: true
                    property int firstRow: 0
                    readonly property bool live: root.live
                    signal cascade()
                    onLiveChanged: if (live) {
                        fresh = true;
                        rested.restart();
                        cascade();
                    }
                    Timer { id: rested; interval: 700; running: true; onTriggered: line.fresh = false }
                    width: parent.width
                    height: root.plugin.s(112) + root.look.f(13) * 2.9
                    orientation: ListView.Horizontal
                    model: ScriptModel { values: shelf.list.slice(0, 14).map(song => song.path) }
                    clip: true
                    layer.enabled: contentWidth > width + 1
                    layer.effect: Fade { view: line; room: root.plugin.s(34) }
                    boundsBehavior: Flickable.DragAndOvershootBounds
                    delegate: CoverCard {
                        id: item
                        required property string modelData
                        required property int index
                        width: root.plugin.s(112)
                        height: line.height
                        plugin: root.plugin
                        song: root.main.byPath[modelData] || null
                        order: index
                        list: line
                        onClicked: current ? root.main.toggle() : root.main.play(shelf.list, index)
                        onMenuRequested: (x, y) => root.host.menu(song, item, x, y)
                    }

                    // The wheel moves the page, and the shelf only with Shift or at its own edge of the pointer
                    WheelHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        acceptedModifiers: Qt.ShiftModifier
                        onWheel: event => line.contentX = Math.max(0, Math.min(line.contentWidth - line.width, line.contentX - (event.angleDelta.y || event.angleDelta.x)))
                    }
                }
            }

            Shelf { title: root.plugin.t("shelf_recent", "Recently played"); icon: Icons.history; list: root.main.recent }
            Shelf { title: root.plugin.t("shelf_most", "Most played"); icon: Icons.fire; list: root.main.most }
            Shelf { title: root.plugin.t("loved", "Loved"); icon: Icons.heart; list: root.main.loved }
            Shelf { title: root.plugin.t("shelf_new", "New"); icon: Icons.fresh; list: root.main.songs }
        }
    }

    EmptyNote {
        anchors.centerIn: parent
        width: parent.width * 0.8
        visible: root.main.songs.length === 0
        plugin: root.plugin
        busy: root.main.reading
        icon: Icons.note
        title: busy ? root.plugin.t("reading", "Reading your songs") : root.plugin.t("songs_none", "No songs yet")
        more: busy ? "" : root.plugin.t("home_none_more", "Search for a song and download it. It shows up here.")
    }
}
