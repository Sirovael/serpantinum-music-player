import QtQuick
import QtQuick.Layouts
import qs.sdk
import qs.reusables
import "Icons.js" as Icons

Item {
    id: root

    property var plugin: null
    property var main: null
    property bool live: true
    property var host: null
    readonly property var look: main.look

    // The songs on this page: of the opened album, or what the search found
    readonly property var album: main.album
    readonly property var shown: album ? main.albumSongs[album.id] || [] : main.results
    readonly property var shownById: {
        const map = {};
        for (const item of shown) map[item.id] = item;
        return map;
    }
    readonly property bool opening: album !== null && main.albumsWanted[album.id] === true && shown.length === 0
    readonly property bool busy: main.searching || opening
    readonly property string wrong: album ? main.albumProblems[album.id] || "" : main.searchProblem

    function takeFocus() { input.forceInputFocus(); }
    function goBack() {
        if (!album) return false;
        main.album = null;
        return true;
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: root.plugin.s(10)

        RowLayout {
            Layout.fillWidth: true
            spacing: root.plugin.s(8)

            PluginInput {
                id: input
                Layout.fillWidth: true
                Layout.preferredHeight: root.plugin.s(40)
                baseColor: root.look.surface0
                bgOpacity: root.look.see
                fontPixelSize: root.look.f(13)
                horizontalPadding: root.plugin.s(12)
                leadingIcon: Icons.search
                placeholderText: root.main.forAlbums ? root.plugin.t("search_hint_albums", "Search for an album or an artist and press Enter") : root.plugin.t("search_hint", "Search for a song and press Enter")
                showClearButton: true
                maximumLength: 200
                isBusy: root.main.searching
                hasError: root.main.searchProblem !== ""
                onAccepted: value => root.main.search(value, root.main.forAlbums)
                onHasErrorChanged: if (hasError) triggerShake()
                Component.onCompleted: text = root.main.query
                // Searches also come from the launcher and from key bindings
                Connections {
                    target: root.main
                    function onQueryChanged() { if (input.text.trim() !== root.main.query) input.text = root.main.query; }
                }
            }

            Switch {
                Layout.preferredWidth: root.plugin.s(176)
                Layout.preferredHeight: root.plugin.s(40)
                options: [root.plugin.t("tab_songs", "Songs"), root.plugin.t("tab_albums", "Albums")]
                // A click sets currentIndex and would end a binding, so it follows by hand
                readonly property int wanted: root.main.forAlbums ? 1 : 0
                onWantedChanged: currentIndex = wanted
                Component.onCompleted: currentIndex = wanted
                fontPixelSize: root.look.f(13)
                cornerRadius: root.look.radius
                accentColor: root.look.accent
                baseColor: root.look.surface0
                bgOpacity: root.look.see
                textColor: root.look.text
                activeTextColor: root.look.ink
                onValueChanged: index => root.main.searchKind(index === 1)
            }
        }

        // Where songs are searched for. A link and an album say that themselves
        Row {
            visible: !root.main.forAlbums && root.album === null && root.main.listName === ""
            spacing: root.plugin.s(6)
            Repeater {
                model: [["all", "", root.plugin.t("source_all", "All")], ["youtube", "music", "YouTube Music"], ["soundcloud", "soundcloud", "SoundCloud"]]
                Chip {
                    required property var modelData
                    plugin: root.plugin
                    size: root.plugin.s(28)
                    source: modelData[1]
                    text: modelData[2]
                    on: root.look.all.source === modelData[0]
                    onClicked: root.main.searchIn(modelData[0])
                }
            }
        }

        // Over the songs of an album or of a YouTube playlist
        RowLayout {
            id: whole
            readonly property int missing: root.shown.filter(item => !root.main.byId[item.id]).length
            Layout.fillWidth: true
            visible: root.album !== null || (root.main.listName !== "" && root.main.results.length > 0)
            spacing: root.plugin.s(10)

            TileButton {
                visible: root.album !== null
                plugin: root.plugin
                size: Math.round(root.plugin.s(36))
                icon: Icons.back
                baseColor: root.look.surface0
                onClicked: root.goBack()
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                PluginText {
                    Layout.fillWidth: true
                    text: root.album ? root.album.title : root.main.listName
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.pixelSize: root.look.f(15)
                    font.weight: Font.Black
                }
                PluginText {
                    Layout.fillWidth: true
                    text: [root.album ? root.album.artist : "", root.album ? root.album.year : "", root.shown.length > 0 ? root.main.countText(root.shown.length) : ""].filter(part => part).join(" · ")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.look.sub
                    font.pixelSize: root.look.f(12)
                }
            }
            WideButton {
                owner: root.plugin
                accent: true
                visible: whole.missing > 0 && (root.album ? !root.main.albumState(root.album.id).busy : root.main.busyJobs.length === 0)
                icon: Icons.download
                text: root.plugin.t("download_all", "Download all")
                onClicked: root.album ? root.main.downloadAlbum(root.album) : root.main.downloadAll()
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            AlbumResults {
                anchors.fill: parent
                anchors.rightMargin: root.plugin.s(10)
                visible: root.main.forAlbums && root.album === null
                plugin: root.plugin
                main: root.main
                live: root.live && visible
            }

            SongList {
                anchors.fill: parent
                anchors.rightMargin: root.plugin.s(10)
                visible: root.album !== null || !root.main.forAlbums
                plugin: root.plugin
                live: root.live && visible
                keys: root.shown.map(item => item.id)

                delegate: SongRow {
                    id: row
                    required property string modelData
                    required property int index
                    readonly property var item: root.shownById[modelData] || null
                    readonly property var owned: root.main.byId[modelData] || null
                    readonly property var job: root.main.downloads[modelData] || null
                    readonly property bool busy: job !== null && job.state !== "error"

                    width: ListView.view.width
                    plugin: root.plugin
                    main: root.main
                    song: owned || item
                    order: index
                    progress: busy ? job.progress / 100 : -1
                    current: owned !== null && owned.path === root.main.path
                    warning: job !== null && job.state === "error"
                    note: warning ? root.main.problemText(job.problem) : ""
                    onMenuRequested: (x, y) => root.host.menu(owned, row, x, y)
                    onClicked: {
                        if (owned) root.main.play([owned], 0);
                        else if (!busy) root.main.download(item, root.album);
                    }

                    Connections {
                        target: root.main
                        function onSaved(id) { if (id === row.modelData) row.celebrate(); }
                    }

                    // Where the song comes from. One width for all logos, so they stand in line
                    SourceIcon {
                        Layout.preferredWidth: root.plugin.s(24)
                        kind: row.modelData.indexOf("sc:") === 0 ? "soundcloud" : row.item && row.item.music ? "music" : "youtube"
                        size: root.look.f(18)
                        color: root.look.sub
                        back: root.look.surface0
                    }

                    PluginText {
                        visible: row.busy
                        property real shown: row.job ? row.job.progress : 0
                        Behavior on shown { NumberAnimation { duration: root.look.ms(400); easing.type: Easing.OutCubic } }
                        text: !row.job ? "" : row.job.state === "waiting" ? root.plugin.t("waiting", "Waiting") : Math.round(shown) + "%"
                        color: root.look.accentText
                        font.pixelSize: root.look.f(11.5)
                        font.weight: Font.Bold
                    }

                    // the loader turns into the cancel button under the pointer
                    Item {
                        visible: row.busy
                        implicitWidth: root.plugin.s(32)
                        implicitHeight: root.plugin.s(32)

                        LoaderIcon {
                            anchors.fill: parent
                            running: row.busy && visible
                            accentColor: root.look.accent
                            scale: row.hovered ? 0 : 1
                            visible: scale > 0.02
                            Behavior on scale { NumberAnimation { duration: root.look.ms(260); easing.type: Easing.OutBack } }
                        }
                        TileButton {
                            anchors.centerIn: parent
                            plugin: root.plugin
                            present: row.busy && row.hovered
                            icon: Icons.close
                            baseColor: root.look.surface2
                            onClicked: root.main.cancel(row.modelData)
                        }
                    }

                    TileButton {
                        plugin: root.plugin
                        present: row.owned === null && !row.busy
                        icon: Icons.download
                        accent: true
                        bounce: true
                        onClicked: root.main.download(row.item, root.album)
                    }

                    TileButton {
                        plugin: root.plugin
                        present: row.owned !== null
                        icon: Icons.playlistAdd
                        baseColor: row.hovered ? root.look.surface2 : root.look.surface1
                        onClicked: root.host.pick(row.owned)
                    }

                    PluginIcon {
                        property real presence: row.owned !== null ? 1 : 0
                        Behavior on presence { NumberAnimation { duration: root.look.ms(620); easing.type: Easing.OutBack; easing.overshoot: root.look.over(3) } }
                        visible: presence > 0.02
                        scale: presence
                        rotation: (1 - presence) * -120
                        text: Icons.check
                        color: root.look.accentText
                        font.pixelSize: root.look.f(18)
                    }
                }
            }

            EmptyNote {
                id: empty
                anchors.centerIn: parent
                anchors.verticalCenterOffset: past.visible ? -past.height / 2 : 0
                width: parent.width * 0.8
                visible: root.main.forAlbums && root.album === null ? root.main.albums.length === 0 : root.shown.length === 0
                plugin: root.plugin
                busy: root.busy
                icon: root.wrong !== "" ? Icons.alert : root.main.forAlbums ? Icons.album : Icons.search
                title: busy ? "" : root.wrong !== "" ? root.main.problemText(root.wrong)
                    : root.main.query !== "" ? root.plugin.t("search_none", "Nothing found for “{query}”").replace("{query}", root.main.query)
                    : root.plugin.t("search_start", "Find something to play")
                more: busy || root.wrong !== "" ? ""
                    : root.main.query !== "" ? root.plugin.t("search_none_more", "Try another spelling or fewer words.")
                    : root.main.forAlbums ? root.plugin.t("search_start_albums", "Type an album or an artist, then download the whole album or single songs of it.")
                    : root.plugin.t("search_start_more", "Type a song or an artist, or paste a link from YouTube Music or YouTube.")
            }

            Column {
                id: past
                anchors.top: empty.bottom
                anchors.topMargin: root.plugin.s(16)
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * 0.86
                visible: empty.visible && !root.busy && root.album === null && root.main.recentSearches.length > 0
                spacing: root.plugin.s(8)

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: root.plugin.s(6)
                    PluginText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.plugin.t("search_recent", "Searched before")
                        color: root.look.sub
                        font.pixelSize: root.look.f(11.5)
                    }
                    Chip {
                        plugin: root.plugin
                        size: root.plugin.s(22)
                        textSize: 9
                        icon: Icons.close
                        onClicked: root.main.forgetSearches()
                    }
                }
                Flow {
                    id: flow
                    // A Flow can't centre its rows, so it gets the width that its first row needs
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(parent.width, all.reduce((sum, one) => sum + one, 0))
                    spacing: root.plugin.s(6)
                    property var all: {
                        const out = [];
                        for (let i = 0; i < words.count; i++) out.push((words.itemAt(i) ? words.itemAt(i).implicitWidth : 0) + spacing);
                        return out;
                    }
                    Repeater {
                        id: words
                        model: root.main.recentSearches
                        Chip {
                            required property string modelData
                            plugin: root.plugin
                            icon: Icons.history
                            text: modelData
                            onClicked: {
                                input.text = modelData;
                                root.main.search(modelData, root.main.forAlbums);
                            }
                        }
                    }
                }
            }
        }
    }
}
