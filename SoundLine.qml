import QtQuick

// The sound as bars or as a wave along the bottom of a card
Loader {
    id: root

    property var plugin: null
    readonly property var look: plugin.main.look
    property bool live: true

    active: look.all.vis === "bars" || look.all.vis === "wave"

    sourceComponent: SoundBars {
        plugin: root.plugin
        live: root.live
        wave: root.look.all.vis === "wave"
        tall: Math.min(root.height, root.height * 0.62 * root.look.all.visStrength / 100)
        strength: 0.55
    }
}
