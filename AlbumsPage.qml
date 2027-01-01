import QtQuick
import QtQuick.Layouts
import qs.sdk
import "Icons.js" as Icons

// Every album, from Jellyfin and from the tags of local songs, and the opened one
Item {
    id: root

    property var plugin: null
    property var main: null
    property bool live: true
    property var host: null
    readonly property var look: main.look
    property string openKey: ""
    property string filter: ""
    property string waiting: ""     // the popup sets it for playlists; nothing to do here

    readonly property var albums: {
        const found = {};
        for (const song of main.songs) {
            if (!song.album) continue;
            const key = song.albumId || "local:" + song.album + "\n" + (song.albumArtist || song.path.slice(0, song.path.lastIndexOf("/")));
            if (!found[key]) found[key] = { "key": key, "name": song.album, "artist": song.albumArtist || song.artist, "songs": [] };
            found[key].songs.push(song);
        }
        for (const key in found) {
            const album = found[key];
            album.songs.sort((a, b) => a.disc - b.disc || a.track - b.track || a.title.localeCompare(b.title));
            // no single artist to name when the songs don't agree
            if (!album.songs[0].albumArtist && album.songs.some(song => song.artist !== album.artist)) album.artist = "";
        }
        return found;
    }
    readonly property var keys: {
        const wanted = filter.trim().toLowerCase();
        return Object.keys(albums)
            .filter(key => (albums[key].name + " " + albums[key].artist).toLowerCase().indexOf(wanted) >= 0)
            .sort((a, b) => albums[a].artist.localeCompare(albums[b].artist) || albums[a].name.localeCompare(albums[b].name));
    }
    readonly property var opened: albums[openKey] || null

    function goBack() {
        if (openKey === "") return false;
        openKey = "";
        return true;
    }
    function coverSong(album) { return album ? album.songs.find(song => song.cover) || album.songs[0] : null; }

    clip: true

    ColumnLayout {
        anchors.fill: parent
        visible: root.opened === null
        spacing: root.plugin.s(10)

        PluginInput {
            Layout.fillWidth: true
            Layout.preferredHeight: root.plugin.s(40)
            baseColor: root.look.surface0
            bgOpacity: root.look.see
            fontPixelSize: root.look.f(13)
            horizontalPadding: root.plugin.s(12)
            leadingIcon: Icons.search
            placeholderText: root.plugin.t("album_search", "Search an album or an artist")
            showClearButton: true
            onTextEdited: value => root.filter = value
            onCleared: root.filter = ""
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            SongGrid {
                anchors.fill: parent
                anchors.rightMargin: root.plugin.s(10)
                plugin: root.plugin
                live: root.live && root.opened === null
                keys: root.keys

                delegate: Rise {
                    id: tile
                    required property string modelData
                    required property int index
                    readonly property var album: root.albums[modelData] || null

                    width: GridView.view.cellWidth
                    height: GridView.view.cellHeight
                    plugin: root.plugin
                    order: index

                    content: [
                        Item {
                            anchors.fill: parent
                            anchors.margins: root.plugin.s(5)

                            CookieCover {
                                id: art
                                width: parent.width
                                height: width
                                plugin: root.plugin
                                source: root.main.coverOf(root.coverSong(tile.album))
                                tile: true
                                turning: false
                                scale: area.pressed ? 0.92 : area.containsMouse ? 1.04 : 1
                                Behavior on scale { NumberAnimation { duration: root.look.ms(300); easing.type: Easing.OutBack } }
                            }
                            PluginText {
                                id: name
                                anchors.top: art.bottom
                                anchors.topMargin: root.plugin.s(5)
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: tile.album ? tile.album.name : ""
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.pixelSize: root.look.f(12)
                                font.weight: Font.Bold
                            }
                            PluginText {
                                anchors.top: name.bottom
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: tile.album ? tile.album.artist : ""
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: root.look.sub
                                font.pixelSize: root.look.f(10.5)
                            }
                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openKey = tile.modelData
                            }
                        }
                    ]
                }
            }
            EmptyNote {
                anchors.centerIn: parent
                width: parent.width * 0.8
                visible: root.keys.length === 0
                plugin: root.plugin
                icon: Icons.note
                title: root.plugin.t("albums_none", "No albums")
                more: root.plugin.t("albums_none_more", "Connect Jellyfin in the settings, or add songs with album tags.")
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        visible: root.opened !== null
        spacing: root.plugin.s(10)

        RowLayout {
            Layout.fillWidth: true
            spacing: root.plugin.s(14)

            CookieCover {
                Layout.preferredWidth: root.plugin.s(84)
                Layout.preferredHeight: root.plugin.s(84)
                plugin: root.plugin
                source: root.main.coverOf(root.coverSong(root.opened))
                tile: true
                turning: false
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: root.plugin.s(4)
                PluginText {
                    Layout.fillWidth: true
                    text: root.opened ? root.opened.name : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.pixelSize: root.look.f(17)
                    font.weight: Font.Black
                }
                PluginText {
                    Layout.fillWidth: true
                    text: root.opened ? [root.opened.artist, root.main.countText(root.opened.songs.length)].filter(part => part).join(" · ") : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.look.sub
                    font.pixelSize: root.look.f(12)
                }
                RowLayout {
                    spacing: root.plugin.s(8)
                    TileButton {
                        plugin: root.plugin
                        size: Math.round(root.plugin.s(40))
                        icon: Icons.back
                        baseColor: root.look.surface0
                        onClicked: root.goBack()
                    }
                    WideButton {
                        owner: root.plugin
                        accent: true
                        icon: Icons.play
                        text: root.plugin.t("play", "Play")
                        onClicked: root.main.play(root.opened.songs, 0)
                    }
                    WideButton {
                        owner: root.plugin
                        icon: Icons.shuffle
                        text: root.plugin.t("shuffle", "Shuffle")
                        onClicked: root.main.playMixed(root.opened.songs)
                    }
                }
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            SongList {
                anchors.fill: parent
                anchors.rightMargin: root.plugin.s(10)
                plugin: root.plugin
                live: root.live && root.opened !== null
                keys: root.opened ? root.opened.songs.map(song => song.path) : []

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
                    onClicked: current ? root.main.toggle() : root.main.play(root.opened.songs, index)
                    onMenuRequested: (x, y) => root.host.menu(song, row, x, y)
                }
            }
        }
    }
}
