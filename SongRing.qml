import QtQuick

// How far the song is, as a line around a cover, in the shape of that cover
OutlineEffect {
    id: root

    property var widget: null
    property CookieCover target: null
    property real strong: 1
    readonly property var look: widget.look
    readonly property var main: widget.main

    kind: 2
    pieces: 200
    cookie: target.cookie
    degrees: target.turn
    tile: target.tile
    tileRadius: target.corner * target.scale
    side: target.width * target.scale
    thick: Math.max(1, target.width * 0.014 * strong)
    gap: target.width * 0.02 + thick
    progress: main.length > 0 ? Math.min(1, main.position / main.length) : 0
    Behavior on progress { enabled: root.widget.live; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    dim: 0.2
    tint: look.accentText
    tip: look.text
}
