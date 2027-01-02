import QtQuick
import qs.sdk
import "Icons.js" as Icons
import "Options.js" as Options

// Keeps what the player knows and talks to player.py. The popup, the widget and the bar only show it.
PluginMain {
    id: root

    property var songs: []
    property var playlists: []
    property var missing: []

    property string query: ""
    property var results: []
    property bool searching: false
    property string searchProblem: ""
    property string listName: ""    // of the YouTube playlist that `results` shows
    property bool forAlbums: false  // the search looks for albums, and `albums` shows what it found
    property var albums: []
    property var album: null        // the one that is opened on the search page
    property var albumSongs: ({})   // id of an album: its songs, from the first time they were asked for
    property var albumProblems: ({})
    property var albumsWanted: ({}) // asked for, and no answer yet
    property var server: ({ "state": "", "step": "", "progress": 0, "running": false, "lan": false, "old": false, "problem": "", "url": "", "address": "", "user": "", "password": "" })
    property var jellyfinUsers: []      // the names on the server; there is only something to choose with several
    // the server in use is the one that the player set up, so its address and key are nobody's business
    readonly property bool ownServer: server.state === "ready" && look.all.jellyfinUrl === server.url
    property var downloads: ({})
    property var imports: ({})      // id of a playlist that a file is turned into: its name, and how many songs are done of how many
    property var importEnd: null    // the last one, when songs of it are missing
    readonly property var importing: Object.keys(imports).map(id => imports[id])
    signal imported(string id)
    property int batchDone: 0       // saved since the last time nothing was downloading
    property string _savedTitle: ""
    readonly property var jobs: Object.keys(downloads).map(id => Object.assign({ "id": id }, downloads[id]))
    readonly property var busyJobs: jobs.filter(job => job.state !== "error")
    readonly property var failedJobs: jobs.filter(job => job.state === "error")
    readonly property real batchProgress: busyJobs.length === 0 ? 0 : (batchDone + busyJobs.reduce((sum, job) => sum + job.progress / 100, 0)) / (batchDone + busyJobs.length)

    property string path: ""
    property bool playing: false
    property var queue: []
    property int volume: 100
    property bool shuffle: false
    property string repeat: "off"
    property real position: 0
    property string notice: ""
    property bool known: false      // the songs were read
    property int readDone: 0        // while a big folder is read for the first time
    property int readTotal: 0
    readonly property bool reading: !known && _job !== null || readTotal > 0
    property string lastPath: ""    // what played last, and where to go on in it
    property real lastPosition: 0
    property int _loud: 60          // the volume before it was muted
    property int tab: 0             // home, search, songs, playlists, playing, settings, albums
    readonly property var tabs: ["home", "search", "songs", "playlists", "playing", "settings", "albums"]
    readonly property bool hasJellyfin: String(look.all.jellyfinUrl) !== "" && String(look.all.jellyfinKey) !== ""
    readonly property bool hasAlbums: hasJellyfin || songs.some(song => song.album !== "")
    onHasAlbumsChanged: if (!hasAlbums && tab === 6) tab = 0
    property var recentSearches: []
    property real listened: 0       // seconds, all songs together

    readonly property Look look: Look {
        plugin: root.plugin
        coverColour: root.current ? root.current.colour || "" : ""
    }

    readonly property var byPath: {
        const map = {};
        for (const song of songs) map[song.path] = song;
        return map;
    }
    readonly property var byId: {
        const map = {};
        for (const song of songs) if (song.id) map[song.id] = song;
        return map;
    }
    readonly property var current: byPath[path] || null
    readonly property real length: current ? current.seconds : 0

    // Lists for the home page. The newest songs come first in `songs` already.
    readonly property var recent: songs.filter(song => song.last > 0).sort((a, b) => b.last - a.last)
    readonly property var most: songs.filter(song => song.plays > 0).sort((a, b) => b.plays - a.plays || b.last - a.last)
    readonly property var loved: songs.filter(song => song.loved)

    // The words of the song that plays, asked for only while something shows them
    property var lyrics: ({ "path": "", "lines": [], "timed": false, "source": "" })
    property bool lyricsBusy: false
    property int readers: 0
    property int lyricLine: -1
    onReadersChanged: _askLyrics()
    onPathChanged: {
        songsSeen++;
        _askLyrics();
    }

    // Pause after some time, or at the end of the song
    property real sleepAt: 0
    property bool sleepSong: false
    property int sleepLeft: 0

    // Which way the last change of song went, for the animations
    property int way: 1
    // The shape of the cover on the bar button: the chosen one, or the next one with every song
    property int songsSeen: 0
    readonly property var barForm: Options.shapes[String(look.all.barShape)] || Options.shapes[Options.turns[songsSeen % Options.turns.length]]
    readonly property var sound: ears.item
    readonly property real bass: sound ? sound.bass * Math.min(1.5, look.beat) : 0
    readonly property real kick: sound ? sound.kick * look.beat : 0
    signal saved(string id)

    // How many popups and widgets show the position right now, and how many of them are popups
    property int watchers: 0
    property int opened: 0
    property string openSize: ""    // the size that was opened last
    property int glances: 0         // bar buttons, which need the position but not the beat
    property int listeners: 0       // things that draw the sound without showing the position
    property bool kept: false       // the popup changes its size or was sent to a page, so that page stays
    property real speed: 1
    property real _base: 0
    property real _at: 0
    property var _job: null
    property var _early: []
    property var _seen: ({})

    function send(cmd, values) {
        const line = JSON.stringify(Object.assign({ "cmd": cmd }, values || {})) + "\n";
        if (_job && _job.running) _job.write(line);
        else {
            _early.push(line);
            start();
        }
    }

    function start() {
        if (_job && _job.running) return;
        notice = "";
        _seen = ({});
        const job = plugin.run(["python3", "-B", plugin.path + "/player.py", plugin.dataDir, plugin.cacheDir, plugin.runDir, String(plugin.setting("folder", ""))], {
            "input": true,
            "onLine": line => root._heard(line),
            "onErrorLine": line => plugin.log.warn(line),
            "onExit": code => {
                if (root._job !== job) return;
                root._job = null;
                root.path = "";
                root.playing = false;
                root.searching = false;
                root.readTotal = 0;
                root.downloads = ({});
                root.albumsWanted = ({});
                root.imports = ({});
                root.batchDone = 0;
                root.notice = !root.runs ? plugin.t("err_exec", "Allow this plugin to run commands in Settings > Plugins")
                    : code === -1 ? plugin.t("err_missing", "{program} isn't installed").replace("{program}", "python3")
                    : plugin.t("err_helper", "The player stopped. Open it again to restart it.");
            }
        });
        _job = job;
        if (!job) {
            notice = plugin.t("err_exec", "Allow this plugin to run commands in Settings > Plugins");
            return;
        }
        job.write(config);
        for (const line of _early) job.write(line);
        _early = [];
    }

    // The helper uses the internet on its own, so it has to be told when the user took that permission away
    readonly property bool online: plugin.permissions.has("network")
    readonly property bool runs: plugin.permissions.has("exec")
    onRunsChanged: if (runs && notice !== "") start()

    // What the helper needs to know from the settings
    readonly property string config: JSON.stringify({
        "cmd": "config", "online": online, "results": look.all.results, "atOnce": look.all.atOnce, "format": look.all.format, "lyricsOnline": look.all.lyricsOnline,
        "tidyNames": look.all.tidyNames, "jellyfinUrl": look.all.jellyfinUrl, "jellyfinKey": look.all.jellyfinKey, "jellyfinUser": look.all.jellyfinUser, "bass": look.all.bassGain, "treble": look.all.trebleGain, "loudness": look.all.loudness, "speed": look.all.playSpeed / 100
    }) + "\n"
    onConfigChanged: telling.restart()

    Timer {
        id: telling
        interval: 250
        onTriggered: {
            if (!root._job || !root._job.running) return;
            root._job.write(root.config);
            if (root.lyrics.lines.length === 0) root._askLyrics(true);
        }
    }

    function _askLyrics(again) {
        if (readers < 1 || path === "" || (lyrics.path === path && !again)) return;
        lyricsBusy = true;
        lyricLine = -1;
        lyrics = { "path": path, "lines": [], "timed": false, "source": "" };
        send("lyrics", { "path": path });
    }

    // The same answer twice must not redraw the lists
    function _fresh(event, line) {
        if (_seen[event] === line) return false;
        _seen[event] = line;
        return true;
    }

    function _heard(line) {
        let e;
        try { e = JSON.parse(line); } catch (error) { return; }
        switch (e.event) {
        case "ready":
            missing = e.missing;
            if (missing.indexOf("ffmpeg") >= 0) known = true;       // nothing can read them
            if (missing.length > 0) notice = problemText(missing[0]);
            break;
        case "library":
            if (_fresh("library", line)) songs = e.songs;
            listened = e.listened;
            known = true;
            break;
        case "scan":
            readDone = e.done;
            readTotal = e.total;
            break;
        case "playlists":
            if (_fresh("playlists", line)) playlists = e.playlists;
            break;
        case "results":
            if ((e.albums === true) !== forAlbums) break;       // the other kind was chosen since then
            searching = false;
            searchProblem = e.problem;
            if (forAlbums) albums = e.items;
            else results = e.items;
            listName = e.list || "";
            break;
        case "server":
            server = e;
            // the player uses the server as soon as it runs, and forgets it with it
            if (e.connect === true) {
                look.set("jellyfinUrl", e.url);
                look.set("jellyfinKey", e.key);
                look.set("jellyfinUser", "");
                look.save();
            } else if (e.connect === false) {
                look.reset("jellyfin");
                look.save();
            }
            break;
        case "album":
            albumsWanted = _with(albumsWanted, e.id, undefined);
            albumProblems = _with(albumProblems, e.id, e.problem || undefined);
            if (e.items.length > 0) albumSongs = _with(albumSongs, e.id, e.items);
            break;
        case "import":
            if (e.opened) {
                imported(e.id);
                break;
            }
            imports = _with(imports, e.id, e.busy ? { "name": e.name, "done": e.done, "total": e.total } : undefined);
            importEnd = e.busy || e.missing === 0 || e.problem === "stopped" ? null : { "id": e.id, "name": e.name, "missing": e.missing, "problem": e.problem };
            if (!e.busy && busyJobs.length === 0) _batchEnded();
            break;
        case "recent":
            recentSearches = e.items;
            break;
        case "lyrics":
            if (e.path !== path) break;
            lyrics = e;
            lyricsBusy = false;
            _tick();
            break;
        case "download": {
            const next = Object.assign({}, downloads), old = next[e.id] || {};
            if (e.state === "done") {
                batchDone++;
                _savedTitle = old.title || "";
                saved(e.id);
            }
            if (e.state === "done" || e.state === "cancelled") delete next[e.id];
            else next[e.id] = { "state": e.state, "progress": e.progress || 0, "problem": e.problem || "", "title": e.title || old.title || "", "artist": e.artist || old.artist || "" };
            downloads = next;
            if (busyJobs.length === 0) _batchEnded();
            break;
        }
        case "state": {
            const changed = e.path !== path && e.path !== "";
            const ended = changed && length > 0 && length - position < 3;
            if (e.path !== path && e.queue.length === queue.length) {
                const before = e.queue.indexOf(path), after = e.queue.indexOf(e.path);
                if (before >= 0 && after >= 0) way = after < before ? -1 : 1;
            }
            path = e.path;
            playing = e.playing;
            queue = e.queue;
            volume = e.volume;
            shuffle = e.shuffle;
            repeat = e.repeat;
            lastPath = e.last || "";
            lastPosition = e.rest || 0;
            _base = e.position;
            _at = e.at;
            speed = e.speed || 1;
            _tick();
            if (ended && sleepSong) fallAsleep();
            else if (changed && playing && opened === 0 && look.all.osd && current) plugin.osd.show({
                "icon": Icons.note, "title": plugin.t("name", "Music player"),
                "text": current.title + (current.artist ? " – " + current.artist : ""), "onClicked": () => root.openPopup("")
            });
            break;
        }
        case "jellyfin":
            // it answered, or the settings changed: what was wrong before is over
            jellyfinUsers = e.users;
            if (["jellyfin", "jellyfin_auth", "jellyfin_user", "jellyfin_love"].some(kind => notice === problemText(kind))) notice = "";
            break;
        case "notice":
            notice = e.kind === "trash" ? plugin.t("err_trash", "Couldn't move the song to the trash") : problemText(e.kind);
            break;
        }
    }

    function _batchEnded() {
        if (importing.length > 0) return;       // between two songs of a playlist
        const count = batchDone;
        batchDone = 0;
        if (count === 0 || opened > 0 || !look.all.osdDownloads) return;
        plugin.osd.show({
            "icon": Icons.check, "title": plugin.t("saved", "Saved"), "text": count === 1 && _savedTitle !== "" ? _savedTitle : countText(count),
            "onClicked": () => root.openTab("songs")
        });
    }

    function _tick() {
        const now = playing ? _base + (Date.now() - _at) / 1000 * speed : _base;
        position = Math.max(0, length > 0 ? Math.min(length, now) : now);
        if (readers < 1 || !lyrics.timed || lyrics.path !== path) return;
        let line = -1;
        while (line + 1 < lyrics.lines.length && lyrics.lines[line + 1][0] <= position + 0.15) line++;
        lyricLine = line;
    }

    function problemText(kind) {
        const known = {
            "jellyfin": plugin.t("err_jellyfin", "Can't reach the Jellyfin server"),
            "jellyfin_auth": plugin.t("err_jellyfin_auth", "Jellyfin refused the API key"),
            "jellyfin_user": plugin.t("err_jellyfin_user", "Your Jellyfin has several users. Pick yours in Settings > Jellyfin to see your favorites."),
            "jellyfin_love": plugin.t("err_jellyfin_love", "Couldn't change the favorite on Jellyfin"),
            "blocked": plugin.t("err_blocked", "YouTube wants to check you're not a robot. Wait a while and try again."),
            "offline": plugin.t("err_offline", "No internet connection"),
            "server": plugin.t("err_server", "Jellyfin didn't start. Nothing else was changed."),
            "server_sum": plugin.t("err_server_sum", "The download isn't the file it should be, so it was thrown away"),
            "server_kind": plugin.t("err_server_kind", "There is no ready-made Jellyfin for this kind of computer"),
            "server_systemd": plugin.t("err_server_systemd", "This needs systemd, which doesn't run here"),
            "network": plugin.t("err_network", "Allow this plugin to use the network in Settings > Plugins"),
            "unavailable": plugin.t("err_unavailable", "This song isn't available"),
            "full": plugin.t("err_full", "The disk is full"),
            "list_stream": plugin.t("err_list_stream", "That .m3u8 file is a video stream, not a list of songs"),
            "list_empty": plugin.t("err_list_empty", "There are no songs in that file"),
            "list_file": plugin.t("err_list_file", "Couldn't read that file"),
            "picture": plugin.t("err_picture", "That picture can't be used. Try another one."),
            "folder": plugin.t("err_folder", "Can't write to the music folder"),
            "failed": plugin.t("err_failed", "That didn't work. Try again, or update yt-dlp.")
        };
        return known[kind] || plugin.t("err_missing", "{program} isn't installed").replace("{program}", kind);
    }

    function clock(seconds) {
        const all = Math.max(0, Math.floor(seconds || 0));
        const hours = Math.floor(all / 3600);
        const two = n => (n < 10 ? "0" : "") + n;
        return (hours > 0 ? hours + ":" + two(Math.floor(all / 60) % 60) : Math.floor(all / 60)) + ":" + two(all % 60);
    }

    // The shell's scrolling text would read tags in a song name as formatting
    function plain(text) { return String(text || "").replace(/</g, "<\u200b"); }

    function countText(count) {
        return count === 1 ? plugin.t("count_one", "1 song") : plugin.t("count", "{count} songs").replace("{count}", count);
    }

    function coverOf(song) {
        return song && song.cover ? (song.cover.indexOf("http") === 0 ? song.cover : "file://" + song.cover) : "";
    }

    function songsOf(playlist) {
        return playlist ? playlist.songs.map(p => byPath[p]).filter(song => song) : [];
    }

    // The chosen picture of a playlist, or the cover of its first song that has one
    function faceOf(playlist) { return playlist && playlist.cover ? coverOf(playlist) : coverOf(songsOf(playlist).find(song => song.cover)); }
    function playsNow(list) { return playing && list.length > 0 && queue.length === list.length && list.every(song => queue.indexOf(song.path) >= 0); }

    function refresh() { send("scan"); }

    // The Jellyfin that the player sets up for people who have none: status, install, cancel, on, lan, remove
    function serve(what, value) { send("server", { "do": what, "value": value === true }); }

    function search(text, whole) {
        const wanted = text.trim();
        if (wanted === "") return;
        // a link says itself what it is
        forAlbums = /youtube\.com\/(playlist\?\S*\blist=OLAK5uy_|browse\/MPREb_)/.test(wanted) || (whole === true && !/youtube\.com|youtu\.be/.test(wanted));
        query = wanted;
        results = [];
        albums = [];
        album = null;
        listName = "";
        searchProblem = online ? "" : "network";
        searching = online;
        if (!online) return;
        send("search", { "query": wanted, "albums": forAlbums, "source": look.all.source });
    }
    // YouTube Music, SoundCloud or both
    function searchIn(source) {
        if (look.all.source === source) return;
        look.set("source", source);
        look.save();
        if (query !== "" && !forAlbums) search(query);
    }
    // Songs or albums: what was searched for is searched again as the other kind
    function searchKind(whole) {
        if (forAlbums === whole) return;
        forAlbums = whole;
        album = null;
        searchProblem = "";
        if (query !== "") search(query, whole);
    }

    function download(item, from) { send("download", { "id": item.id, "title": item.title, "artist": item.artist, "album": from ? from.id : "" }); }

    function _with(map, key, value) {
        const next = Object.assign({}, map);
        if (value === undefined) delete next[key];
        else next[key] = value;
        return next;
    }
    function _askAlbum(what, item) {
        albumsWanted = _with(albumsWanted, item.id, true);
        albumProblems = _with(albumProblems, item.id, undefined);
        send(what, { "id": item.id, "title": item.title, "artist": item.artist, "year": item.year });
    }
    function openAlbum(item) {
        album = item;
        if (!albumSongs[item.id]) _askAlbum("album", item);
    }
    function downloadAlbum(item) { _askAlbum("download-album", item); }
    function cancelAlbum(item) { for (const song of albumSongs[item.id] || []) if (downloads[song.id]) cancel(song.id); }
    // How far an album is: its songs, how many are saved, whether some are on their way, and both together from 0 to 1
    function albumState(id) {
        const list = albumSongs[id] || [];
        const jobs = list.map(song => downloads[song.id]).filter(job => job && job.state !== "error");
        const have = list.filter(song => byId[song.id]).length;
        const moving = jobs.reduce((sum, job) => sum + job.progress / 100, 0);
        return { "count": list.length, "have": have, "busy": jobs.length > 0, "level": list.length > 0 ? Math.min(1, (have + moving) / list.length) : 0 };
    }

    // Every song of the YouTube playlist, into a playlist of the same name
    function downloadAll() { send("download-all", { "name": listName, "items": results.map(item => ({ "id": item.id, "title": item.title, "artist": item.artist })) }); }
    // A playlist file (.m3u8, .m3u) becomes a playlist, and its songs are downloaded
    function importFile(path) { send("import", { "path": path }); }
    function importAgain(id) {
        importEnd = null;
        send("import-again", { "id": id });
    }
    function forgetMissing(id) {
        importEnd = null;
        send("import-forget", { "id": id });
    }
    function importText(one) { return one.total > 0 ? plugin.t("import_level", "{done} of {total} songs").replace("{done}", one.done).replace("{total}", one.total) : ""; }
    function missingText(count) { return count === 1 ? plugin.t("import_missing_one", "1 song is missing") : plugin.t("import_missing", "{count} songs are missing").replace("{count}", count); }

    function retryFailed() { for (const job of failedJobs) download(job); }
    function forgetFailed() {
        const next = {};
        for (const job of busyJobs) next[job.id] = downloads[job.id];
        downloads = next;
    }
    function cancelAll() { send("cancel-all"); }
    function cancel(id) { send("cancel", { "id": id }); }
    function remove(path) { send("remove", { "path": path }); }

    function play(list, index) { send("play", { "paths": list.map(song => song.path), "index": index }); }
    function playMixed(list) {
        if (list.length === 0) return;
        if (!shuffle) send("shuffle", { "value": true });
        play(list, Math.floor(Math.random() * list.length));
    }
    function toggle() { send("toggle"); }
    function next() { send("next"); }
    function previous() { send("previous"); }
    function seek(seconds) {
        _base = seconds;
        _at = Date.now();
        _tick();
        send("seek", { "seconds": seconds });
    }
    function setVolume(value) {
        volume = value;         // the helper answers later, and a fast wheel has to add up
        send("volume", { "value": value });
    }
    function mute() {
        if (volume > 0) _loud = volume;
        setVolume(volume > 0 ? 0 : _loud);
    }
    function setShuffle(on) { send("shuffle", { "value": on }); }
    function love(song) { if (song) send("love", { "path": song.path, "value": !song.loved }); }
    function show(song) { send("show", { "path": song.path }); }
    function queueNext(song) { send("queue-next", { "path": song.path }); }
    function queueAdd(song) { send("queue-add", { "path": song.path }); }
    function queuePut(path, index) { send("queue-put", { "path": path, "index": index }); }
    function queueGo(path) { send("queue-go", { "path": path }); }
    function queueTake(path) { send("queue-take", { "path": path }); }
    function queueOnly() { send("queue-only"); }
    function forgetSearches() { send("forget-searches"); }

    function sleepIn(minutes) {
        sleepSong = minutes === -1;
        sleepAt = minutes > 0 ? Date.now() + minutes * 60000 : 0;
        sleepLeft = minutes > 0 ? minutes * 60 : 0;
    }

    function fallAsleep(softly) {
        sleepIn(0);
        if (playing) send(softly ? "fade" : "toggle");
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.sleepAt > 0
        onTriggered: {
            root.sleepLeft = Math.max(0, Math.round((root.sleepAt - Date.now()) / 1000));
            if (root.sleepLeft === 0) root.fallAsleep(true);
        }
    }

    // Where the popup opens: under the bar button that was clicked last
    property var anchor: null

    function openPopup(size) {
        kept = true;
        plugin.popups.open(size || look.all.size, anchor);
    }
    function resize(size) {
        look.set("size", size);
        look.save();
        openPopup(size);
    }
    function openTab(name) {
        tab = Math.max(0, tabs.indexOf(name));
        const size = opened > 0 ? openSize : look.all.size;
        openPopup(size === "mini" ? "player" : size);
    }

    function daysText(seconds) {
        const hours = seconds / 3600;
        return hours >= 1 ? plugin.t("hours", "{n} h").replace("{n}", hours < 10 ? hours.toFixed(1) : Math.round(hours)) : plugin.t("minutes", "{n} min").replace("{n}", Math.floor(seconds / 60));
    }

    function nextRepeat() { send("repeat", { "value": repeat === "off" ? "all" : repeat === "all" ? "one" : "off" }); }

    function newPlaylist(name, paths) { send("list-new", { "name": name, "songs": paths || [] }); }
    function renamePlaylist(id, name) { send("list-name", { "id": id, "name": name }); }
    // A picture from the computer; without one it goes back to the covers of its songs
    function dressPlaylist(id, path) { send("list-cover", { "id": id, "path": path, "colour": String(look.surface1) }); }
    function removePlaylist(id) { send("list-remove", { "id": id }); }
    function putInPlaylist(id, path, index) { send("list-put", { "id": id, "path": path, "index": index }); }
    function setInPlaylist(id, path, on) { send(on ? "list-add" : "list-take", { "id": id, "path": path }); }

    Loader {
        id: ears
        source: "Sound.qml"
        onLoaded: {
            item.plugin = root.plugin;
            item.mood = Qt.binding(() => root.look.all.visReact);
            item.wanted = Qt.binding(() => root.playing && root.watchers + root.listeners > 0);
        }
    }

    Timer {
        interval: root.readers > 0 && root.lyrics.timed ? 120 : root.watchers < 1 ? 1000 : 500
        repeat: true
        running: root.playing && root.watchers + root.glances > 0
        triggeredOnStart: true
        onTriggered: root._tick()
    }

    Connections {
        target: root.plugin
        property string folder: ""
        Component.onCompleted: folder = String(root.plugin ? root.plugin.setting("folder", "") : "")
        function onSettingsChanged() {
            const now = String(root.plugin.setting("folder", ""));
            if (now === folder) return;
            folder = now;
            if (!root._job) return;
            root._job.stop();
            root._job = null;
            Qt.callLater(root.start);
        }
    }

    onUnloading: if (_job) _job.stop()
    Component.onDestruction: if (_job) _job.stop()

    Ipc {
        function toggle() { root.toggle(); }
        function next() { root.next(); }
        function previous() { root.previous(); }
        function search(text) {
            root.tab = 1;
            root.search(String(text));
        }
        function albums(text) {
            root.tab = 1;
            root.search(String(text), true);
        }
        function importList(path) { root.importFile(String(path)); }
        function open(page) { root.openTab(String(page)); }
        function play(text): string {
            const words = String(text).toLowerCase().split(" ").filter(word => word !== "");
            const found = root.songs.filter(song => words.every(word => (song.title + " " + song.artist + " " + song.album).toLowerCase().indexOf(word) >= 0));
            if (found.length === 0) return "no song matches " + text;
            root.play(found, 0);
            return found[0].title;
        }
        function playlist(name): string {
            const wanted = String(name).trim().toLowerCase();
            const list = root.playlists.find(p => p.name.toLowerCase() === wanted) || root.playlists.find(p => p.name.toLowerCase().indexOf(wanted) >= 0);
            const songs = root.songsOf(list);
            if (songs.length === 0) return "no playlist with songs matches " + name;
            root.play(songs, 0);
            return list.name;
        }
        function volume(value): string {
            const text = String(value).trim(), number = Number(text);
            if (text === "" || isNaN(number)) return "give a number, or a step such as +5 or -5";
            root.setVolume(Math.max(0, Math.min(100, Math.round(/^[+-]/.test(text) ? root.volume + number : number))));
            return String(root.volume);
        }
        function mute() { root.mute(); }
        function sleep(minutes): string {
            const number = Number(minutes);
            if (isNaN(number) || number < 0) return "give the minutes, or 0 to turn it off";
            root.sleepIn(Math.round(number));
            return "ok";
        }
        function mini() { root.openPopup("mini"); }
        function love() { root.love(root.current); }
        function look(name) { String(name) === "surprise" ? root.look.surprise() : root.look.wear(String(name)); }
        function set(key, value): string {
            const parsed = Options.parse(String(key), value);
            if (parsed === undefined) return "no option " + key + " with the value " + value;
            root.look.set(String(key), parsed);
            return "ok";
        }
        function status(): string {
            return JSON.stringify({ "song": root.current ? root.current.title : "", "artist": root.current ? root.current.artist : "", "playing": root.playing, "songs": root.songs.length, "playlists": root.playlists.length, "results": root.results.length, "queue": root.queue.length, "look": root.look.look, "notice": root.notice });
        }
    }
}
