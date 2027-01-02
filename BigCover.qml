import QtQuick
import qs.reusables

// The cover of the song that plays: a shape, a record or a tile. It moves with the music, can have the
// sound around it, and whirls into a new shape when the song changes.
Item {
    id: root

    property var plugin: null
    property var main: plugin.main
    readonly property var look: main.look
    property bool live: true
    property real intro: 1

    readonly property bool moving: live && main.playing
    readonly property string style: look.all.coverStyle
    readonly property string wanted: main.coverOf(main.current)
    readonly property string songPath: main.path
    readonly property real side: Math.min(width, height)
    readonly property bool ringed: look.all.vis === "ring" || look.all.vis === "ringwave"
    property real room: 1.1         // how far the bars may reach, as a part of the width
    // High bars make the cover smaller, so they don't leave the card
    readonly property real coverSide: Math.min(side * 0.84 * look.all.coverSize / 100,
        ringed ? side * room * (style === "tile" ? 0.93 : 1) / (1.09 + 0.33 * look.all.visStrength / 100) : side)
    property string source: ""
    property int kind: 0
    property real whirl: 0
    property real shrink: 1
    property real rest: moving ? 1 : 0.95
    Behavior on rest { SpringAnimation { spring: 5.2; damping: 0.35; mass: 0.75; epsilon: 0.001 } }
    readonly property var form: look.form(kind)

    readonly property var still: [form[0], form[1] * 0.55]     // calmer while nothing plays

    // The outline of the cover as it is right now, for what is drawn around it. A record is round.
    readonly property Item cookie: style === "shape" && cover.item ? cover.item.cookie : null
    readonly property real turn: style === "shape" && cover.item ? cover.item.turn : 0

    Component.onCompleted: source = wanted

    onSongPathChanged: {
        if (!live || !look.moves) source = wanted;
        else change.restart();
    }
    onWantedChanged: if (!change.running) source = wanted

    SequentialAnimation {
        id: change
        ParallelAnimation {
            NumberAnimation { target: root; property: "shrink"; to: 0.72; duration: root.look.ms(190); easing.type: Easing.InBack }
            NumberAnimation { target: root; property: "whirl"; to: root.main.way * 70; duration: root.look.ms(190); easing.type: Easing.InCubic }
        }
        ScriptAction {
            script: {
                root.source = root.wanted;
                root.kind++;
            }
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "shrink"; to: 1; duration: root.look.ms(720); easing.type: Easing.OutBack; easing.overshoot: root.look.over(2.2) }
            NumberAnimation { target: root; property: "whirl"; to: root.main.way * 360; duration: root.look.ms(900); easing.type: Easing.OutQuart }
        }
        ScriptAction { script: root.whirl = 0 }
    }

    // The soft second shape that turns the other way behind the cover. With the sound around the cover
    // SoundRing.qml has its own, which moves with it.
    Loader {
        anchors.centerIn: parent
        active: root.look.all.halo === true && !root.ringed
        width: root.coverSide * 1.08
        height: width
        scale: root.shrink * Math.max(0, root.intro) * root.rest * (root.moving ? 1.05 + root.main.kick * 0.09 : 0.98)

        sourceComponent: Cookie {
            readonly property var own: root.style === "shape" ? root.form : root.style === "vinyl" ? [18, 0.02] : [4, 0.05]
            color: Qt.alpha(root.look.accent, 0.24)
            form: root.moving ? [own[0], own[1] + (own[1] < 0 ? -0.035 : 0.035)] : [own[0], own[1] * 0.4]

            RotationAnimation on rotation {
                running: root.moving && root.visible && root.look.moves
                loops: Animation.Infinite
                from: 360
                to: 0
                duration: Math.max(2000, root.look.turnTime * 1.3)
            }
        }
    }

    Item {
        anchors.centerIn: parent
        width: root.coverSide
        height: width
        // The kick already rises and fades smoothly. A spring on top of it would come too late.
        scale: root.rest * (root.moving ? 1 + root.main.kick * 0.06 : 1) * root.shrink * Math.max(0, 0.55 + 0.45 * root.intro)
        opacity: Math.max(0, Math.min(1, root.intro * 1.3))

        Loader {
            anchors.fill: parent
            active: root.ringed && root.live
            sourceComponent: SoundRing {
                plugin: root.plugin
                active: root.moving
                cookie: root.cookie
                tile: root.style === "tile"
                degrees: root.turn
            }
        }

        Loader {
            id: cover
            anchors.fill: parent
            sourceComponent: root.style === "vinyl" ? record : picture
        }
    }

    Component {
        id: picture
        CookieCover {
            plugin: root.plugin
            source: root.source
            tile: root.style === "tile"
            turning: root.moving && root.look.all.spin === true
            turnTime: root.look.turnTime
            form: root.moving ? root.form : root.still
            spin: root.whirl + (1 - root.intro) * -140
        }
    }

    Component {
        id: record
        Vinyl {
            plugin: root.plugin
            source: root.source
            turning: root.moving && root.look.all.spin === true
            turnTime: root.look.turnTime
            spin: root.whirl + (1 - root.intro) * -140
        }
    }

    Item {
        anchors.centerIn: parent
        width: root.side
        height: root.side
        Particles {
            plugin: root.plugin
            size: root.side
            moving: root.moving && root.visible
        }
    }
}
