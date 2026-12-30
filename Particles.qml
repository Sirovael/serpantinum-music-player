import QtQuick
import qs.sdk
import "Icons.js" as Icons

// Notes, hearts, stars or bubbles that drift up from the cover while it plays
Repeater {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property bool moving: false
    property real size: 100
    readonly property var glyphs: ({ "notes": Icons.note, "hearts": Icons.heart, "stars": Icons.star, "bubbles": Icons.dot })

    model: look.all.particles === "none" ? 0 : look.all.particleCount

    PluginIcon {
        id: bit
        required property int index
        property real t: 0
        readonly property real side: index % 2 ? -1 : 1
        readonly property real own: (index * 0.618) % 1        // spread evenly, but never in step

        text: root.glyphs[root.look.all.particles] || ""
        color: index % 3 === 2 ? root.look.second : root.look.accentText
        font.pixelSize: Math.max(1, root.size * (0.055 + 0.06 * own))
        x: root.size * (0.5 + side * (0.18 + 0.27 * own)) - width / 2 + Math.sin(t * 7 + index) * root.size * 0.045
        y: root.size * (0.46 - 0.5 * t) - height / 2
        rotation: Math.sin(t * 6 + index * 2) * 20
        opacity: Math.sin(t * Math.PI) * 0.85
        scale: 0.5 + 0.6 * t
        visible: opacity > 0.01

        SequentialAnimation {
            running: root.moving && root.look.moves
            loops: Animation.Infinite
            PauseAnimation { duration: 200 + bit.own * 3000 }
            NumberAnimation { target: bit; property: "t"; from: 0; to: 1; duration: Math.max(500, root.look.ms(3000 + bit.own * 1800)) }
            ScriptAction { script: bit.t = 0 }
            PauseAnimation { duration: 200 + (1 - bit.own) * 1500 }
            onRunningChanged: if (!running) bit.t = 0
        }
    }
}
