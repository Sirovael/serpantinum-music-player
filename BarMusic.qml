import QtQuick
import qs.sdk

// The bar button: the plugin's own, or one that looks like Serpantinum's media module
BarFace {
    id: root

    readonly property var main: plugin ? plugin.main : null
    readonly property string style: main && main.look ? String(main.look.all.barStyle) : ""
    readonly property var inner: face.item

    // what the bar asks of a module comes from the chosen face
    readonly property real targetLength: !inner ? 0 : inner.targetLength !== undefined ? inner.targetLength : isVertical ? inner.implicitHeight : inner.implicitWidth
    readonly property bool isFaceVisible: !inner || inner.isFaceVisible === undefined || inner.isFaceVisible
    implicitWidth: inner ? inner.implicitWidth : 0
    implicitHeight: inner ? inner.implicitHeight : 0

    function load() {
        if (style !== "") face.setSource(style === "serpantinum" ? "BarSerpantinum.qml" : "BarClassic.qml", { "plugin": plugin, "module": module });
    }
    onStyleChanged: load()
    Component.onCompleted: load()

    Loader {
        id: face
        width: root.width
        height: root.height
    }
}
