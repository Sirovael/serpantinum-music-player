import QtQuick
import QtQuick.Layouts
import qs.sdk
import qs.reusables
import "Icons.js" as Icons

// The albums that a search found. A click shows the songs, the button at the right downloads them all.
SongList {
    id: root

    property var main: null
    readonly property var byId: {
        const map = {};
        for (const item of main.albums) map[item.id] = item;
        return map;
    }
    keys: main.albums.map(item => item.id)

    delegate: SongRow {
        id: row
        required property string modelData
        required property int index
        readonly property var item: root.byId[modelData] || null
        readonly property var how: root.main.albumState(modelData)
        readonly property bool owned: how.count > 0 && how.have === how.count
        readonly property bool asking: root.main.albumsWanted[modelData] === true
        readonly property bool busy: how.busy || asking
        readonly property string wrong: root.main.albumProblems[modelData] || ""

        width: ListView.view.width
        plugin: root.plugin
        main: root.main
        song: item ? { "title": item.title, "artist": [item.artist, item.year, item.kind === "Album" ? "" : item.kind].filter(part => part).join(" · "), "cover": item.cover, "seconds": 0 } : null
        heart: false
        order: index
        progress: how.busy ? how.level : -1
        warning: wrong !== ""
        note: wrong !== "" ? root.main.problemText(wrong) : ""
        onClicked: if (item) root.main.openAlbum(item)
        onOwnedChanged: if (owned) celebrate()

        PluginText {
            visible: row.how.count > 0 && (row.how.busy || row.how.have > 0)
            text: row.how.have + " / " + row.how.count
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
                scale: row.hovered && row.how.busy ? 0 : 1
                visible: scale > 0.02
                Behavior on scale { NumberAnimation { duration: root.look.ms(260); easing.type: Easing.OutBack } }
            }
            TileButton {
                anchors.centerIn: parent
                plugin: root.plugin
                present: row.how.busy && row.hovered
                icon: Icons.close
                baseColor: root.look.surface2
                onClicked: root.main.cancelAlbum(row.item)
            }
        }

        TileButton {
            plugin: root.plugin
            present: !row.owned && !row.busy
            icon: Icons.download
            accent: true
            bounce: true
            onClicked: root.main.downloadAlbum(row.item)
        }

        PluginIcon {
            property real presence: row.owned ? 1 : 0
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
