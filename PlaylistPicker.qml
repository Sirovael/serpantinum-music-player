import QtQuick
import QtQuick.Layouts
import qs.sdk
import "Icons.js" as Icons

// Slides up over the lists to put one song into playlists. The lists step back while it is open, so
// it can be as see-through as the rest.
Item {
    id: root

    property var plugin: null
    property var main: null
    readonly property var look: main.look
    property var song: null
    property var lastSong: null
    readonly property bool open: song !== null
    property real reveal: open ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: root.look.ms(root.open ? 560 : 190); easing.type: root.open ? Easing.OutBack : Easing.InQuart; easing.overshoot: root.look.over(0.9) } }

    onSongChanged: if (song) lastSong = song
    visible: reveal > 0.01
    clip: true

    function create() {
        if (!song) return;
        if (name.text.trim() === "") {
            name.triggerShake();
            name.forceInputFocus();
            return;
        }
        main.newPlaylist(name.text, [song.path]);
        name.clear();
        burst.go();
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.song = null
        onWheel: wheel => wheel.accepted = true
    }

    Card {
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.min(parent.height * 0.9, root.plugin.s(150) + Math.max(1, root.main.playlists.length) * root.plugin.s(52))
        Behavior on height { NumberAnimation { duration: root.look.ms(420); easing.type: Easing.OutBack } }
        y: parent.height - height * root.reveal
        opacity: Math.min(1, root.reveal * 1.5)
        plugin: root.plugin

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: root.plugin.s(14)
            spacing: root.plugin.s(10)

            RowLayout {
                Layout.fillWidth: true
                spacing: root.plugin.s(12)

                CookieCover {
                    Layout.preferredWidth: root.plugin.s(46)
                    Layout.preferredHeight: root.plugin.s(46)
                    plugin: root.plugin
                    source: root.main.coverOf(root.lastSong)
                    turning: root.open
                    turnTime: 12000
                    spin: (1 - root.reveal) * -200
                    scale: 0.4 + 0.6 * root.reveal

                    Burst {
                        id: burst
                        look: root.look
                        anchors.fill: parent
                        color: root.look.accent
                        reach: root.plugin.s(54)
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PluginText {
                        text: root.plugin.t("add_to_playlist", "Add to playlist")
                        font.pixelSize: root.look.f(15)
                        font.weight: Font.Black
                    }
                    PluginText {
                        Layout.fillWidth: true
                        text: root.lastSong ? root.lastSong.title : ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.look.sub
                        font.pixelSize: root.look.f(12)
                    }
                }
                TileButton {
                    plugin: root.plugin
                    present: root.open
                    icon: Icons.close
                    onClicked: root.song = null
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                PluginText {
                    anchors.centerIn: parent
                    visible: root.main.playlists.length === 0
                    text: root.plugin.t("playlists_none", "No playlists yet")
                    color: root.look.sub
                }

                SongList {
                    anchors.fill: parent
                    plugin: root.plugin
                    live: root.open
                    keys: root.main.playlists.map(p => p.id)

                    delegate: Rise {
                        id: line
                        required property string modelData
                        required property int index
                        readonly property var playlist: root.main.playlists.find(p => p.id === modelData) || null
                        readonly property bool inside: playlist !== null && root.lastSong !== null && playlist.songs.indexOf(root.lastSong.path) >= 0

                        width: ListView.view.width
                        implicitHeight: root.plugin.s(46)
                        plugin: root.plugin
                        order: index
                        onInsideChanged: if (inside && enter >= 1) pick.go()

                        Card {
                            anchors.fill: parent
                            plugin: root.plugin
                            baseColor: lineArea.containsMouse ? root.look.surface2 : root.look.surface1
                            press: lineArea.pressed ? 1 : 0
                            scale: lineArea.pressed ? 0.97 : 1
                            Behavior on scale { NumberAnimation { duration: root.look.ms(260); easing.type: Easing.OutBack } }

                            MouseArea {
                                id: lineArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.main.setInPlaylist(line.modelData, root.lastSong.path, !line.inside)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: root.plugin.s(14)
                                anchors.rightMargin: root.plugin.s(9)

                                PluginText {
                                    Layout.fillWidth: true
                                    text: line.playlist ? line.playlist.name : ""
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    font.weight: Font.Bold
                                }
                                Item {
                                    implicitWidth: root.plugin.s(28)
                                    implicitHeight: root.plugin.s(28)

                                    Cookie {
                                        anchors.fill: parent
                                        color: line.inside ? root.look.accent : Qt.alpha(root.look.surface0, root.look.see)
                                        form: line.inside ? [8, 0.08] : [1, 0]
                                        rotation: line.inside ? 180 : 0
                                        scale: line.inside ? 1.08 : lineArea.containsMouse ? 1 : 0.9
                                        Behavior on rotation { NumberAnimation { duration: root.look.ms(700); easing.type: Easing.OutBack } }
                                        Behavior on scale { NumberAnimation { duration: root.look.ms(420); easing.type: Easing.OutBack; easing.overshoot: root.look.over(3) } }
                                        Behavior on color { ColorAnimation { duration: root.look.ms(180) } }
                                    }
                                    PluginIcon {
                                        anchors.centerIn: parent
                                        text: line.inside ? Icons.check : Icons.add
                                        color: line.inside ? root.look.ink : root.look.sub
                                        font.pixelSize: root.look.f(15)
                                        rotation: line.inside ? 0 : lineArea.containsMouse ? 90 : 0
                                        Behavior on rotation { NumberAnimation { duration: root.look.ms(360); easing.type: Easing.OutBack } }
                                    }
                                    Burst {
                                        id: pick
                                        look: root.look
                                        anchors.fill: parent
                                        color: root.look.accent
                                        reach: root.plugin.s(34)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: root.plugin.s(8)

                PluginInput {
                    id: name
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.plugin.s(36)
                    bgOpacity: root.look.see
                    leadingIcon: Icons.playlist
                    placeholderText: root.plugin.t("playlist_name", "Name of the playlist")
                    maximumLength: 80
                    onTextEdited: value => text = value
                    onAccepted: root.create()
                }
                WideButton {
                    owner: root.plugin
                    accent: true
                    Layout.preferredHeight: root.plugin.s(36)
                    icon: Icons.add
                    text: root.plugin.t("create", "Create")
                    onClicked: root.create()
                }
            }
        }
    }
}
