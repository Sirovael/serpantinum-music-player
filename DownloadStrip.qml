import QtQuick
import QtQuick.Layouts
import qs.sdk
import qs.reusables
import "Icons.js" as Icons

// What is downloading, on every page and for searches that are long gone. It fills up like the rows do.
Card {
    id: root

    property var main: null
    property bool live: true
    readonly property var busy: main.busyJobs
    readonly property var failed: main.failedJobs
    readonly property bool wanted: busy.length + failed.length > 0
    property real reveal: wanted ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: root.look.ms(480); easing.type: Easing.OutBack; easing.overshoot: root.look.over(1) } }

    // Kept while the strip closes
    property string line: ""
    readonly property string _line: busy.length === 1 ? busy[0].title : busy.length > 1 ? plugin.t("downloading", "{count} downloads").replace("{count}", busy.length)
        : failed.length === 1 ? plugin.t("download_failed_one", "1 download didn't work") + (failed[0].title ? " · " + failed[0].title : "")
        : failed.length > 1 ? plugin.t("download_failed", "{count} downloads didn't work").replace("{count}", failed.length) : ""
    on_LineChanged: if (_line !== "") line = _line
    Component.onCompleted: line = _line

    implicitHeight: plugin.s(38) * Math.max(0, reveal)
    visible: reveal > 0.02
    opacity: Math.min(1, reveal)
    scale: 0.8 + 0.2 * reveal
    clip: true

    Loader {
        anchors.fill: parent
        property real level: root.busy.length > 0 ? Math.max(0.03, root.main.batchProgress) : 0
        Behavior on level { NumberAnimation { duration: root.look.ms(480); easing.type: Easing.OutCubic } }
        active: root.busy.length > 0 && root.visible
        sourceComponent: FluidWave {
            radius: root.radius
            fillLevel: parent ? parent.level : 0
            waveAmp: Math.min(root.plugin.s(6), root.width * Math.min(fillLevel, 1 - fillLevel) * 0.5)
            vertical: 0
            color1: Qt.alpha(root.look.accent, 0.24)
            color2: Qt.alpha(root.look.accent, 0.5)
            NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 900; loops: Animation.Infinite; running: root.live && root.look.moves }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: root.plugin.s(12)
        anchors.rightMargin: root.plugin.s(5)
        spacing: root.plugin.s(10)

        PluginIcon {
            text: root.busy.length > 0 ? Icons.download : Icons.alert
            color: root.busy.length > 0 ? root.look.accentText : root.look.red
            font.pixelSize: root.look.f(16)
        }
        PluginText {
            Layout.fillWidth: true
            text: root.line
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.pixelSize: root.look.f(12)
            font.weight: Font.Bold
        }
        PluginText {
            visible: root.busy.length > 0
            text: Math.round(root.main.batchProgress * 100) + "%"
            color: root.look.accentText
            font.pixelSize: root.look.f(11.5)
            font.weight: Font.Bold
        }
        Chip {
            plugin: root.plugin
            visible: root.busy.length === 0 && root.failed.length > 0
            size: root.plugin.s(26)
            textSize: 10.5
            icon: Icons.repeat
            text: root.plugin.t("retry", "Try again")
            onClicked: root.main.retryFailed()
        }
        TileButton {
            plugin: root.plugin
            size: Math.round(root.plugin.s(28))
            icon: Icons.close
            onClicked: root.busy.length > 0 ? root.main.cancelAll() : root.main.forgetFailed()
        }
    }
}
