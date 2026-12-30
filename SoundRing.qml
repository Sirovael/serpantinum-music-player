import QtQuick

// The sound around a cover, in the shape of that cover. From back to front: rings that run outwards on a
// kick, a soft halo that breathes, the bars or waves, and dots that show how high the bars just were.
Item {
    id: root

    property var plugin: null
    readonly property var main: plugin.main
    readonly property var look: main.look
    property bool active: false
    property Item cookie: null
    property real side: Math.min(width, height)
    property bool tile: false
    property real degrees: 0
    readonly property bool wave: look.all.vis === "ringwave"
    readonly property real tall: side * 0.15 * look.all.visStrength / 100
    readonly property color high: look.dark ? Qt.lighter(look.second, 1.15) : look.second

    component Around: OutlineEffect {
        anchors.fill: parent
        cookie: root.cookie
        tile: root.tile
        tileRadius: Math.max(root.look.radius, root.side * 0.07)     // as in CookieCover.qml
        degrees: root.degrees
        side: root.side
        sound: root.main.sound
        punch: root.active ? Math.min(1, root.main.kick) : 0
        tint: root.look.accentText
        tip: root.high
    }

    Repeater {
        id: rings
        model: root.active && root.look.effects && root.look.all.visRipples ? 3 : 0
        Around {
            id: ring
            property real age: 1
            property real power: 0
            function go(strength) {
                power = strength;
                grow.restart();
            }
            visible: age < 1
            kind: 2
            pieces: 160
            progress: 1
            punch: 0
            side: root.side * (1.1 + 0.34 * age)
            thick: Math.max(0.6, root.side * 0.011 * (1 - 0.6 * age))
            opacity: (1 - age) * 0.75 * power
            NumberAnimation on age { id: grow; running: false; from: 0; to: 1; duration: Math.max(300, root.look.ms(620)); easing.type: Easing.OutQuad }
        }
    }
    Connections {
        target: root.main.sound
        enabled: root.active && rings.count > 0
        property int next: 0
        function onBeatsChanged() {
            if (root.look.beat <= 0) return;
            const ring = rings.itemAt(next);
            next = (next + 1) % rings.count;
            if (ring) ring.go(Math.min(1, root.main.sound.strength));
        }
    }

    // The halo is always there; the sound only pushes it out
    Around {
        visible: root.look.all.halo === true
        kind: 1
        gap: root.side * 0.045
        thick: 0
        reach: root.tall * 0.75
        dim: 0.24
        tint: root.look.accent
        tip: root.look.accent
    }

    Item {
        anchors.fill: parent
        opacity: root.active ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 320 } }

        Around {
            visible: root.wave
            kind: 1
            thick: 0
            gap: root.side * 0.012
            reach: root.tall * 1.15
            dim: 0.3
            spread: 2
            shift: 0.25
            tint: root.high
        }
        Around {
            visible: root.wave
            kind: 1
            thick: Math.max(0.9, root.side * 0.006)
            reach: root.tall
            dim: 0.42
        }

        Around {
            id: bars
            visible: !root.wave
            // The same number of bars on every bump, so the ring is as even as the shape
            readonly property real step: Math.max(2, bumps.y * 2)
            count: Math.max(3, Math.round(root.look.all.visCount / step)) * step
            gap: root.side * 0.02
            thick: Math.max(1, Math.min(root.side * 0.0155, root.side * 0.72 / count))
            reach: root.tall
            glow: root.look.all.visGlow ? root.side * 0.045 : 0
            dim: 0.4
        }
        Around {
            visible: !root.wave && root.look.all.visPeaks === true
            kind: 3
            count: bars.count
            gap: bars.gap
            thick: bars.thick * 0.8
            reach: bars.reach
            levels0: root.main.sound ? root.main.sound.peaks0 : silence
            levels1: root.main.sound ? root.main.sound.peaks1 : silence
        }
    }
}
