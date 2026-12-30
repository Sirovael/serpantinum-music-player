import QtQuick
import qs.sdk

// A button with text that follows the look. `accent` gives it the main colour.
PluginButton {
    property var owner: null
    readonly property var look: owner.main.look
    property bool accent: false

    accentColor: accent ? look.accent : look.surface1
    textColor: accent ? look.ink : look.text
    bgOpacity: accent ? 1 : look.see
    cornerRadius: look.radius
    textFontSize: look.f(12)
}
