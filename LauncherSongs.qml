import QtQuick
import qs.sdk
import "Icons.js" as Icons

// Finds songs and playlists from the launcher and plays them
LauncherProvider {
    id: root

    function query(text) {
        const main = plugin.main;
        if (!main) return [];
        main.start();
        const wanted = text.trim().toLowerCase();
        const has = words => words.toLowerCase().indexOf(wanted) >= 0;
        const lists = main.playlists.filter(list => list.songs.length > 0 && (wanted === "" || has(list.name)));
        const songs = main.songs.filter(song => wanted === "" || has(song.title + " " + song.artist));
        const out = lists.slice(0, 3).map(list => ({ "id": "list:" + list.id, "title": list.name, "subtitle": main.countText(list.songs.length), "icon": Icons.playlist, "iconPath": list.cover }));
        for (const song of songs.slice(0, 12)) out.push({ "id": "song:" + song.path, "title": song.title, "subtitle": song.artist, "icon": Icons.note, "iconPath": song.cover });
        if (wanted !== "") out.push({ "id": "find:" + text.trim(), "title": plugin.t("launcher_find", "Search YouTube Music and SoundCloud for “{query}”").replace("{query}", text.trim()), "subtitle": plugin.t("name", "Music player"), "icon": Icons.search });
        return out;
    }

    function activate(item) {
        const main = plugin.main, id = String(item.id);
        const what = id.slice(5);
        if (id.indexOf("song:") === 0) main.play(main.songs, main.songs.findIndex(song => song.path === what));
        else if (id.indexOf("list:") === 0) main.play(main.songsOf(main.playlists.find(list => list.id === what)), 0);
        else {
            main.search(what);
            Qt.callLater(() => main.openTab("search"));
        }
        return true;
    }
}
