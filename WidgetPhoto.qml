import QtQuick
import qs.sdk
import qs.reusables
import "Icons.js" as Icons

// The cover as an instant photo, with the song written below it
WidgetBase {
    id: root

    plannedWidth: 220
    plannedHeight: 266
    minWidth: 80
    minHeight: 96
    maxWidth: 800
    maxHeight: 960
    minAspect: 0.6
    maxAspect: 1.2
    card: false
    controls: false
    buttonSet: "fewHover"
    needs: controls ? ["watchers"] : []
    property string paper: "white"      // or "dark", "theme", "cover"
    property bool words: true

    readonly property color sheet: !look ? "white" : paper === "dark" ? "#1d1d22" : paper === "theme" ? look.surface0 : paper === "cover" ? accentOwn : "#f6f3ec"

    face: Item {
        Rectangle {
            id: photo
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height / 1.21)
            height: width * 1.21
            radius: width * 0.02
            color: Qt.alpha(root.sheet, root.surfaceOpacity)
            scale: Math.max(0, 0.7 + 0.3 * root.intro)
            Behavior on color { ColorAnimation { duration: root.look.ms(700) } }

            Rectangle {
                id: frame
                x: parent.width * 0.06
                y: x
                width: parent.width - 2 * x
                height: width
                color: root.look.accent
                clip: true

                PluginIcon {
                    anchors.centerIn: parent
                    text: Icons.note
                    color: root.look.ink
                    font.pixelSize: Math.max(1, frame.width * 0.4)
                }
                BoundedImage {
                    anchors.fill: parent
                    source: root.main.coverOf(root.song)
                    fillMode: Image.PreserveAspectCrop
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: root.look.ms(900); easing.type: Easing.InOutQuad } }
                }
                TapHandler { enabled: root.usable; onTapped: root.act() }
                WidgetControls {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: frame.height * 0.06
                    widget: root
                    size: frame.width * 0.24
                    room: frame.width * 0.92
                }
            }
            Column {
                visible: root.words
                x: frame.x
                y: frame.y + frame.height
                width: frame.width
                height: photo.height - y
                topPadding: photo.height * 0.018
                readonly property color ink: root.look.light(root.sheet) > 0.5 ? "#26262b" : "#f3f1ec"
                component Written: PluginText {
                    width: frame.width
                    horizontalAlignment: Text.AlignHCenter
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    color: parent.ink
                }
                Written {
                    text: root.song ? root.song.title : root.plugin.t("nothing_playing", "Nothing playing")
                    font.pixelSize: Math.max(7, photo.width * 0.072 * root.textSize / 100)
                    font.weight: Font.Bold
                }
                Written {
                    text: root.song ? root.song.artist : ""
                    opacity: 0.7
                    font.pixelSize: Math.max(6, photo.width * 0.054 * root.textSize / 100)
                }
            }
        }
    }
}
