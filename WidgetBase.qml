import QtQuick
import qs.sdk

// What all desktop widgets share: they watch the player only while they are seen, and scale with their size
Widget {
    id: root

    // The shell sets this to the opacity of the widget, and then only the card fades
    property real surfaceOpacity: 1
    property bool card: true            // settings of each widget, from here to hideIdle
    property string background: "player"
    property real textSize: 100
    property bool controls: true
    property string buttonSet: "few"     // or "all", and with "Hover" behind it only under the pointer
    property string click: "open"
    property string wheel: "none"
    property bool hideIdle: false

    // What Main.qml counts for it while it is seen: "watchers" know the place in the song and the sound,
    // "glances" only the place, "readers" the lyrics
    property var needs: ["watchers"]
    property bool library: false        // shows songs even before something was played

    readonly property var main: plugin ? plugin.main : null
    readonly property var look: main ? main.look : null
    readonly property bool live: visible && !previewMode && main !== null
    readonly property var song: main ? main.current : null
    readonly property bool playing: live && main.playing
    readonly property bool usable: live && !editing && shown > 0.5
    readonly property bool hovered: over.hovered
    readonly property bool moreControls: buttonSet.startsWith("all")
    readonly property bool showControls: controls && (!buttonSet.endsWith("Hover") || hovered || !usable)
    readonly property string title: song ? main.plain(song.title) : plugin.t("nothing_playing", "Nothing playing")
    readonly property string artist: song ? main.plain(song.artist) : plugin.t("nothing_playing_more", "Pick a song")
    property real plannedWidth: 400
    property real plannedHeight: 160
    readonly property real k: Math.max(0.5, Math.min(2.4, Math.min(width / plannedWidth, height / plannedHeight)))
    property real intro: 1
    property Component face: null
    readonly property color accentOwn: song && song.colour ? look.fit(Qt.color(song.colour)) : look.accent   // of the cover
    readonly property Item glassBackdropItem: surface.item ? surface.item.glassBackdropItem : null

    function u(value) { return value * k; }
    function clock(kind) {
        if (!song || kind === "none") return "";
        return kind === "left" ? "-" + main.clock(main.length - main.position) : main.clock(main.position) + " / " + main.clock(main.length);
    }

    function act() {
        if (!usable) return;
        if (click === "open") main.openPopup("");
        else if (click === "toggle") main.toggle();
        else if (click === "next") main.next();
    }

    property var _player: null
    property var _counted: []
    onLiveChanged: {
        _update();
        if (!live) return;
        if (library) main.start();
        appear.restart();
    }
    onNeedsChanged: _update()
    Component.onCompleted: _update()
    Component.onDestruction: _count([])

    function _update() { _count(live ? needs : []); }
    function _count(wanted) {
        if (wanted.join() === _counted.join()) return;
        const before = _counted, player = _player;
        _player = main;
        _counted = wanted;
        for (const what of wanted) main[what]++;
        for (const what of before) player[what]--;
    }

    // Hidden while nothing plays, when that is wanted. It stays visible for the shell, which places it.
    property real shown: hideIdle && live && !editing && !main.playing ? 0 : 1
    Behavior on shown { NumberAnimation { duration: root.look ? root.look.ms(500) : 0; easing.type: Easing.InOutQuad } }

    HoverHandler { id: over; enabled: root.live && !root.editing }
    WheelHandler {
        enabled: root.usable && root.wheel !== "none"
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property real turned: 0
        onWheel: event => {
            turned += event.angleDelta.y / 120;
            const steps = Math.trunc(turned);
            if (steps === 0) return;
            turned -= steps;
            if (root.wheel === "volume") root.main.setVolume(Math.max(0, Math.min(100, root.main.volume + steps * 5)));
            else if (steps < 0) root.main.next();
            else root.main.previous();
        }
    }

    NumberAnimation { id: appear; target: root; property: "intro"; from: 0; to: 1; duration: root.look ? root.look.ms(1100) : 0; easing.type: Easing.OutBack }

    Loader {
        id: surface
        anchors.fill: parent
        active: root.look !== null && root.card
        opacity: root.shown
        visible: opacity > 0.01
        sourceComponent: Surface {
            plugin: root.plugin
            shown: root.visible
            strength: root.surfaceOpacity
            baseColor: root.look.toned(root.look.surface0, 0.12)

            Backdrop {
                anchors.fill: parent
                radius: parent.radius
                kind: root.background === "player" ? root.look.all.backdrop : root.background
                plugin: root.plugin
                live: root.live
                intro: root.intro
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.look !== null
        opacity: root.shown
        visible: opacity > 0.01
        sourceComponent: root.face
    }
}
