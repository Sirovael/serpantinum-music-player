import QtQuick
import QtQuick.Layouts
import qs.sdk
import "Icons.js" as Icons

Item {
    id: root

    property var plugin: null
    property var main: null
    property bool live: true
    property var host: null
    readonly property var look: main.look
    property string only: ""        // "loved" shows just those
    readonly property string sort: look.all.songsSort
    readonly property bool back: look.all.songsBack === true
    readonly property var sorts: ["new", "title", "artist", "most", "recent", "long"]
    readonly property bool grid: look.all.songsView === "grid"

    readonly property var shownSongs: {
        const wanted = filter.text.trim().toLowerCase();
        const found = main.songs.filter(song => (only === "" || song.loved) && (wanted === "" || (song.title + " " + song.artist + " " + song.album).toLowerCase().indexOf(wanted) >= 0));
        const by = {
            "title": (a, b) => a.title.localeCompare(b.title), "artist": (a, b) => a.artist.localeCompare(b.artist) || a.title.localeCompare(b.title),
            "most": (a, b) => b.plays - a.plays, "recent": (a, b) => b.last - a.last, "long": (a, b) => b.seconds - a.seconds
        };
        if (by[sort]) found.sort(by[sort]);
        return back ? found.reverse() : found;
    }

    function takeFocus() { filter.forceInputFocus(); }
    function showArtist(artist) {
        only = "";
        filter.text = artist;
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: root.plugin.s(10)

        RowLayout {
            Layout.fillWidth: true
            spacing: root.plugin.s(8)

            PluginInput {
                id: filter
                Layout.fillWidth: true
                Layout.preferredHeight: root.plugin.s(40)
                baseColor: root.look.surface0
                bgOpacity: root.look.see
                fontPixelSize: root.look.f(13)
                horizontalPadding: root.plugin.s(12)
                leadingIcon: Icons.search
                placeholderText: root.plugin.t("filter_hint", "Find in your songs")
                showClearButton: true
                onTextEdited: value => text = value
                onAccepted: if (root.shownSongs.length > 0) root.main.play(root.shownSongs, 0)
            }

            WideButton {
                owner: root.plugin
                accent: true
                Layout.preferredHeight: root.plugin.s(40)
                visible: root.shownSongs.length > 0
                icon: Icons.shuffle
                text: root.plugin.t("shuffle_all", "Shuffle all")
                onClicked: root.main.playMixed(root.shownSongs)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.main.songs.length > 0
            spacing: root.plugin.s(6)

            Flow {
                Layout.fillWidth: true
                spacing: root.plugin.s(6)
                Repeater {
                    model: root.sorts
                    Chip {
                        required property string modelData
                        plugin: root.plugin
                        size: root.plugin.s(26)
                        textSize: 10.5
                        on: root.sort === modelData
                        icon: on ? (root.back ? Icons.up : Icons.down) : ""
                        text: root.plugin.t("sort_" + modelData)
                        onClicked: root.look.setAll(on ? { "songsBack": !root.back } : { "songsSort": modelData, "songsBack": false })
                    }
                }
            }
            Chip {
                plugin: root.plugin
                size: root.plugin.s(26)
                on: root.only === "loved"
                icon: on ? Icons.heart : Icons.heartOff
                onClicked: root.only = on ? "" : "loved"
            }
            Chip {
                plugin: root.plugin
                size: root.plugin.s(26)
                icon: root.grid ? Icons.list : Icons.grid
                onClicked: root.look.set("songsView", root.grid ? "list" : "grid")
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            SongList {
                anchors.fill: parent
                anchors.rightMargin: root.plugin.s(10)
                plugin: root.plugin
                visible: !root.grid
                live: root.live && !root.grid
                keys: root.grid ? [] : root.shownSongs.map(song => song.path)

                delegate: SongRow {
                    id: row
                    required property string modelData
                    required property int index

                    width: ListView.view.width
                    plugin: root.plugin
                    main: root.main
                    song: root.main.byPath[modelData] || null
                    order: index
                    current: modelData === root.main.path
                    warning: bin.hovered
                    note: warning ? root.plugin.t("hold_delete", "Hold to delete") : ""
                    onClicked: current ? root.main.toggle() : root.main.play(root.shownSongs, index)
                    onMenuRequested: (x, y) => root.host.menu(song, row, x, y)

                    TileButton {
                        plugin: root.plugin
                        present: row.hovered
                        icon: Icons.playlistAdd
                        baseColor: root.look.surface2
                        onClicked: root.host.pick(row.song)
                    }
                    HoldDelete {
                        id: bin
                        present: row.hovered && row.modelData.indexOf("jellyfin:") !== 0
                        plugin: root.plugin
                        baseColor: root.look.surface2
                        onTriggered: root.main.remove(row.modelData)
                    }
                }
            }

            SongGrid {
                anchors.fill: parent
                anchors.rightMargin: root.plugin.s(10)
                plugin: root.plugin
                visible: root.grid
                live: root.live && root.grid
                keys: root.grid ? root.shownSongs.map(song => song.path) : []

                delegate: CoverCard {
                    id: tile
                    required property string modelData
                    required property int index
                    width: GridView.view.cellWidth
                    height: GridView.view.cellHeight
                    plugin: root.plugin
                    song: root.main.byPath[modelData] || null
                    order: index
                    onClicked: current ? root.main.toggle() : root.main.play(root.shownSongs, index)
                    onMenuRequested: (x, y) => root.host.menu(song, tile, x, y)
                }
            }

            EmptyNote {
                anchors.centerIn: parent
                width: parent.width * 0.8
                visible: root.shownSongs.length === 0
                plugin: root.plugin
                busy: root.main.reading && root.main.songs.length === 0
                icon: Icons.note
                title: busy ? root.plugin.t("reading", "Reading your songs") : root.main.songs.length === 0 ? root.plugin.t("songs_none", "No songs yet") : root.plugin.t("songs_no_match", "No song matches")
                more: busy ? (root.main.readTotal > 0 ? root.plugin.t("reading_more", "{done} of {total}").replace("{done}", root.main.readDone).replace("{total}", root.main.readTotal) : "") : root.main.songs.length === 0 ? root.plugin.t("songs_none_more", "Songs you download show up here.") : ""
            }
        }
    }
}
