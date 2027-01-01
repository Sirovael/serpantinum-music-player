// The "media" bar button style: cover, title over time, and the controls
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

    function clock(seconds) {
        const whole = Math.max(0, Math.floor(seconds));
        return Math.floor(whole / 60) + ":" + String(whole % 60).padStart(2, "0");
    }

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

    // A media strip: picture, title over artist and time, then the three controls
    Component {
        id: face

        Grid {
            columns: root.isVertical ? 1 : 4
            spacing: root.s(10)
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter

            // the position is only worked out while someone shows it
            readonly property bool watching: root.playing && root.barShown && (!root.isVertical || root.all.barProgress === true)
            property bool counted: false
            function count() {
                if (watching === counted) return;
                counted = watching;
                root.main.glances += watching ? 1 : -1;
            }
            onWatchingChanged: count()
            Component.onCompleted: count()
            Component.onDestruction: if (counted) root.main.glances--

            component Control: Rectangle {
                id: control
                property string icon: ""
                property bool strong: false
                signal tapped()

                width: root.s(strong ? 26 : 22)
                height: width
                radius: width / 2
                color: strong ? root.look.accentText : "transparent"
                opacity: root.song ? 1 : 0.4
                scale: press.pressed ? 0.85 : press.containsMouse ? 1.12 : 1
                Behavior on scale { NumberAnimation { duration: root.look.ms(200); easing.type: Easing.OutBack } }

                PluginIcon {
                    anchors.centerIn: parent
                    text: control.icon
                    color: control.strong ? root.look.surface0 : press.containsMouse ? root.look.accentText : root.look.text
                    font.pixelSize: root.s(14)
                }
                MouseArea {
                    id: press
                    anchors.fill: parent
                    enabled: root.song !== null && !root.isPreview
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: control.tapped()
                }
            }

            Item {
                width: root.s(root.all.barProgress === true && root.song !== null ? 34 : 28)
                height: root.s(28)

                // How far the song is, as a line around the cover
                Loader {
                    anchors.centerIn: parent
                    width: root.s(36)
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
                    width: root.s(28)
                    height: width
                    plugin: root.plugin
                    source: root.main.coverOf(root.song)
                    tile: false
                    turning: over.hovered
                    turnTime: 5000
                    form: root.main.barForm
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

            Column {
                id: words
                visible: !root.isVertical && root.all.barShow !== "cover"
                width: Math.min(Math.max(title.implicitWidth, under.implicitWidth), root.s(root.all.barWidth))

                SlidingText {
                    id: title
                    look: root.look
                    width: words.width
                    text: root.song ? root.main.plain(root.song.title) : root.plugin.t("bar_idle", "Nothing playing")
                    live: root.playing
                    way: root.main.way
                    color: root.look.text
                    font.family: root.plugin.theme.fontFamily
                    font.pixelSize: root.s(11.5)
                    font.bold: true
                }
                PluginText {
                    id: under
                    visible: root.song !== null
                    width: words.width
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    color: root.look.sub
                    font.pixelSize: root.s(9.5)
                    text: !root.song ? "" : [root.clock(root.main.position) + " / " + root.clock(root.main.length),
                                             root.all.barShow === "both" ? root.main.plain(root.song.artist || "") : ""].filter(part => part).join("  ·  ")
                }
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

            Grid {
                columns: root.isVertical ? 1 : 3
                spacing: root.s(3)
                visible: root.all.barButtons === "always" || (root.all.barButtons === "hover" && over.hovered)
                horizontalItemAlignment: Grid.AlignHCenter
                verticalItemAlignment: Grid.AlignVCenter

                Control {
                    visible: !root.isVertical
                    icon: Icons.previous
                    onTapped: root.main.previous()
                }
                Control {
                    strong: true
                    icon: root.playing ? Icons.pause : Icons.play
                    onTapped: root.main.toggle()
                }
                Control {
                    visible: !root.isVertical
                    icon: Icons.next
                    onTapped: root.main.next()
                }
            }
        }
    }
}
