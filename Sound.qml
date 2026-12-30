import QtQuick
import "Levels.js" as Levels

// What the music sounds like right now, for everything that moves with it. The shell's analyser listens
// to the default output with hardly any smoothing, because that costs time; Levels.js does the rest.
// Main.qml loads this on its own, so the player still works if it ever fails.
Item {
    id: root

    property var plugin: null
    property bool wanted: false
    property string mood: "normal"

    property real bass: 0
    property real kick: 0               // jumps up on a kick and fades
    property int beats: 0               // counts the kicks
    readonly property alias strength: root._strength
    property real energy: 0             // 0 when all bars are down
    readonly property matrix4x4 silence: Qt.matrix4x4(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    property matrix4x4 levels0: silence
    property matrix4x4 levels1: silence
    property matrix4x4 peaks0: silence
    property matrix4x4 peaks1: silence
    property matrix4x4 means: silence            // 16 softer levels for waves

    property real _strength: 0
    property var _state: Levels.create()
    property var _bands: null
    property var _job: null
    property int _tries: 0

    onWantedChanged: {
        _tries = 0;
        if (wanted) _listen();
        else _stop();
    }
    Component.onDestruction: _stop()

    function _stop() {
        const job = _job;
        _job = null;
        _bands = null;
        if (job) job.stop();
    }

    function _listen() {
        if (_job || !plugin) return;
        const job = plugin.run(["serpantinum-audio", "visualizer", "--bars", "32", "--framerate", "60", "--channels", "mono",
            "--noise-reduction", "0", "--lower-cutoff", "35", "--higher-cutoff", "14000"], {
            "onLine": line => {
                if (root._job !== job) return;
                let bands = null;
                try { bands = JSON.parse(line); } catch (e) { return; }
                if (!Array.isArray(bands) || bands.length !== 32) return;
                root._tries = 0;
                root._bands = bands;
                if (Levels.hear(root._state, bands)) {
                    root._strength = root._state.strength;
                    root.beats = root._state.beats;
                }
            },
            "onExit": code => {
                if (root._job !== job) return;
                root._job = null;
                root._bands = null;
                if (code !== -1 && root._tries++ < 5) again.restart();
            }
        });
        _job = job;
    }

    Timer {
        id: again
        interval: 1000
        onTriggered: if (root.wanted) root._listen()
    }

    // In step with the screen, but not more than about 100 times a second
    FrameAnimation {
        property real waited: 0
        running: root.wanted || root.energy > 0
        onTriggered: {
            waited += frameTime;
            if (waited < 1 / 110) return;
            const state = root._state;
            Levels.move(state, root._bands, waited, root.mood);
            waited = 0;
            const a = state.levels;
            root.levels0 = Qt.matrix4x4(a.slice(0, 16));
            root.levels1 = Qt.matrix4x4(a.slice(16));
            root.peaks0 = Qt.matrix4x4(state.peaks.slice(0, 16));
            root.peaks1 = Qt.matrix4x4(state.peaks.slice(16));
            const means = [];
            for (let i = 0; i < 32; i += 2) means.push(0.2 * a[Math.max(0, i - 1)] + 0.3 * a[i] + 0.3 * a[i + 1] + 0.2 * a[Math.min(31, i + 2)]);
            root.means = Qt.matrix4x4(means);
            root.bass = state.bass;
            root.kick = state.kick;
            root.energy = state.still ? 0 : 1;
        }
    }
}
