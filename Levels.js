.pragma library

// Turns the raw bands of the analyser into something worth looking at. Every band is measured against
// its own recent range, so quiet high notes move as much as loud low ones. Bars jump up at once and
// fall like something with weight. Kicks are found where the low bands suddenly get louder.

const BANDS = 32;
const LOW = 9;              // the bands up to about 190 Hz, where kicks are

// rise: part of the way up per 1/60 s; pull: how fast falling speeds up; hang: seconds a peak stays;
// fade: seconds until a kick has faded to a third
const moods = {
    soft: { rise: 0.35, pull: 5, hang: 0.3, fade: 0.2, contrast: 1.1 },
    normal: { rise: 0.72, pull: 13, hang: 0.16, fade: 0.13, contrast: 1.35 },
    sharp: { rise: 1, pull: 26, hang: 0.1, fade: 0.085, contrast: 1.6 }
};

function zeros() { return new Array(BANDS).fill(0); }

function create() {
    return {
        levels: zeros(), peaks: zeros(), speed: zeros(), peakSpeed: zeros(), rest: zeros(),
        low: zeros(), top: zeros().fill(0.25), before: [zeros(), zeros()],
        usual: 0.02, hit: 0.3, since: 1, kick: 0, bass: 0, beats: 0, strength: 0, still: true
    };
}

// A new frame of the analyser, 60 a second. Returns true on a kick.
function hear(state, bands) {
    const old = state.before[0];
    let jump = 0;
    let click = 0;
    for (let i = 0; i < BANDS; i++) {
        const now = bands[i] || 0;
        const more = now - old[i];
        if (more > 0) i < LOW ? jump += more : click += more;
        state.top[i] += (now - state.top[i]) * (now > state.top[i] ? 0.5 : 0.005);
        state.low[i] += (now - state.low[i]) * (now < state.low[i] ? 0.3 : 0.006);
    }
    state.before = [state.before[1], bands];
    jump = jump / LOW + 0.25 * click / (BANDS - LOW);
    state.since += 1 / 60;
    const kick = jump > Math.max(0.05, state.usual * 1.9, state.hit * 0.25) && state.since > 0.15;
    state.usual += (jump - state.usual) * 0.025;
    state.hit += (jump > state.hit ? 0.25 : 0.004) * (jump - state.hit);
    if (kick) {
        state.since = 0;
        state.strength = Math.max(0.45, Math.min(1, jump / Math.max(0.05, state.hit)));
        state.beats++;
    }
    return kick;
}

// Moves everything on by `seconds`. `bands` is null when nothing plays.
function move(state, bands, seconds, moodName) {
    const mood = moods[moodName] || moods.normal;
    const time = Math.min(0.05, seconds);
    const rise = 1 - Math.pow(1 - Math.min(0.999, mood.rise), time * 60);
    let moving = false;
    let bass = 0;
    for (let i = 0; i < BANDS; i++) {
        let wanted = 0;
        if (bands) {
            const now = bands[i] || 0;
            const own = Math.max(0, now - state.low[i]) / Math.max(0.16, state.top[i] - state.low[i]);
            const there = Math.min(1, state.top[i] * 8);        // a band with next to nothing in it stays down
            wanted = Math.pow(Math.min(1, 0.3 * now + 0.75 * own * there), mood.contrast);
        }
        let level = state.levels[i];
        if (wanted > level) {
            level += (wanted - level) * rise;
            state.speed[i] = 0;
        } else {
            state.speed[i] += mood.pull * time;
            level = Math.max(wanted, level - state.speed[i] * time);
        }
        state.levels[i] = level;
        if (level >= state.peaks[i]) {
            state.peaks[i] = level;
            state.peakSpeed[i] = 0;
            state.rest[i] = mood.hang;
        } else if ((state.rest[i] -= time) <= 0) {
            state.peakSpeed[i] += mood.pull * 0.6 * time;
            state.peaks[i] = Math.max(level, state.peaks[i] - state.peakSpeed[i] * time);
        }
        if (i < LOW) bass += level;
        if (state.peaks[i] > 0.002) moving = true;
    }
    state.bass = bass / LOW;
    if (state.since < 0.02 && bands) state.kick = Math.max(state.kick, state.strength);
    state.kick *= Math.exp(-time / mood.fade);
    if (state.kick < 0.004) state.kick = 0;
    state.still = !moving && state.kick === 0;
}
