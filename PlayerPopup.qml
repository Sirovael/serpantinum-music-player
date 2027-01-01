import QtCore
import QtQuick
import QtQuick.Layouts
import qs.sdk
import qs.reusables
import "Icons.js" as Icons

Popup {
    id: root
    focus: true

    readonly property var main: plugin ? plugin.main : null
    readonly property var look: main ? main.look : null
    readonly property bool mini: popupId === "mini"
    readonly property bool large: popupId === "large"
    readonly property var sizes: ["mini", "player", "large"]
    function ms(time) { return look ? look.ms(time) : time; }
    property var _watched: null
    property var _afterExit: null

    property real introPanel: 0
    property real introCover: 0
    property real introText: 0
    property real introControls: 0
    property real introTabs: 0
    property real introPage: 0

    onShownChanged: _update()
    onMainChanged: _update()
    Component.onCompleted: _update()
    Component.onDestruction: _leave()

    function _leave() {
        if (!_watched) return;
        _watched.watchers--;
        _watched.opened--;
        _watched = null;
    }

    function _update() {
        const wanted = shown ? main : null;
        if (wanted === _watched) return;
        _leave();
        _watched = wanted;
        if (!wanted) return;
        wanted.watchers++;
        wanted.opened++;
        wanted.openSize = popupId;
        const first = String(look.all.startTab);
        if (first !== "last" && wanted.opened === 1 && !wanted.kept) wanted.tab = wanted.tabs.indexOf(first);
        wanted.kept = false;
        wanted.start();
        wanted.refresh();
        forceActiveFocus();
        exit.stop();
        for (const name of ["introPanel", "introCover", "introText", "introControls", "introTabs", "introPage"]) root[name] = 0;
        intro.restart();
    }

    // The shell calls these two when the popup is closing and when Escape is pressed
    function startExit(done) {
        intro.stop();
        _afterExit = done;
        exit.restart();
    }

    function handleEscape() {
        return pages.item && pages.item.goBack ? pages.item.goBack() : false;
    }

    Keys.onPressed: event => {
        if (!pages.item || !main) return;
        const body = pages.item, held = event.modifiers & Qt.ControlModifier;
        if (event.key === Qt.Key_Space) main.toggle();
        else if (held && event.key === Qt.Key_Right) main.next();
        else if (held && event.key === Qt.Key_Left) main.previous();
        else if (event.key === Qt.Key_Right) main.seek(Math.min(main.length, main.position + 5));
        else if (event.key === Qt.Key_Left) main.seek(Math.max(0, main.position - 5));
        else if (event.key === Qt.Key_Up) main.setVolume(Math.min(100, main.volume + 5));
        else if (event.key === Qt.Key_Down) main.setVolume(Math.max(0, main.volume - 5));
        else if (event.key === Qt.Key_L) main.love(main.current);
        else if (event.key === Qt.Key_S) main.setShuffle(!main.shuffle);
        else if (event.key === Qt.Key_R) main.nextRepeat();
        else if (event.key === Qt.Key_M) main.mute();
        else if (mini) return;
        else if (event.key === Qt.Key_Tab) body.step(1);
        else if (event.key === Qt.Key_Backtab) body.step(-1);
        else if (event.key >= Qt.Key_1 && event.key < Qt.Key_1 + body.order.length) body.show(body.order[event.key - Qt.Key_1]);
        else if (event.key === Qt.Key_Slash || (held && event.key === Qt.Key_F)) body.find();
        else return;
        event.accepted = true;
    }

    component Step: SequentialAnimation {
        id: step
        property int delay: 0
        property string what: ""
        property int time: 760
        property int curve: Easing.OutQuart
        PauseAnimation { duration: root.ms(step.delay) }
        NumberAnimation { target: root; property: step.what; to: 1; duration: root.ms(step.time); easing.type: step.curve; easing.overshoot: root.look ? root.look.over(0.9) : 0.9 }
    }

    ParallelAnimation {
        id: intro
        Step { what: "introPanel"; time: 620; curve: Easing.OutBack }
        Step { delay: 90; what: "introCover"; time: 1100; curve: Easing.OutBack }
        Step { delay: 150; what: "introText" }
        Step { delay: 260; what: "introControls"; time: 980; curve: Easing.OutBack }
        Step { delay: 150; what: "introTabs" }
        Step { delay: 230; what: "introPage" }
    }

    SequentialAnimation {
        id: exit
        ParallelAnimation {
            NumberAnimation { target: root; properties: "introPage,introTabs,introControls"; to: 0; duration: root.ms(130); easing.type: Easing.InCubic }
            NumberAnimation { target: root; properties: "introText,introCover"; to: 0; duration: root.ms(150); easing.type: Easing.InCubic }
            SequentialAnimation {
                PauseAnimation { duration: root.ms(50) }
                NumberAnimation { target: root; property: "introPanel"; to: 0; duration: root.ms(150); easing.type: Easing.InQuart }
            }
        }
        ScriptAction {
            script: {
                const done = root._afterExit;
                root._afterExit = null;
                if (done) done();
            }
        }
    }

    // Plain y and scale, because the shell's blur follows those and not a transform
    Surface {
        width: parent.width
        height: parent.height
        y: (1 - root.introPanel) * -root.plugin.s(14)
        plugin: root.plugin
        shown: root.shown
        opacity: Math.max(0, Math.min(1, root.introPanel * 1.6))
        scale: 0.9 + 0.1 * root.introPanel

        Loader {
            id: pages
            anchors.fill: parent
            anchors.margins: root.plugin.s(root.mini ? 10 : 14)
            active: root.main !== null
            sourceComponent: root.mini ? card : contents
        }
    }

    Component {
        id: card
        NowPlaying {
            plugin: root.plugin
            main: root.main
            shown: root.shown
            size: root.popupId
            introCover: root.introCover
            introText: root.introText
            introControls: root.introControls
        }
    }

    Component {
        id: contents

        Item {
            id: body

            readonly property int tab: root.main.tab
            // The pages in the order they are shown; albums only when there can be some
            readonly property var order: root.main.hasAlbums ? [0, 1, 2, 3, 6, 4, 5] : [0, 1, 2, 3, 4, 5]
            property real slide: order.indexOf(tab)
            function step(by) { show(order[(order.indexOf(tab) + by + order.length) % order.length]); }
            Behavior on slide { NumberAnimation { duration: root.ms(560); easing.type: Easing.OutBack; easing.overshoot: root.look.over(0.7) } }

            function show(index) {
                picker.song = null;
                root.forceActiveFocus();
                root.main.tab = index;
                if (index === 1) search.takeFocus();
            }

            function find() {
                if (tab !== 1 && tab !== 2) show(2);
                (tab === 1 ? search : songs).takeFocus();
            }

            function menu(song, item, x, y, more) { songMenu.show(song, item, x, y, more); }
            function pick(song) { picker.song = song; }
            function wantLoved() { songs.only = "loved"; }
            function songsBy(artist) {
                songs.showArtist(artist);
                show(2);
            }
            function chooseCover(id) {
                coverPicker.list = id;
                coverPicker.active = true;
                coverPicker.item.openPicker("");
            }
            function chooseList() {
                listPicker.active = true;
                listPicker.item.openWithOptionalPath("");
            }
            function openList(id, missing) {
                lists.openId = id;
                lists.lacking = missing === true;
                show(3);
            }
            function findSong(song) {
                root.main.search((song.artist + " " + song.title).trim());
                show(1);
            }
            function openNewPlaylist() {
                lists.waiting = "open";
                show(3);
            }

            function goBack() {
                if (coverPicker.item && coverPicker.item.opened) coverPicker.item.close();
                else if (listPicker.item && listPicker.item.opened) listPicker.item.close();
                else if (songMenu.open) songMenu.song = null;
                else if (picker.song) picker.song = null;
                else if (tab === 1 && search.goBack()) return true;
                else if (tab === 3 && lists.goBack()) return true;
                else if (tab === 6 && albums.goBack()) return true;
                else return false;
                return true;
            }

            Component.onCompleted: if (tab === 1) search.takeFocus()

            RowLayout {
                anchors.fill: parent
                spacing: root.plugin.s(14)
                layoutDirection: root.look.all.side === "right" ? Qt.RightToLeft : Qt.LeftToRight

                NowPlaying {
                    Layout.fillHeight: true
                    Layout.preferredWidth: root.plugin.s(root.large ? 360 : 272)
                    plugin: root.plugin
                    main: root.main
                    shown: root.shown
                    size: root.popupId
                    introCover: root.introCover
                    introText: root.introText
                    introControls: root.introControls
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: root.plugin.s(12)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: root.plugin.s(8)
                        opacity: root.introTabs
                        transform: Translate { y: (1 - root.introTabs) * -root.plugin.s(12) }

                        Switch {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root.plugin.s(38)
                            readonly property var shownTabs: body.order.slice(0, -1)        // all but settings
                            options: shownTabs.map(index => root.plugin.t("tab_" + root.main.tabs[index], ["Home", "Search", "Songs", "Playlists", "Playing", "", "Albums"][index]))
                            // A click sets currentIndex and would end a binding to the page, so it follows by hand
                            readonly property int wanted: shownTabs.indexOf(body.tab)
                            onWantedChanged: currentIndex = wanted
                            Component.onCompleted: currentIndex = wanted
                            fontPixelSize: root.look.f(13)
                            cornerRadius: root.look.radius
                            accentColor: root.look.accent
                            baseColor: root.look.surface0
                            bgOpacity: root.look.see
                            textColor: root.look.text
                            activeTextColor: root.look.ink
                            onValueChanged: index => body.show(shownTabs[index])
                        }
                        RoundButton {
                            plugin: root.plugin
                            size: Math.round(root.plugin.s(38))
                            icon: Icons.cog
                            on: body.tab === 5
                            spin: 180
                            onClicked: body.show(body.tab === 5 ? 0 : 5)
                        }
                    }

                    Card {
                        id: notice
                        property real reveal: root.main.notice !== "" ? 1 : 0
                        Behavior on reveal { NumberAnimation { duration: root.ms(480); easing.type: Easing.OutBack } }
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.plugin.s(38) * Math.max(0, reveal)
                        plugin: root.plugin
                        visible: reveal > 0.02
                        opacity: Math.min(1, reveal)
                        scale: 0.8 + 0.2 * reveal
                        clip: true

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: root.plugin.s(12)
                            anchors.rightMargin: root.plugin.s(5)
                            spacing: root.plugin.s(10)
                            PluginIcon { text: Icons.alert; color: root.look.red }
                            PluginText {
                                Layout.fillWidth: true
                                text: root.main.notice
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.pixelSize: root.look.f(12)
                            }
                            TileButton {
                                plugin: root.plugin
                                size: Math.round(root.plugin.s(28))
                                icon: Icons.close
                                onClicked: root.main.notice = ""
                            }
                        }
                    }

                    DownloadStrip {
                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight
                        plugin: root.plugin
                        main: root.main
                        live: root.shown
                        onShow: id => body.openList(id, true)
                    }

                    Item {
                        id: stage
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        opacity: root.introPage
                        transform: Translate { y: (1 - root.introPage) * root.plugin.s(16) }

                        component Page: Item {
                            id: page
                            property int index: 0
                            readonly property real away: body.order.indexOf(index) < 0 ? 9 : body.order.indexOf(index) - body.slide
                            width: stage.width
                            height: stage.height
                            x: away * width
                            scale: (1 - Math.min(1, Math.abs(away)) * 0.14) * (1 - 0.1 * Math.max(0, picker.reveal))
                            opacity: Math.max(0, 1 - Math.abs(away) * 1.3) * Math.max(0, 1 - picker.reveal)
                            visible: opacity > 0.01
                            enabled: body.tab === index && !picker.open
                            readonly property bool live: root.shown && body.tab === index
                        }

                        Page {
                            index: 0
                            HomePage {
                                anchors.fill: parent
                                live: parent.live
                                plugin: root.plugin
                                main: root.main
                                host: body
                            }
                        }
                        Page {
                            index: 1
                            SearchPage {
                                id: search
                                anchors.fill: parent
                                live: parent.live
                                plugin: root.plugin
                                main: root.main
                                host: body
                            }
                        }
                        Page {
                            index: 2
                            SongsPage {
                                id: songs
                                anchors.fill: parent
                                live: parent.live
                                plugin: root.plugin
                                main: root.main
                                host: body
                            }
                        }
                        Page {
                            index: 3
                            PlaylistsPage {
                                id: lists
                                anchors.fill: parent
                                live: parent.live
                                plugin: root.plugin
                                main: root.main
                                host: body
                            }
                        }
                        Page {
                            index: 6
                            AlbumsPage {
                                id: albums
                                anchors.fill: parent
                                live: parent.live
                                plugin: root.plugin
                                main: root.main
                                host: body
                            }
                        }
                        Page {
                            index: 4
                            PlayingPage {
                                anchors.fill: parent
                                live: parent.live
                                plugin: root.plugin
                                main: root.main
                                host: body
                            }
                        }
                        Page {
                            index: 5
                            Loader {
                                anchors.fill: parent
                                active: parent.visible
                                sourceComponent: Flickable {
                                    id: options
                                    contentHeight: view.implicitHeight
                                    clip: true
                                    layer.enabled: contentHeight > height + 1
                                    layer.effect: Fade { view: options; room: root.plugin.s(26) }
                                    boundsBehavior: Flickable.DragAndOvershootBounds
                                    OptionsView {
                                        id: view
                                        width: options.width
                                        plugin: root.plugin
                                        preview: false
                                    }
                                }
                            }
                        }

                        PlaylistPicker {
                            id: picker
                            anchors.fill: parent
                            plugin: root.plugin
                            main: root.main
                        }
                    }
                }
            }

            SongMenu {
                id: songMenu
                anchors.fill: parent
                plugin: root.plugin
                onPickRequested: song => picker.song = song
                onArtistRequested: artist => body.songsBy(artist)
            }

            // The shell's own window for choosing a picture
            Loader {
                id: coverPicker
                property string list: ""
                active: false
                sourceComponent: ImagePicker {
                    rootObj: root
                    focus: true
                    previewWidth: root.plugin.s(240)
                    titleText: root.plugin.t("cover_choose", "Choose a cover")
                    imageFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.gif"]
                    lastVisitedFolder: StandardPaths.writableLocation(StandardPaths.PicturesLocation)
                    onImageSelected: path => root.main.dressPlaylist(coverPicker.list, path)
                    onClosed: root.forceActiveFocus()
                }
            }
            // And for choosing a playlist file
            Loader {
                id: listPicker
                active: false
                sourceComponent: FilePicker {
                    rootObj: root
                    focus: true
                    titleText: root.plugin.t("import_choose", "Choose a playlist file")
                    fileIcon: Icons.playlist
                    nameFilters: ["*.m3u8", "*.m3u"]
                    extraPlaces: [{ "name": root.plugin.t("import_music", "Music"), "icon": Icons.note, "path": String(StandardPaths.writableLocation(StandardPaths.MusicLocation)) }]
                    lastVisitedFolder: StandardPaths.writableLocation(StandardPaths.DownloadLocation)
                    onFileSelected: path => root.main.importFile(path)
                    onClosed: root.forceActiveFocus()
                }
            }
            Connections {
                target: root
                function onShownChanged() {
                    if (root.shown) return;
                    if (coverPicker.item) coverPicker.item.close();
                    if (listPicker.item) listPicker.item.close();
                }
            }
        }
    }
}
