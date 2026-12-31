import QtQuick
import QtQuick.Layouts
import qs.sdk
import "Icons.js" as Icons

// Your music in numbers, with the song and the artist you play most
WidgetBase {
    id: root

    plannedWidth: 360
    plannedHeight: 170
    minWidth: 160
    minHeight: 60
    maxWidth: 1000
    maxHeight: 700
    minAspect: 0.8
    maxAspect: 7
    needs: []
    library: true
    property bool numbers: true
    property bool favourite: true
    property bool artists: true

    readonly property var best: main && main.most.length > 0 ? main.most[0] : null
    readonly property var singer: {
        const plays = {};
        for (const song of main ? main.most : []) if (song.artist) plays[song.artist] = (plays[song.artist] || 0) + song.plays;
        const name = Object.keys(plays).sort((a, b) => plays[b] - plays[a])[0];
        return name ? { "name": name, "plays": plays[name], "cover": main.coverOf(main.most.find(song => song.artist === name && song.cover)) } : null;
    }
    function playsText(count) { return count === 1 ? plugin.t("plays_one", "played once") : plugin.t("plays", "played {n} times").replace("{n}", count); }

    face: Item {
        ColumnLayout {
            id: all
            anchors.fill: parent
            anchors.margins: root.u(14)
            spacing: root.u(8)
            readonly property real letter: root.u(root.textSize / 100)

            RowLayout {
                Layout.fillWidth: true
                visible: root.numbers
                spacing: root.u(4)
                Repeater {
                    model: [
                        { "value": String(root.main.songs.length), "text": root.plugin.t("tab_songs", "Songs") },
                        { "value": root.main.daysText(root.main.listened), "text": root.plugin.t("listened", "Listened") },
                        { "value": String(root.main.loved.length), "text": root.plugin.t("loved", "Loved") },
                        { "value": String(root.main.playlists.length), "text": root.plugin.t("tab_playlists", "Playlists") }
                    ]
                    Column {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        PluginText {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: parent.modelData.value
                            color: root.look.accentText
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: 7
                            font.pixelSize: Math.max(8, 21 * all.letter)
                            font.weight: Font.Black
                        }
                        PluginText {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: parent.modelData.text
                            elide: Text.ElideRight
                            color: root.look.sub
                            font.pixelSize: Math.max(7, 11 * all.letter)
                        }
                    }
                }
            }

            component Best: RowLayout {
                id: line
                property string cover: ""
                property string label: ""
                property string title: ""
                property string more: ""
                property string icon: Icons.note
                property int order: 0
                Layout.fillWidth: true
                spacing: root.u(10)
                CookieCover {
                    Layout.preferredWidth: root.u(38)
                    Layout.preferredHeight: root.u(38)
                    plugin: root.plugin
                    source: line.cover
                    icon: line.icon
                    form: root.look.form(line.order)
                    tile: root.look.all.coverStyle === "tile"
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PluginText {
                        Layout.fillWidth: true
                        text: line.label + (line.more !== "" ? " · " + line.more : "")
                        elide: Text.ElideRight
                        color: root.look.sub
                        font.pixelSize: Math.max(7, 10.5 * all.letter)
                    }
                    PluginText {
                        Layout.fillWidth: true
                        text: line.title
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.look.text
                        font.pixelSize: Math.max(8, 14 * all.letter)
                        font.weight: Font.Bold
                    }
                }
            }
            Best {
                visible: root.favourite
                cover: root.main.coverOf(root.best)
                label: root.plugin.t("shelf_most", "Most played")
                title: root.best ? root.best.title : "–"
                more: root.best ? root.playsText(root.best.plays) : ""
                TapHandler { enabled: root.usable && root.best !== null; onTapped: root.main.play(root.main.most, 0) }
            }
            Best {
                visible: root.artists
                order: 2
                icon: Icons.artist
                cover: root.singer ? root.singer.cover : ""
                label: root.plugin.t("best_artist", "Favourite artist")
                title: root.singer ? root.singer.name : "–"
                more: root.singer ? root.playsText(root.singer.plays) : ""
            }
        }
    }
}
