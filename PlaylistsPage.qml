import QtQuick
import QtQuick.Layouts
import qs.sdk
import "Icons.js" as Icons

// All playlists, and the opened one, which slides in from the side
Item {
    id: root

    property var plugin: null
    property var main: null
    property bool live: true
    property var host: null
    readonly property var look: main.look
    property string openId: ""
    property bool adding: false
    property bool lacking: false    // shows the songs of the file that are still missing
    property var dragged: null      // the order while a song is being dragged
    property string waiting: ""     // a playlist is being made: "open" it, or open it and "add" songs

    readonly property var opened: main.playlists.find(p => p.id === openId) || null
    readonly property var openedSongs: main.songsOf(opened)
    readonly property var missing: opened && opened.missing ? opened.missing : []
    readonly property bool importing: main.imports[openId] !== undefined
    onMissingChanged: if (missing.length === 0) lacking = false
    // The opened playlist says itself what is missing, so the strip above needn't
    readonly property bool told: live && main.importEnd !== null && main.importEnd.id === openId && main.importEnd.problem === ""
    onToldChanged: if (told) Qt.callLater(() => { if (root.told) root.main.importEnd = null; })
    property real slide: opened ? 1 : 0
    Behavior on slide { NumberAnimation { duration: root.look.ms(520); easing.type: Easing.OutBack; easing.overshoot: root.look.over(0.7) } }

    // `opened` is a new object after every change to a playlist, so only a new id counts as opening one
    readonly property string openedName: opened ? opened.name : ""
    onOpenedNameChanged: if (openedName !== "") title.text = openedName
    onOpenIdChanged: {
        adding = lacking = false;
        const now = main.playlists.find(p => p.id === openId);
        if (now) title.text = now.name;
    }
    Connections {
        target: root.main
        function onImported(id) {
            root.waiting = "";
            root.openId = id;
        }
        function onPlaylistsChanged() {
            if (root.waiting === "" || root.main.playlists.length === 0) return;
            const add = root.waiting === "add";
            root.waiting = "";
            root.openId = root.main.playlists[root.main.playlists.length - 1].id;
            root.adding = add;
        }
    }
    onAddingChanged: {
        if (adding) lacking = false;
        if (opened) songList.open();
    }

    function goBack() {
        if (adding) adding = false;
        else if (lacking) lacking = false;
        else if (openId !== "") openId = "";
        else return false;
        return true;
    }

    // The chosen picture, or up to three covers for the fan on the card
    function covers(playlist) {
        if (playlist && playlist.cover) return [main.coverOf(playlist)];
        const found = main.songsOf(playlist).filter(song => song.cover).slice(0, 3).map(song => main.coverOf(song));
        return found.length > 0 ? found : [""];
    }

    function create() {
        if (newName.text.trim() === "") {
            newName.triggerShake();
            newName.forceInputFocus();
            return;
        }
        waiting = main.songs.length > 0 ? "add" : "open";
        main.newPlaylist(newName.text);
        newName.clear();
    }

    clip: true

    ColumnLayout {
        width: parent.width
        height: parent.height
        x: -root.slide * root.width * 0.35
        scale: 1 - 0.1 * root.slide
        opacity: Math.max(0, 1 - root.slide)
        visible: opacity > 0.01
        enabled: !root.opened
        spacing: root.plugin.s(10)

        RowLayout {
            Layout.fillWidth: true
            spacing: root.plugin.s(8)

            PluginInput {
                id: newName
                Layout.fillWidth: true
                Layout.preferredHeight: root.plugin.s(40)
                baseColor: root.look.surface0
                bgOpacity: root.look.see
                fontPixelSize: root.look.f(13)
                horizontalPadding: root.plugin.s(12)
                leadingIcon: Icons.playlist
                placeholderText: root.plugin.t("playlist_name", "Name of the playlist")
                maximumLength: 80
                onTextEdited: value => text = value
                onAccepted: root.create()
            }
            WideButton {
                owner: root.plugin
                accent: true
                Layout.preferredHeight: root.plugin.s(40)
                icon: Icons.add
                text: root.plugin.t("new_playlist", "New playlist")
                onClicked: root.create()
            }
            WideButton {
                owner: root.plugin
                Layout.preferredHeight: root.plugin.s(40)
                icon: Icons.importFile
                text: root.plugin.t("import", "Import")
                onClicked: root.host.chooseList()
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            SongList {
                anchors.fill: parent
                anchors.rightMargin: root.plugin.s(10)
                plugin: root.plugin
                live: root.live && root.opened === null
                keys: root.main.playlists.map(p => p.id)

                delegate: Rise {
                    id: card
                    required property string modelData
                    required property int index
                    readonly property var playlist: root.main.playlists.find(p => p.id === modelData) || null
                    readonly property var songs: root.main.songsOf(playlist)
                    readonly property var pictures: root.covers(playlist)
                    readonly property bool playsNow: root.main.playsNow(songs)

                    width: ListView.view.width
                    implicitHeight: Math.round(root.plugin.s(80) * root.look.rowScale)
                    plugin: root.plugin
                    order: index

                    Card {
                        anchors.fill: parent
                        plugin: root.plugin
                        baseColor: card.playsNow ? root.look.chosen : over.hovered ? root.look.surface1 : root.look.surface0
                        tint: over.hovered ? 0.42 : 0.3
                        press: cardArea.pressed ? 1 : over.hovered ? 0.25 : 0
                        scale: cardArea.pressed ? 0.97 : 1
                        Behavior on scale { NumberAnimation { duration: root.look.ms(260); easing.type: Easing.OutBack } }

                        HoverHandler { id: over }
                        MouseArea {
                            id: cardArea
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openId = card.modelData
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: root.plugin.s(10)
                            anchors.rightMargin: root.plugin.s(14)
                            spacing: root.plugin.s(14)

                            // The covers lie on a pile that opens like a hand of cards
                            Item {
                                id: fan
                                property real spread: over.hovered ? 1 : 0.3
                                Behavior on spread { NumberAnimation { duration: root.look.ms(520); easing.type: Easing.OutBack; easing.overshoot: root.look.over(1.8) } }
                                Layout.preferredWidth: root.plugin.s(58) + (card.pictures.length - 1) * root.plugin.s(20) * spread
                                Layout.preferredHeight: root.plugin.s(58)

                                Repeater {
                                    model: card.pictures
                                    CookieCover {
                                        required property string modelData
                                        required property int index
                                        z: -index
                                        x: index * root.plugin.s(20) * fan.spread
                                        width: root.plugin.s(58)
                                        height: width
                                        scale: (1 - index * 0.14) * (index === 0 && cardArea.pressed ? 0.88 : 1)
                                        opacity: 1 - index * 0.2
                                        Behavior on scale { NumberAnimation { duration: root.look.ms(260); easing.type: Easing.OutBack } }
                                        plugin: root.plugin
                                        source: modelData
                                        icon: Icons.playlist
                                        form: root.look.form(card.index + index)
                                        tile: root.look.all.coverStyle === "tile"
                                        turning: over.hovered || card.playsNow
                                        turnTime: 9000 + index * 3000
                                    }
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: root.plugin.s(2)
                                PluginText {
                                    Layout.fillWidth: true
                                    text: card.playlist ? card.playlist.name : ""
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: card.playsNow ? root.look.accentText : root.look.text
                                    font.pixelSize: root.look.f(15)
                                    font.weight: Font.Black
                                }
                                PluginText {
                                    text: root.main.countText(card.songs.length) + (card.songs.length > 0 ? " · " + root.main.daysText(card.songs.reduce((sum, song) => sum + song.seconds, 0)) : "")
                                    color: root.look.sub
                                    font.pixelSize: root.look.f(12)
                                }
                            }
                            PlayButton {
                                visible: card.songs.length > 0
                                Layout.preferredWidth: root.plugin.s(42)
                                Layout.preferredHeight: root.plugin.s(42)
                                plugin: root.plugin
                                playing: card.playsNow
                                onClicked: card.playsNow ? root.main.toggle() : root.main.play(card.songs, 0)
                            }
                        }
                    }
                }
            }

            EmptyNote {
                anchors.centerIn: parent
                width: parent.width * 0.8
                visible: root.main.playlists.length === 0
                plugin: root.plugin
                icon: Icons.playlist
                title: root.plugin.t("playlists_none", "No playlists yet")
                more: root.plugin.t("playlists_none_more", "Type a name above and add songs to it, or import a playlist file (.m3u8). Its songs are downloaded.")
            }
        }
    }

    ColumnLayout {
        width: parent.width
        height: parent.height
        x: (1 - root.slide) * root.width * 0.45
        opacity: Math.min(1, root.slide)
        visible: opacity > 0.01
        enabled: root.opened !== null
        spacing: root.plugin.s(10)

        RowLayout {
            Layout.fillWidth: true
            spacing: root.plugin.s(14)

            ListCover {
                Layout.preferredWidth: root.plugin.s(84)
                Layout.preferredHeight: root.plugin.s(84)
                plugin: root.plugin
                playlist: root.opened
                onChoose: root.host.chooseCover(root.openId)
                onClear: root.main.dressPlaylist(root.openId, "")
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: root.plugin.s(10)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: root.plugin.s(8)

                    TileButton {
                        plugin: root.plugin
                        size: Math.round(root.plugin.s(40))
                        icon: Icons.back
                        present: root.opened !== null
                        baseColor: root.look.surface0
                        onClicked: root.goBack()
                    }
                    // the name can be changed right where it stands
                    PluginInput {
                        id: title
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.plugin.s(40)
                        baseColor: root.look.surface0
                        bgOpacity: root.look.see
                        fontPixelSize: root.look.f(15)
                        horizontalPadding: root.plugin.s(12)
                        leadingIcon: Icons.pencil
                        maximumLength: 80
                        onAccepted: value => {
                            if (value.trim() !== "" && root.opened) root.main.renamePlaylist(root.openId, value);
                            releaseFocus();
                        }
                    }
                    HoldDelete {
                        size: Math.round(root.plugin.s(40))
                        plugin: root.plugin
                        present: root.opened !== null
                        baseColor: root.look.surface0
                        onTriggered: {
                            const id = root.openId;
                            root.openId = "";
                            root.main.removePlaylist(id);
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: root.plugin.s(8)

                    WideButton {
                        owner: root.plugin
                        accent: true
                        visible: root.openedSongs.length > 0 && !root.adding
                        icon: Icons.play
                        text: root.plugin.t("play", "Play")
                        onClicked: root.main.play(root.openedSongs, 0)
                    }
                    WideButton {
                        owner: root.plugin
                        visible: root.openedSongs.length > 0 && !root.adding
                        icon: Icons.shuffle
                        text: root.plugin.t("shuffle", "Shuffle")
                        onClicked: root.main.playMixed(root.openedSongs)
                    }
                    WideButton {
                        owner: root.plugin
                        accent: root.adding
                        visible: root.main.songs.length > 0
                        icon: root.adding ? Icons.check : Icons.add
                        text: root.adding ? root.plugin.t("done", "Done") : root.plugin.t("add_songs", "Add songs")
                        onClicked: root.adding = !root.adding
                    }
                    Item { Layout.fillWidth: true }
                    PluginText {
                        id: count
                        text: root.main.countText(root.openedSongs.length)
                        color: root.look.sub
                        font.pixelSize: root.look.f(12)
                        onTextChanged: bump.restart()
                        NumberAnimation { id: bump; target: count; property: "scale"; from: 1.3; to: 1; duration: root.look.ms(420); easing.type: Easing.OutBack }
                    }
                }
            }
        }

        // Songs of the file that nobody has, or that are still to come after a stop or a restart
        Card {
            Layout.fillWidth: true
            Layout.preferredHeight: root.plugin.s(40)
            visible: root.missing.length > 0 && !root.importing && !root.adding
            plugin: root.plugin

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: root.plugin.s(12)
                anchors.rightMargin: root.plugin.s(6)
                spacing: root.plugin.s(8)
                PluginIcon {
                    text: Icons.alert
                    color: root.look.accentText
                    font.pixelSize: root.look.f(16)
                }
                PluginText {
                    Layout.fillWidth: true
                    text: root.main.missingText(root.missing.length)
                    elide: Text.ElideRight
                    font.pixelSize: root.look.f(12)
                    font.weight: Font.Bold
                }
                Chip {
                    plugin: root.plugin
                    size: root.plugin.s(28)
                    icon: root.lacking ? Icons.back : Icons.list
                    text: root.lacking ? root.plugin.t("import_back", "Back to the songs") : root.plugin.t("import_which", "Which ones?")
                    onClicked: root.lacking = !root.lacking
                }
                Chip {
                    plugin: root.plugin
                    size: root.plugin.s(28)
                    icon: Icons.repeat
                    text: root.plugin.t("retry", "Try again")
                    onClicked: root.main.importAgain(root.openId)
                }
                TileButton {
                    plugin: root.plugin
                    size: Math.round(root.plugin.s(28))
                    icon: Icons.close
                    onClicked: root.main.forgetMissing(root.openId)
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            SongList {
                anchors.fill: parent
                anchors.rightMargin: root.plugin.s(10)
                visible: root.lacking
                plugin: root.plugin
                live: root.live && visible
                keys: root.lacking ? root.missing.map((song, index) => index) : []

                delegate: SongRow {
                    id: gone
                    required property int modelData
                    required property int index
                    width: ListView.view.width
                    plugin: root.plugin
                    main: root.main
                    song: root.missing[modelData] || null
                    order: index
                    onClicked: root.host.findSong(song)

                    TileButton {
                        plugin: root.plugin
                        icon: Icons.search
                        baseColor: gone.hovered ? root.look.surface2 : root.look.surface1
                        onClicked: root.host.findSong(gone.song)
                    }
                }
            }

            SongList {
                id: songList
                visible: !root.lacking
                anchors.fill: parent
                anchors.rightMargin: root.plugin.s(10)
                plugin: root.plugin
                live: root.live && root.opened !== null && visible
                keys: root.adding ? root.main.songs.map(song => song.path) : root.dragged || root.openedSongs.map(song => song.path)
                interactive: root.dragged === null

                delegate: SongRow {
                    id: row
                    required property string modelData
                    required property int index
                    readonly property bool inside: root.opened !== null && root.opened.songs.indexOf(modelData) >= 0

                    width: ListView.view.width
                    z: grip.pressed ? 2 : 0
                    scale: grip.pressed ? 1.03 : 1
                    Behavior on scale { NumberAnimation { duration: root.look.ms(240); easing.type: Easing.OutBack } }
                    plugin: root.plugin
                    main: root.main
                    song: root.main.byPath[modelData] || null
                    order: index
                    current: !root.adding && modelData === root.main.path
                    onInsideChanged: if (inside && root.adding && enter >= 1) celebrate()
                    onMenuRequested: (x, y) => root.host.menu(song, row, x, y)
                    onClicked: {
                        if (root.adding) root.main.setInPlaylist(root.openId, modelData, !inside);
                        else if (current) root.main.toggle();
                        else root.main.play(root.openedSongs, index);
                    }

                    TileButton {
                        plugin: root.plugin
                        present: root.adding || (row.hovered && root.dragged === null)
                        icon: root.adding ? (row.inside ? Icons.check : Icons.add) : Icons.close
                        accent: root.adding && row.inside
                        baseColor: row.hovered ? root.look.surface2 : root.look.surface1
                        onClicked: root.main.setInPlaylist(root.openId, row.modelData, root.adding && !row.inside)
                    }
                    Grip {
                        id: grip
                        visible: !root.adding && root.openedSongs.length > 1
                        look: root.look
                        pane: root
                        row: row
                        list: songList
                        key: row.modelData
                        order: root.openedSongs.map(song => song.path)
                        onDropped: (index, order) => {
                            // shown at once, until the helper answers
                            root.main.playlists = root.main.playlists.map(p => p.id === root.openId ? Object.assign({}, p, { "songs": order }) : p);
                            root.main.putInPlaylist(root.openId, row.modelData, index);
                        }
                    }
                }
            }

            EmptyNote {
                anchors.centerIn: parent
                width: parent.width * 0.8
                visible: !root.adding && !root.lacking && root.openedSongs.length === 0
                plugin: root.plugin
                busy: root.importing
                icon: Icons.note
                title: busy ? root.plugin.t("import_busy", "Finding the songs") : root.plugin.t("playlist_empty", "This playlist is empty")
                more: busy ? "" : root.plugin.t("playlist_empty_more", "Add songs you have downloaded.")
            }
        }
    }
}
