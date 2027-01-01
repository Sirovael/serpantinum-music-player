import QtQuick
import qs.sdk
import qs.reusables
import "Icons.js" as Icons

BarFace {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property var look: main ? main.look : null
    readonly property var all: look ? look.all : ({})
    readonly property var song: main ? main.current : null
    readonly property bool playing: main !== null && main.playing
    readonly property bool gone: all.barHide === true && song === null && !isPreview

    tooltip: main && main.opened > 0 ? "" : song ? song.title + (song.artist ? " – " + song.artist : "") : plugin ? plugin.t("tooltip", "Click to open the music player") : ""
    padding: gone ? 0 : s(12)
    visible: !gone

    signal hop()

    onClicked: {
        hop();
        if (!main) return;
        main.anchor = screenAnchorFor(root);
        togglePopup(all.size);
    }
    onMiddleClicked: run(all.barMiddle)
    onRightClicked: run(all.barRight)
    onScrolled: delta => {
        if (!main || all.barScroll === "none") return;
        if (all.barScroll === "songs") {
            if (!pause.running) delta > 0 ? main.previous() : main.next();
            pause.restart();
            return;
        }
        volumeWheel.feed(delta);
    }
    onSongChanged: if (!isPreview) hop()

    // One turn of the wheel is one song, although a touchpad sends many small ones
    Timer { id: pause; interval: 350 }

    // The small steps of a touchpad add up to one full step of the wheel
    WheelStepper {
        id: volumeWheel
        onStepped: step => {
            const volume = Math.max(0, Math.min(100, root.main.volume + step * 5));
            root.main.setVolume(volume);
            root.plugin.osd.show({ "icon": Icons.volume, "title": root.plugin.t("volume", "Player volume"), "value": volume, "onMoved": value => root.main.setVolume(Math.round(value)) });
        }
    }

    function run(what) {
        if (!main || isPreview) return;
        main.anchor = screenAnchorFor(root);
        if (what === "toggle") main.toggle();
        else if (what === "next") main.next();
        else if (what === "love") main.love(main.current);
        else if (what === "mini") togglePopup("mini");
        else if (what === "settings") main.openTab("settings");
    }

    HoverHandler {
        id: over
        enabled: !root.isPreview
    }

    Loader {
        active: root.look !== null && !root.gone
        sourceComponent: face
    }

    Component {
        id: face

        Grid {
            id: grid
            columns: root.isVertical ? 1 : 5
            spacing: root.s(7)
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter

            // The bar needs to know how far the song is only when it shows that
            readonly property bool watching: root.playing && root.barShown && root.all.barProgress === true
            property bool _counted: false
            onWatchingChanged: count()
            Component.onCompleted: count()
            Component.onDestruction: if (_counted) root.main.glances--
            function count() {
                if (watching === _counted) return;
                _counted = watching;
                root.main.glances += watching ? 1 : -1;
            }

            component Small: PluginIcon {
                id: small
                property bool shown: root.song !== null && (root.all.barButtons === "always" || (root.all.barButtons === "hover" && over.hovered))
                property real presence: shown ? 1 : 0
                signal tapped()
                Behavior on presence { NumberAnimation { duration: root.look.ms(300); easing.type: Easing.OutBack } }
                visible: presence > 0.02
                width: root.isVertical ? implicitWidth : implicitWidth * Math.min(1, presence)
                scale: presence * (smallArea.pressed ? 0.8 : smallArea.containsMouse ? 1.2 : 1)
                color: smallArea.containsMouse ? root.look.accentText : root.look.text
                font.pixelSize: root.s(16)
                MouseArea {
                    id: smallArea
                    anchors.fill: parent
                    anchors.margins: -root.s(3)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: small.tapped()
                }
            }

            Item {
                width: root.s(root.all.barProgress === true && root.song !== null ? 28 : 22)
                height: root.s(22)

                // How far the song is, as a line around the cover
                Loader {
                    anchors.centerIn: parent
                    width: root.s(30)
                    height: width
                    active: root.all.barProgress === true && root.song !== null
                    sourceComponent: OutlineEffect {
                        kind: 2
                        pieces: 120
                        cookie: cover.cookie
                        degrees: cover.turn
                        tile: cover.tile
                        tileRadius: Math.max(root.look.radius, cover.width * 0.07) * cover.scale
                        side: cover.width * cover.scale
                        gap: root.s(2.6)
                        thick: root.s(0.9)
                        progress: root.main.length > 0 ? Math.min(1, root.main.position / root.main.length) : 0
                        Behavior on progress { enabled: !root.isPreview; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                        dim: 0.2
                        tint: root.look.accentText
                        tip: root.look.text
                    }
                }
                CookieCover {
                    id: cover
                    anchors.centerIn: parent
                    width: root.s(22)
                    height: width
                    plugin: root.plugin
                    source: root.main.coverOf(root.song)
                    tile: root.look.all.coverStyle === "tile"
                    turning: over.hovered
                    turnTime: 5000
                    form: over.hovered ? [5, 0.1] : root.playing ? [8, 0.07] : [6, 0.06]
                    scale: (over.hovered ? 1.1 : 1) * (root.all.barProgress === true && root.song ? 0.88 : 1)
                    Behavior on scale { NumberAnimation { duration: root.look.ms(320); easing.type: Easing.OutBack } }

                    Connections {
                        target: root
                        function onHop() { hopping.restart(); }
                    }
                    SequentialAnimation {
                        id: hopping
                        NumberAnimation { target: cover; property: "spin"; from: 0; to: 180; duration: root.look.ms(620); easing.type: Easing.OutBack }
                        ScriptAction { script: cover.spin = 0 }
                    }
                }
            }

            SlidingText {
                visible: !root.isVertical && width > 1
                look: root.look
                width: root.song && root.all.barShow !== "cover" ? Math.min(implicitWidth, root.s(root.all.barWidth)) : 0
                Behavior on width { enabled: !root.isPreview; NumberAnimation { duration: root.look.ms(420); easing.type: Easing.OutQuart } }
                text: !root.song ? "" : root.main.plain(root.song.title + (root.all.barShow === "both" && root.song.artist ? " – " + root.song.artist : ""))
                live: root.playing || over.hovered
                way: root.main.way
                color: root.look.text
                font.family: root.plugin.theme.fontFamily
                font.pixelSize: root.s(12.5)
                font.bold: true
            }

            Loader {
                active: root.all.barVis === true && root.playing && !root.isVertical
                visible: active
                width: root.s(34)
                height: root.s(18)
                sourceComponent: SoundBars {
                    plugin: root.plugin
                    small: true
                    count: 7
                    live: root.barShown
                }
            }

            Small {
                text: root.playing ? Icons.pause : Icons.play
                onTapped: root.main.toggle()
            }
            Small {
                text: Icons.next
                onTapped: root.main.next()
            }
        }
    }
}
