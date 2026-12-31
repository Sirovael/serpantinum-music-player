import QtQuick

// The words of the song on the desktop
WidgetBase {
    id: root

    plannedWidth: 420
    plannedHeight: 260
    minWidth: 200
    minHeight: 110
    maxWidth: 1400
    maxHeight: 900
    minAspect: 0.5
    maxAspect: 6
    property string align: "middle"      // or "left", "right"

    face: LyricsPane {
        plugin: root.plugin
        live: root.live
        size: Math.max(8, root.u(root.look.all.lyricsSize) * root.textSize / 100)
        align: root.align === "left" ? Text.AlignLeft : root.align === "right" ? Text.AlignRight : Text.AlignHCenter
        clickable: root.usable
    }
}
