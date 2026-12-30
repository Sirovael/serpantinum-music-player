import QtQuick

// The sound as bars or as a wave on a straight line, with the low notes in the middle
Item {
    id: root

    property var plugin: null
    readonly property var main: plugin.main
    readonly property var look: main.look
    property bool live: true
    property bool wave: false
    property bool small: false          // a few bars beside a song: low notes left, no dots or glow
    property int count: small ? 4 : look.all.visCount
    property real tall: height
    property real fill: 0.62            // how much of the width the bars take up
    property real strength: 1           // opacity
    readonly property bool active: live && main.playing
    readonly property color high: look.dark ? Qt.lighter(look.second, 1.15) : look.second
    property bool _counted: false

    // The sound is only analysed while something shows it
    onActiveChanged: _count()
    Component.onCompleted: _count()
    Component.onDestruction: if (_counted) main.listeners--
    function _count() {
        if (active === _counted) return;
        _counted = active;
        main.listeners += active ? 1 : -1;
    }

    opacity: active ? strength : 0
    Behavior on opacity { NumberAnimation { duration: 320 } }

    component Flat: OutlineEffect {
        anchors.fill: parent
        straight: true
        side: root.width
        sound: root.main.sound
        spread: root.small ? 0.5 : 1
        shift: root.small ? 0 : 0.5
        punch: root.small ? 0 : Math.min(1, root.main.kick)
        edge: root.small ? 0 : 0.12
        tint: root.look.accentText
        tip: root.high
    }

    Flat {
        visible: root.wave
        kind: 1
        thick: 0
        reach: root.tall
        dim: 0.26
        spread: 2
        shift: 0
        tint: root.high
    }
    Flat {
        visible: root.wave
        kind: 1
        thick: 1.2
        reach: root.tall * 0.86
        dim: 0.4
    }
    Flat {
        id: bars
        visible: !root.wave
        count: root.count
        thick: Math.max(1, root.width / root.count * root.fill / 2)
        reach: Math.max(1, root.tall / 1.15 - 2 * thick - (dots.visible ? 5.5 * dots.thick : 0))
        glow: !root.small && root.look.all.visGlow ? Math.min(12, root.width / root.count * 0.8) : 0
        dim: root.small ? 0.8 : 0.35
    }
    Flat {
        id: dots
        visible: !root.wave && !root.small && root.look.all.visPeaks === true
        kind: 3
        count: root.count
        thick: Math.min(3, bars.thick * 0.7)
        gap: Math.max(0, 2 * (bars.thick - thick))
        reach: bars.reach
        levels0: root.main.sound ? root.main.sound.peaks0 : silence
        levels1: root.main.sound ? root.main.sound.peaks1 : silence
    }
}
