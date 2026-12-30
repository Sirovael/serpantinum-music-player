import QtQuick
import "Options.js" as Options

// Turns the settings into colours, sizes and motion. Every part of the player asks this and not the theme,
// so one change is seen everywhere at once.
Item {
    id: root

    property var plugin: null
    property string coverColour: ""     // of the song that plays

    readonly property var theme: plugin.theme
    property var _live: ({})            // changed here, and not saved by the shell yet
    readonly property var all: Object.assign({}, Options.defaults, plugin.settings || {}, _live)
    readonly property string look: Options.lookOf(all)

    function set(key, value) {
        const next = {};
        next[key] = value;
        setAll(next);
    }

    function setAll(values) {
        _live = Object.assign({}, _live, values);
        saving.restart();
        settled.stop();
    }

    function wear(id) { setAll(Options.lookValues(id)); }
    function surprise() { setAll(Options.surprise()); }

    function reset(sectionId) {
        const values = {};
        for (const section of Options.sections)
            if (section.id === sectionId) for (const option of section.options) values[option.key] = option.initial;
        setAll(values);
    }

    function save() {
        saving.stop();
        for (const key in _live) if (plugin.setting(key, Options.defaults[key]) !== _live[key]) plugin.setSetting(key, _live[key]);
        settled.restart();
    }

    // Sliders send many values; the settings file only needs the last one
    Timer { id: saving; interval: 350; onTriggered: root.save() }
    Timer { id: settled; interval: 1500; onTriggered: root._live = ({}) }
    Component.onDestruction: if (saving.running) save()

    // ---- colours

    readonly property bool glass: theme.liquidGlass
    readonly property bool dark: glass || light(theme.base) < 0.5

    function light(c) { return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b; }

    // A colour from a cover, made bright enough for a dark theme and dark enough for a light one
    function fit(c) {
        const strong = c.hslSaturation;
        return Qt.hsla(Math.max(0, c.hslHue), strong < 0.08 ? 0.06 : Math.max(0.5, Math.min(0.88, strong)), dark ? 0.76 : 0.36, 1);
    }

    readonly property color _accent: {
        const wanted = String(all.accent);
        if (wanted === "cover") return coverColour !== "" ? fit(Qt.color(coverColour)) : theme.mauve;
        if (wanted.charAt(0) === "#") return wanted;
        return theme.accentNames.indexOf(wanted) >= 0 ? theme[wanted] : theme.mauve;
    }
    property color accent: _accent
    Behavior on accent { enabled: root.moves; ColorAnimation { duration: 800; easing.type: Easing.OutCubic } }

    readonly property color ink: Math.abs(light(theme.crust) - light(accent)) > 0.35 ? theme.crust : light(accent) > 0.5 ? "#15151b" : "#ffffff"
    // For text and thin shapes, which must stand out from the background. Liquid glass is dark behind them,
    // whatever the theme is.
    readonly property color accentText: dark ? (light(accent) < 0.42 ? fit(accent) : accent) : light(accent) > 0.6 ? fit(accent) : accent
    readonly property color second: Qt.hsva((Math.max(0, accent.hsvHue) + 0.11) % 1, accent.hsvSaturation, accent.hsvValue, 1)
    readonly property color strong: Qt.hsva(Math.max(0, accent.hsvHue), Math.min(1, accent.hsvSaturation * 1.5 + (accent.hsvSaturation > 0.05 ? 0.35 : 0)), 0.78, 1)
    readonly property color text: theme.text
    readonly property color sub: theme.subtext0
    readonly property color red: theme.red

    // With an accent of its own the player tints its greys a little, as the shell does with its theme
    readonly property real _own: _accent === theme.mauve || String(all.accent) === "theme" ? 0 : 0.07
    readonly property color base: toned(theme.base, _own * 0.6)
    readonly property color surface0: toned(theme.surface0, _own)
    readonly property color surface1: toned(theme.surface1, _own)
    readonly property color surface2: toned(theme.surface2, _own)
    readonly property color panel: toned(theme.base, all.tint / 100)
    readonly property color chosen: toned(theme.surface0, glass ? 0.7 : 0.24)
    function toned(c, amount) { return Qt.tint(c, Qt.alpha(accent, amount)); }

    readonly property real see: all.ownOpacity ? all.opacity / 100 : theme.elementOpacity
    readonly property real buttonSee: glass ? 1 : see
    readonly property real radius: all.ownRadius ? all.radius : theme.borderRadius

    // ---- sizes and motion

    function f(size) { return Math.max(6, Math.round(plugin.s(size) * all.textSize / 100)); }
    readonly property real rowScale: all.rows === "compact" ? 0.8 : all.rows === "roomy" ? 1.24 : 1

    readonly property bool moves: all.motion === true
    readonly property bool effects: moves && all.effects === true
    readonly property real beat: moves && all.beat ? all.beatStrength / 100 : 0
    readonly property int turnTime: Math.max(1000, all.spinTime * 1000)
    function ms(time) { return moves ? Math.max(1, Math.round(time * 100 / all.speed)) : 0; }
    function over(amount) { return amount * (moves ? all.bounce / 100 : 0); }

    // The shape for the nth song or row
    function form(index) {
        const wanted = String(all.coverShape);
        const name = Options.shapes[wanted] ? wanted : Options.turns[Math.abs(index) % Options.turns.length];
        return Options.shapes[name];
    }
}
