import QtQuick
import Quickshell.Widgets
import qs.sdk
import qs.reusables

// A cassette: the reels turn, and the tape winds from the left one to the right one during the song
WidgetBase {
    id: root

    plannedWidth: 320
    plannedHeight: 204
    minWidth: 120
    minHeight: 76
    maxWidth: 1100
    maxHeight: 700
    minAspect: 1.3
    maxAspect: 1.9
    card: false
    controls: false
    buttonSet: "fewHover"
    needs: ["glances"]
    property string tone: "accent"      // or "cover", "dark", "light"
    property bool picture: true
    property bool words: true

    readonly property color shell: !look ? "black" : tone === "dark" ? "#26262d" : tone === "light" ? "#e9e6df" : tone === "cover" ? accentOwn : look.accent
    readonly property color ink: !look || look.light(shell) > 0.5 ? "#1b1b20" : "#f4f2ee"
    readonly property real part: main && main.length > 0 ? Math.min(1, main.position / main.length) : 0

    face: Item {
        id: all

        Rectangle {
            id: body
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height * 1.57)
            height: width / 1.57
            radius: width * 0.045
            color: Qt.alpha(root.shell, root.surfaceOpacity)
            scale: Math.max(0, 0.7 + 0.3 * root.intro)
            readonly property real w: width / 100
            Behavior on color { ColorAnimation { duration: root.look.ms(700) } }

            // The paper label, with the cover printed on it
            ClippingRectangle {
                id: label
                x: 6 * body.w
                y: 5 * body.w
                width: 88 * body.w
                height: 42 * body.w
                radius: 2.5 * body.w
                color: Qt.alpha(root.ink, 0.12)

                BoundedImage {
                    anchors.fill: parent
                    visible: root.picture && status === Image.Ready
                    source: root.picture ? root.main.coverOf(root.song) : ""
                    fillMode: Image.PreserveAspectCrop
                    opacity: 0.9
                }
                Rectangle {
                    width: parent.width
                    height: 15 * body.w
                    visible: root.words
                    color: Qt.alpha(root.look.base, 0.72)
                    WidgetText {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 3 * body.w
                        width: parent.width - 2 * x
                        widget: root
                        size: 5.6 * body.w
                    }
                }
            }

            // The window with the two reels
            ClippingRectangle {
                id: hole
                anchors.horizontalCenter: parent.horizontalCenter
                y: 23 * body.w
                width: 62 * body.w
                height: 20 * body.w
                radius: height / 2
                color: "#17171c"

                component Reel: Item {
                    id: reel
                    property real full: 0.5     // how much tape is on it
                    y: hole.height / 2
                    Rectangle {
                        anchors.centerIn: parent
                        width: (15 + 15 * Math.sqrt(reel.full)) * body.w
                        height: width
                        radius: width / 2
                        color: "#4a3529"
                    }
                    Cookie {
                        anchors.centerIn: parent
                        width: 13 * body.w
                        height: width
                        color: "#ece9e2"
                        form: [6, 0.13]
                        rotation: turn.angle
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 5 * body.w
                        height: width
                        radius: width / 2
                        color: "#17171c"
                    }
                }
                Reel { x: hole.height / 2; full: 1 - root.part }
                Reel { x: hole.width - hole.height / 2; full: root.part }
            }

            Item {
                id: turn
                property real angle: 0
                NumberAnimation on angle {
                    from: 360
                    to: 0
                    duration: Math.max(1500, Math.min(6000, root.look.turnTime))
                    loops: Animation.Infinite
                    running: root.live && root.look.moves
                    paused: running && !root.playing
                }
            }

            // The thicker part below, with its holes
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: 58 * body.w
                height: 10 * body.w
                topLeftRadius: 3 * body.w
                topRightRadius: 3 * body.w
                color: Qt.alpha(root.ink, 0.16)
                Row {
                    anchors.centerIn: parent
                    spacing: 9 * body.w
                    Repeater {
                        model: 4
                        Rectangle {
                            required property int index
                            width: (index % 3 === 0 ? 4 : 3) * body.w
                            height: width
                            radius: width / 2
                            color: Qt.alpha("#17171c", 0.75)
                        }
                    }
                }
            }
            TapHandler { enabled: root.usable; onTapped: root.act() }

            WidgetControls {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 33 * body.w - height / 2
                widget: root
                size: 18 * body.w
                room: 86 * body.w
            }
        }
    }
}
