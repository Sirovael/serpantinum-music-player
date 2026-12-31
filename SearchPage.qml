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

    function takeFocus() { input.forceInputFocus(); }

    ColumnLayout {
        anchors.fill: parent
        spacing: root.plugin.s(10)

        PluginInput {
            id: input
            Layout.fillWidth: true
            Layout.preferredHeight: root.plugin.s(40)
            baseColor: root.look.surface0
            bgOpacity: root.look.see
            fontPixelSize: root.look.f(13)
            horizontalPadding: root.plugin.s(12)
            leadingIcon: Icons.search
            placeholderText: root.plugin.t("search_hint", "Search for a song and press Enter")
            showClearButton: true
            maximumLength: 200
            isBusy: root.main.searching
            hasError: root.main.searchProblem !== ""
            onAccepted: value => root.main.search(value)
            onHasErrorChanged: if (hasError) triggerShake()
            Component.onCompleted: text = root.main.query
            // Searches also come from the launcher and from key bindings
            Connections {
                target: root.main
                function onQueryChanged() { if (input.text.trim() !== root.main.query) input.text = root.main.query; }
            }
        }

        // Over the songs of a YouTube playlist
        RowLayout {
            id: whole
            readonly property int missing: root.main.results.filter(item => !root.main.byId[item.id]).length
            Layout.fillWidth: true
            visible: root.main.listName !== "" && root.main.results.length > 0
            spacing: root.plugin.s(10)

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                PluginText {
                    Layout.fillWidth: true
                    text: root.main.listName
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.pixelSize: root.look.f(15)
                    font.weight: Font.Black
                }
                PluginText {
                    text: root.main.countText(root.main.results.length)
                    color: root.look.sub
                    font.pixelSize: root.look.f(12)
                }
            }
            WideButton {
                owner: root.plugin
                accent: true
                visible: whole.missing > 0 && root.main.busyJobs.length === 0
                icon: Icons.download
                text: root.plugin.t("download_all", "Download all")
                onClicked: root.main.downloadAll()
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            SongList {
                anchors.fill: parent
                anchors.rightMargin: root.plugin.s(10)
                plugin: root.plugin
                live: root.live
                keys: root.main.results.map(item => item.id)

                delegate: SongRow {
                    id: row
                    required property string modelData
                    required property int index
                    readonly property var item: root.main.foundById[modelData] || null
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
                        else if (!busy) root.main.download(item);
                    }

                    Connections {
                        target: root.main
                        function onSaved(id) { if (id === row.modelData) row.celebrate(); }
                    }

                    // Where the song comes from. One width for both logos, so they stand in line
                    PluginIcon {
                        Layout.preferredWidth: root.plugin.s(24)
                        horizontalAlignment: Text.AlignHCenter
                        text: row.modelData.indexOf("sc:") === 0 ? Icons.soundcloud : Icons.youtube
                        color: root.look.sub
                        font.pixelSize: root.look.f(18)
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
                        onClicked: root.main.download(row.item)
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
                visible: root.main.results.length === 0
                plugin: root.plugin
                busy: root.main.searching
                icon: root.main.searchProblem !== "" ? Icons.alert : Icons.search
                title: busy ? "" : root.main.searchProblem !== "" ? root.main.problemText(root.main.searchProblem)
                    : root.main.query !== "" ? root.plugin.t("search_none", "Nothing found for “{query}”").replace("{query}", root.main.query)
                    : root.plugin.t("search_start", "Find something to play")
                more: busy || root.main.searchProblem !== "" ? ""
                    : root.main.query !== "" ? root.plugin.t("search_none_more", "Try another spelling or fewer words.")
                    : root.plugin.t("search_start_more", "Type a song or an artist, then download what you like.")
            }

            Column {
                id: past
                anchors.top: empty.bottom
                anchors.topMargin: root.plugin.s(16)
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * 0.86
                visible: empty.visible && !root.main.searching && root.main.recentSearches.length > 0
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
                                root.main.search(modelData);
                            }
                        }
                    }
                }
            }
        }
    }
}
