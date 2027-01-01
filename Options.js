.pragma library

// Everything that can be changed. The settings page, the defaults and the looks all come from here.
// Texts are in i18n/en.json: opt_<key>, opt_<key>_more for a hint, opt_<key>_<choice> for a choice.
// `when` shows an option only while another one has (or with "!", does not have) that value.
const sections = [
    { id: "looks", icon: 0xF04CE, options: [] },
    { id: "colour", icon: 0xF03D8, options: [
        { key: "accent", type: "colour", initial: "theme" },
        { key: "tint", type: "slider", initial: 16, min: 0, max: 60, step: 2, unit: "%" },
        { key: "backdrop", type: "pick", initial: "aurora", choices: ["plain", "aurora", "cover", "glow"] },
        { key: "backdropStrength", type: "slider", initial: 50, min: 10, max: 100, step: 5, unit: "%", when: ["backdrop", "!plain"] },
        { key: "splats", type: "switch", initial: true },
        { key: "ownOpacity", type: "switch", initial: false },
        { key: "opacity", type: "slider", initial: 70, min: 10, max: 100, step: 5, unit: "%", when: ["ownOpacity", true] },
        { key: "ownRadius", type: "switch", initial: false },
        { key: "radius", type: "slider", initial: 18, min: 0, max: 32, step: 1, unit: "px", when: ["ownRadius", true] }
    ] },
    { id: "cover", icon: 0xF02E9, options: [
        { key: "coverStyle", type: "pick", initial: "shape", choices: ["shape", "vinyl", "tile"] },
        { key: "coverShape", type: "shape", initial: "auto", when: ["coverStyle", "shape"] },
        { key: "coverSize", type: "slider", initial: 100, min: 70, max: 115, step: 5, unit: "%" },
        { key: "spin", type: "switch", initial: true, when: ["coverStyle", "!tile"] },
        { key: "spinTime", type: "slider", initial: 24, min: 3, max: 60, step: 1, unit: "s", when: ["spin", true] },
        { key: "halo", type: "switch", initial: true },
        { key: "particles", type: "pick", initial: "notes", choices: ["none", "notes", "hearts", "stars", "bubbles"] },
        { key: "particleCount", type: "slider", initial: 3, min: 1, max: 10, step: 1, unit: "", when: ["particles", "!none"] }
    ] },
    { id: "visual", icon: 0xF147D, options: [
        { key: "vis", type: "pick", initial: "ring", choices: ["off", "ring", "ringwave", "bars", "wave"] },
        { key: "visCount", type: "slider", initial: 56, min: 16, max: 96, step: 4, unit: "", when: ["vis", "!off"] },
        { key: "visStrength", type: "slider", initial: 100, min: 40, max: 200, step: 10, unit: "%", when: ["vis", "!off"] },
        { key: "visReact", type: "pick", initial: "normal", choices: ["soft", "normal", "sharp"] },
        { key: "visGlow", type: "switch", initial: true, when: ["vis", "!off"] },
        { key: "visPeaks", type: "switch", initial: true, when: ["vis", "!off"] },
        { key: "visRipples", type: "switch", initial: true, when: ["vis", "!off"] },
        { key: "beat", type: "switch", initial: true },
        { key: "beatStrength", type: "slider", initial: 100, min: 20, max: 250, step: 10, unit: "%", when: ["beat", true] }
    ] },
    { id: "motion", icon: 0xF070E, options: [
        { key: "motion", type: "switch", initial: true },
        { key: "speed", type: "slider", initial: 100, min: 50, max: 200, step: 10, unit: "%", when: ["motion", true] },
        { key: "bounce", type: "slider", initial: 100, min: 0, max: 200, step: 10, unit: "%", when: ["motion", true] },
        { key: "entrance", type: "pick", initial: "slide", choices: ["slide", "rise", "pop", "turn", "fade"], when: ["motion", true] },
        { key: "effects", type: "switch", initial: true, when: ["motion", true] }
    ] },
    { id: "layout", icon: 0xF056E, options: [
        { key: "size", type: "pick", initial: "player", choices: ["mini", "player", "large"] },
        { key: "side", type: "pick", initial: "left", choices: ["left", "right"] },
        { key: "songsView", type: "pick", initial: "list", choices: ["list", "grid"] },
        { key: "songsSort", type: "pick", initial: "new", choices: ["new", "title", "artist", "most", "recent", "long"] },
        { key: "songsBack", type: "switch", initial: false },
        { key: "rows", type: "pick", initial: "normal", choices: ["compact", "normal", "roomy"] },
        { key: "textSize", type: "slider", initial: 100, min: 85, max: 130, step: 5, unit: "%" },
        { key: "seek", type: "pick", initial: "wave", choices: ["wave", "line", "blocks"] },
        { key: "timeLeft", type: "switch", initial: false },
        { key: "showVolume", type: "switch", initial: true },
        { key: "startTab", type: "pick", initial: "last", choices: ["last", "home", "search", "songs", "playlists", "playing"] }
    ] },
    { id: "bar", icon: 0xF1513, options: [
        { key: "barStyle", type: "pick", initial: "classic", choices: ["classic", "serpantinum"] },
        { key: "barShow", only: ["barStyle", "classic"], type: "pick", initial: "title", choices: ["cover", "title", "both"] },
        { key: "barWidth", only: ["barStyle", "classic"], type: "slider", initial: 140, min: 60, max: 320, step: 10, unit: "px", when: ["barShow", "!cover"] },
        { key: "barProgress", only: ["barStyle", "classic"], type: "switch", initial: true },
        { key: "barVis", only: ["barStyle", "classic"], type: "switch", initial: false },
        { key: "barButtons", only: ["barStyle", "classic"], type: "pick", initial: "hover", choices: ["never", "hover", "always"] },
        { key: "barMiddle", type: "pick", initial: "toggle", choices: ["toggle", "next", "love", "none"] },
        { key: "barRight", type: "pick", initial: "mini", choices: ["mini", "settings", "next", "none"] },
        { key: "barScroll", type: "pick", initial: "volume", choices: ["volume", "songs", "none"] },
        { key: "barHide", type: "switch", initial: false },
        { key: "inPanel", type: "switch", initial: false },
        { key: "osd", type: "switch", initial: false },
        { key: "osdDownloads", type: "switch", initial: true }
    ] },
    { id: "sound", icon: 0xF0EA2, options: [
        { key: "bassGain", type: "slider", initial: 0, min: -10, max: 10, step: 1, unit: "dB" },
        { key: "trebleGain", type: "slider", initial: 0, min: -10, max: 10, step: 1, unit: "dB" },
        { key: "loudness", type: "switch", initial: false },
        { key: "playSpeed", type: "slider", initial: 100, min: 50, max: 200, step: 5, unit: "%" },
        { key: "lyricsOnline", type: "switch", initial: true },
        { key: "lyricsSize", type: "slider", initial: 20, min: 13, max: 36, step: 1, unit: "px" }
    ] },
    { id: "downloads", icon: 0xF01DA, options: [
        { key: "folder", type: "text", initial: "" },
        { key: "tidyNames", type: "switch", initial: true },
        { key: "format", type: "pick", initial: "best", choices: ["best", "m4a", "mp3"] },
        { key: "results", type: "slider", initial: 20, min: 10, max: 50, step: 5, unit: "" },
        { key: "atOnce", type: "slider", initial: 2, min: 1, max: 6, step: 1, unit: "" }
    ] },
    { id: "jellyfin", icon: 0xF048B, options: [
        { key: "jellyfinUrl", type: "text", initial: "" },
        { key: "jellyfinKey", type: "text", initial: "" },
        { key: "jellyfinUser", type: "text", initial: "" }
    ] }
];

const defaults = {};
for (const section of sections) for (const option of section.options) defaults[option.key] = option.initial;

// The sections that a look changes. Layout, bar, sound and downloads stay as they are.
const looksOver = ["colour", "cover", "visual", "motion"];

const looks = [
    { id: "material", form: [10, 0.055], values: {} },
    { id: "vinyl", form: [1, 0], values: { coverStyle: "vinyl", vis: "wave", backdrop: "cover", backdropStrength: 55, particles: "none", spinTime: 4, splats: false, halo: false, tint: 10 } },
    { id: "aurora", form: [3, 0.09], values: { accent: "cover", backdrop: "aurora", backdropStrength: 100, coverShape: "circle", vis: "ringwave", visStrength: 140, particles: "bubbles", particleCount: 6, splats: false, tint: 8 } },
    { id: "party", form: [16, 0.08], values: { accent: "cover", backdrop: "aurora", backdropStrength: 90, vis: "ring", visStrength: 170, visCount: 72, visReact: "sharp", beatStrength: 220, bounce: 170, speed: 130, particles: "stars", particleCount: 8, entrance: "pop", tint: 26 } },
    { id: "cinema", form: [4, 0.045], values: { accent: "cover", backdrop: "cover", backdropStrength: 90, coverStyle: "tile", vis: "bars", visCount: 64, splats: false, halo: false, particles: "none", tint: 12, entrance: "rise" } },
    { id: "candy", form: [6, 0.1], values: { accent: "#ff9ccf", coverShape: "flower", particles: "hearts", particleCount: 5, ownRadius: true, radius: 28, tint: 28, bounce: 150, backdrop: "glow", backdropStrength: 80 } },
    { id: "calm", form: [12, 0.045], values: { backdrop: "aurora", backdropStrength: 45, coverShape: "scallop", vis: "wave", visStrength: 80, visReact: "soft", visRipples: false, beatStrength: 40, speed: 60, bounce: 40, spinTime: 50, particles: "bubbles", particleCount: 3, entrance: "fade" } },
    { id: "minimal", form: [4, 0.02], values: { backdrop: "plain", splats: false, halo: false, particles: "none", vis: "off", visRipples: false, tint: 0, coverStyle: "tile", beat: false, entrance: "fade", bounce: 40, effects: false } }
];

const shapes = {
    cookie: [10, 0.055], flower: [6, 0.1], clover: [4, 0.13], star: [5, 0.12], burst: [16, 0.07],
    scallop: [12, 0.045], pebble: [3, 0.07], square: [4, 0.055], circle: [1, 0]
};
const turns = ["cookie", "flower", "scallop", "clover", "star", "burst", "pebble"];

function lookValues(id) {
    const look = looks.find(l => l.id === id);
    const values = {};
    for (const section of sections)
        if (looksOver.indexOf(section.id) >= 0)
            for (const option of section.options) values[option.key] = option.initial;
    return Object.assign(values, look ? look.values : {});
}

function lookOf(all) {
    const found = looks.find(look => {
        const values = lookValues(look.id);
        return Object.keys(values).every(key => all[key] === values[key]);
    });
    return found ? found.id : "";
}

// A look nobody made: random, but only from settings that go together
function surprise() {
    const pick = list => list[Math.floor(Math.random() * list.length)];
    const between = (low, high, step) => low + step * Math.floor(Math.random() * ((high - low) / step + 1));
    return Object.assign(lookValues("material"), {
        accent: pick(["theme", "cover", "cover", "mauve", "blue", "sapphire", "teal", "green", "yellow", "peach", "red", "pink"]),
        tint: between(4, 34, 2), backdrop: pick(["aurora", "aurora", "cover", "glow", "plain"]), backdropStrength: between(40, 100, 5),
        splats: Math.random() < 0.6, coverStyle: pick(["shape", "shape", "shape", "vinyl", "tile"]),
        coverShape: pick(["auto"].concat(Object.keys(shapes))), spinTime: between(5, 40, 1), halo: Math.random() < 0.7,
        particles: pick(["none", "notes", "hearts", "stars", "bubbles"]), particleCount: between(2, 8, 1),
        vis: pick(["ring", "ringwave", "bars", "wave"]), visCount: between(32, 88, 4), visStrength: between(80, 170, 10),
        visReact: pick(["soft", "normal", "normal", "sharp"]), visGlow: Math.random() < 0.7, visPeaks: Math.random() < 0.6, visRipples: Math.random() < 0.6,
        beatStrength: between(60, 200, 10), bounce: between(60, 170, 10), entrance: pick(["slide", "rise", "pop", "turn", "fade"])
    });
}

// A value typed in a terminal or a key binding; undefined when the option doesn't exist or can't have it
function parse(key, text) {
    for (const section of sections) {
        const option = section.options.find(o => o.key === key);
        if (!option) continue;
        const word = String(text).trim();
        if (option.type === "switch") return ["on", "true", "yes", "1"].indexOf(word) >= 0 ? true : ["off", "false", "no", "0"].indexOf(word) >= 0 ? false : undefined;
        if (option.type === "slider") return word === "" || isNaN(Number(word)) ? undefined : Math.max(option.min, Math.min(option.max, Number(word)));
        if (option.type === "pick") return option.choices.indexOf(word) >= 0 ? word : undefined;
        if (option.type === "shape") return word === "auto" || shapes[word] ? word : undefined;
        if (option.type === "colour") return /^([a-z]+|#[0-9a-fA-F]{6})$/.test(word) ? word : undefined;
        return word;
    }
    return undefined;
}

function shown(option, all) {
    if (option.only && all[option.only[0]] !== option.only[1]) return false;
    if (!option.when) return true;
    const wanted = option.when[1], now = all[option.when[0]];
    return typeof wanted === "string" && wanted.charAt(0) === "!" ? now !== wanted.slice(1) : now === wanted;
}
