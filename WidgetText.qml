import QtQuick

// Title and artist for the widgets
Column {
    id: root

    property var widget: null
    property real size: widget.u(18)
    property int align: Text.AlignLeft

    SlidingText {
        width: parent.width
        look: root.widget.look
        text: root.widget.title
        live: root.widget.live && root.widget.main.playing     // a long title scrolls only while it plays
        way: root.widget.main.way
        horizontalAlignment: root.align
        color: root.widget.look.text
        font.family: root.widget.plugin.theme.fontFamily
        font.pixelSize: Math.max(8, root.size * root.widget.textSize / 100)
        font.weight: Font.Black
    }
    SlidingText {
        width: parent.width
        look: root.widget.look
        text: root.widget.artist
        live: root.widget.live && root.widget.main.playing     // a long title scrolls only while it plays
        way: root.widget.main.way
        travel: 46
        horizontalAlignment: root.align
        color: root.widget.look.sub
        font.family: root.widget.plugin.theme.fontFamily
        font.pixelSize: Math.max(7, root.size * 0.7 * root.widget.textSize / 100)
    }
}
