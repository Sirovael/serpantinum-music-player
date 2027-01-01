import QtQuick
import qs.sdk
import "Icons.js" as Icons

// The words of the song. The line that is sung is big and in the middle; a click on a line goes there.
Item {
    id: root

    property var plugin: null
    readonly property var main: plugin.main
    readonly property var look: main.look
    property bool live: true
    property real size: look.all.lyricsSize
    property bool clickable: true
    property int align: Text.AlignHCenter
    readonly property var lyrics: main.lyrics
    readonly property bool has: lyrics.path === main.path && lyrics.lines.length > 0

    property bool _reading: false
    onLiveChanged: _read()
    Component.onCompleted: _read()
    Component.onDestruction: if (_reading) main.readers--
    function _read() {
        if (live === _reading) return;
        _reading = live;
        main.readers += live ? 1 : -1;
    }

    ListView {
        id: list
        anchors.fill: parent
        visible: root.has
        clip: true
        interactive: root.clickable     // while the desktop is edited, a drag moves the widget
        layer.enabled: contentHeight > height + 1
        layer.effect: Fade { view: list; room: root.plugin.s(56) }
        model: root.has ? root.lyrics.lines : []
        currentIndex: root.lyrics.timed ? root.main.lyricLine : -1
        spacing: root.plugin.s(root.size * 0.35)
        preferredHighlightBegin: height * 0.4
        preferredHighlightEnd: height * 0.6
        highlightRangeMode: root.lyrics.timed && !hand.running ? ListView.ApplyRange : ListView.NoHighlightRange
        highlightMoveDuration: Math.max(1, root.look.ms(520))
        header: Item { height: root.lyrics.timed ? list.height * 0.38 : root.plugin.s(8) }
        footer: Item { height: root.lyrics.timed ? list.height * 0.45 : root.plugin.s(8) }
        boundsBehavior: Flickable.DragAndOvershootBounds

        // After scrolling by hand the list stays there for a while
        onMovementStarted: hand.restart()
        Timer { id: hand; interval: 3500 }

        delegate: Item {
            id: line
            required property var modelData
            required property int index
            readonly property int away: root.lyrics.timed ? Math.abs(index - list.currentIndex) : 0
            readonly property bool now: root.lyrics.timed && index === list.currentIndex
            width: list.width
            height: words.height

            PluginText {
                id: words
                x: root.plugin.s(10)
                width: parent.width - 2 * x
                horizontalAlignment: root.align
                transformOrigin: root.align === Text.AlignLeft ? Item.Left : root.align === Text.AlignRight ? Item.Right : Item.Center
                text: line.modelData[1] !== "" ? line.modelData[1] : root.lyrics.timed ? "♪" : " "
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: line.now ? root.look.accentText : root.look.text
                opacity: !root.lyrics.timed ? 0.9 : line.now ? 1 : Math.max(0.16, 0.62 - line.away * 0.1)
                font.pixelSize: root.look.f(root.size)
                font.weight: line.now ? Font.Black : Font.Bold
                scale: line.now ? 1 + root.main.kick * 0.03 : 0.82
                Behavior on scale { NumberAnimation { duration: root.look.ms(420); easing.type: Easing.OutBack; easing.overshoot: root.look.over(1.6) } }
                Behavior on opacity { NumberAnimation { duration: root.look.ms(360) } }
                Behavior on color { ColorAnimation { duration: root.look.ms(300) } }
            }
            MouseArea {
                anchors.fill: parent
                enabled: root.clickable && root.lyrics.timed
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: {
                    hand.stop();
                    root.main.seek(line.modelData[0]);
                }
            }
        }
    }

    EmptyNote {
        anchors.centerIn: parent
        width: parent.width * 0.86
        visible: !root.has
        plugin: root.plugin
        busy: root.main.lyricsBusy && root.main.path !== ""
        icon: Icons.lyrics
        title: busy ? "" : root.main.path === "" ? root.plugin.t("nothing_playing", "Nothing playing")
            : root.lyrics.source === "offline" ? root.plugin.t("err_offline", "No internet connection")
            : root.lyrics.source === "silent" ? root.plugin.t("lyrics_silent", "This song has no words") : root.plugin.t("lyrics_none", "No lyrics for this song")
        more: busy || root.main.path === "" ? "" : root.lyrics.source === "off" ? root.plugin.t("lyrics_off", "Turn on “Find lyrics online” in the settings, or put a .lrc file beside the song.")
            : root.lyrics.source === "silent" ? root.plugin.t("lyrics_silent_more", "It is known as an instrumental.") : root.plugin.t("lyrics_none_more", "Put a .lrc file with the same name beside the song to add them.")
    }
}
