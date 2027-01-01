#!/usr/bin/env python3
"""Background helper of the music player plugin.

    player.py DATA_DIR CACHE_DIR RUN_DIR [MUSIC_DIR]

Reads one JSON command per line on stdin and prints one JSON event per line on stdout. It keeps the
library and the playlists, searches and downloads with yt-dlp, and plays through its own mpv.
It ends, and takes mpv and running downloads with it, when stdin closes.
"""
import asyncio
import base64
import colorsys
import hashlib
import importlib.util
import itertools
import json
import os
import random
import re
import shutil
import signal
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

from importer import LINK, Imports
from jellyfin import PREFIX, Jellyfin
from server import Server

AUDIO = {".mp3", ".m4a", ".opus", ".ogg", ".oga", ".flac", ".wav", ".aac", ".wma", ".aiff", ".ape", ".wv"}
MPRIS = ("/usr/lib/mpv-mpris/mpris.so", "/usr/lib/mpv/scripts/mpris.so", "/etc/mpv/scripts/mpris.so",
         "/usr/share/mpv/scripts/mpris.so", "/usr/lib64/mpv/mpris.so")
LYRICS = "https://lrclib.net/api/"
SONGS = "https://music.youtube.com/youtubei/v1/search?prettyPrint=false"
ABOUT = "https://www.youtube.com/oembed?"
ONLY_SONGS = "EgWKAQIIAWoKEAkQBRADEAoQEA=="     # the "Songs" filter of YouTube Music
ONLY_ALBUMS = "EgWKAQIYAWoKEAkQBRADEAoQEA=="    # and its "Albums" filter
ALBUM = re.compile(r"OLAK5uy_[\w-]{20,60}")      # the songs of an album, as a playlist
ID = re.compile(r"[\w-]{11}|sc:\d+")            # of a song on YouTube, or on SoundCloud
PLAYLIST = re.compile(r"youtube\.com/(?:playlist\?\S*?\blist=|browse/VL)([\w-]{10,})")
ALBUM_LINK = re.compile(r"youtube\.com/(?:playlist\?\S*?\blist=(OLAK5uy_[\w-]+)|browse/(MPREb_[\w-]+))")      # both kinds that YouTube Music gives
NOISE = re.compile(
    r"\s*[\(\[【]\s*(?:the\s+)?(?:official|offical|lyrics?|lyric video|audio|video|music video|visuali[sz]er|clip officiel|"
    r"hd|hq|4k|m/?v|full song|remastered in 4k)\b[^)\]】]*[\)\]】]", re.I)


def say(event, **data):
    sys.stdout.write(json.dumps({"event": event, **data}, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def write_json(path, data):
    """Replace the file in one step, so a crash never leaves half of it."""
    part = path.with_suffix(".part")
    part.write_text(json.dumps(data, ensure_ascii=False, indent=1))
    part.replace(path)


def read_json(path, empty):
    try:
        data = json.loads(path.read_text())
        return data if isinstance(data, type(empty)) else empty
    except (OSError, ValueError):
        return empty


def music_dir():
    try:
        config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "user-dirs.dirs"
        found = re.search(r'^XDG_MUSIC_DIR="(.+)"', config.read_text(), re.M)
        if found:
            return Path(found[1].replace("$HOME", str(Path.home())))
    except OSError:
        pass
    return Path.home() / "Music"


def number(tag):
    """"3/12" is track 3."""
    found = re.match(r"\s*(\d+)", str(tag or ""))
    return int(found[1]) if found else 0


def split_name(title, channel):
    """Song and artist from the title and the channel of a video."""
    artist = re.sub(r"\s*-\s*Topic$|\s*VEVO$", "", channel or "").strip()
    song = NOISE.sub("", title or "").strip(" -–|") or (title or "").strip()
    parts = re.split(r"\s+[-–—]\s+", song, maxsplit=1)
    if len(parts) == 2 and all(parts):
        def plain(text):
            return re.sub(r"\W", "", text).lower()
        if plain(parts[1]) == plain(artist):
            return parts[0], parts[1]
        return parts[1], parts[0]
    return song, artist


def tidy(title, artist):
    """The names a song goes by: without "(Official Video)", and without the artist in front of the title."""
    song = NOISE.sub("", title).strip(" -–|") or title
    parts = re.split(r"\s+[-–—]\s+", song, maxsplit=1)
    if artist and len(parts) == 2 and all(parts):
        if parts[0].casefold() == artist.casefold():
            return parts[1], artist
        # "One & Two - Song" by "One": the title knows more
        if re.search(r"(?<!\w)" + re.escape(artist) + r"(?!\w)", parts[0], re.I):
            return parts[1], parts[0]
    return song, artist


def address(id_):
    return "https://api.soundcloud.com/tracks/" + id_[3:] if id_.startswith("sc:") else "https://www.youtube.com/watch?v=" + id_


def every(data, key):
    """All values of that key, however deep they are."""
    if isinstance(data, dict):
        if key in data:
            yield data[key]
        data = list(data.values())
    if isinstance(data, list):
        for part in data:
            yield from every(part, key)


def file_name(text):
    return re.sub(r'[\x00-\x1f/\\:*?"<>|]', "_", text).strip(" .")[:150] or "song"


def problem(text):
    """The kind of a yt-dlp error, for a message in the user's language."""
    text = text.lower()
    if "not a bot" in text or "sign in to confirm" in text or "429" in text:
        return "blocked"
    if "resolve" in text or "network is unreachable" in text or "timed out" in text or "connection" in text:
        return "offline"
    if "unavailable" in text or "private" in text or "removed" in text or "not available" in text:
        return "unavailable"
    if "no space left" in text:
        return "full"
    return "failed"


async def run(*argv):
    proc = await asyncio.create_subprocess_exec(
        *argv, stdin=asyncio.subprocess.DEVNULL, stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.PIPE)
    out, err = await proc.communicate()
    return proc.returncode, out, err.decode("utf-8", "replace")


def main_colour(pixels):
    """The colour a cover stands for: the strongest hue in it, not the average of everything."""
    parts = [[0.0, 0.0, 0.0, 0.0] for _ in range(18)]
    grey = [0, 0, 0]
    count = len(pixels) // 3
    for i in range(0, count * 3, 3):
        red, green, blue = pixels[i:i + 3]
        hue, strong, light = colorsys.rgb_to_hsv(red / 255, green / 255, blue / 255)
        grey = [grey[0] + red, grey[1] + green, grey[2] + blue]
        weight = strong * strong * light if light > 0.15 else 0
        part = parts[int(hue * 18) % 18]
        for n, value in enumerate((red * weight, green * weight, blue * weight, weight)):
            part[n] += value
    best = max(parts, key=lambda part: part[3])
    if not count:
        return ""
    if best[3] < count * 0.01:
        return "#%02x%02x%02x" % tuple(round(value / count) for value in grey)
    return "#%02x%02x%02x" % tuple(min(255, round(best[n] / best[3])) for n in range(3))


def stop(proc):
    """End a program and everything it started. Each one runs in a group of its own."""
    if proc and proc.returncode is None:
        try:
            os.killpg(proc.pid, signal.SIGTERM)
        except ProcessLookupError:
            pass


class Library:
    def __init__(self, data, cache, music):
        self.music = music
        self.covers = cache / "covers"
        self.covers.mkdir(parents=True, exist_ok=True)
        self.seen_file = cache / "songs.json"
        self.ids_file = data / "downloads.json"
        self.lists_file = data / "playlists.json"
        self.pictures = data / "pictures"
        self.stats_file = data / "stats.json"
        self.stats = {"songs": {}, "seconds": 0, **read_json(self.stats_file, {})}
        self.seen = read_json(self.seen_file, {})
        self.ids = read_json(self.ids_file, {})
        self.lists = read_json(self.lists_file, [])
        self.songs = {}
        self.tidy = True
        self.online = True
        self.jellyfin = Jellyfin(cache)
        self.host = None                # the server that the player set up itself, if it did
        self.syncing = asyncio.Lock()
        self.loved_meanwhile = {}       # hearts clicked while the server was being asked
        self.lock = asyncio.Lock()
        self.ready = asyncio.Event()

    def cover_file(self, path):
        return self.covers / (hashlib.sha1(path.encode()).hexdigest() + ".jpg")

    async def probe(self, path, stat):
        code, out, _ = await run("ffprobe", "-v", "error", "-show_entries",
                                 "format=duration:format_tags:stream=codec_type:stream_tags", "-of", "json", "file:" + path)
        try:
            info = json.loads(out) if code == 0 else {}
        except ValueError:
            info = {}
        streams = info.get("streams", [])
        if not any(s.get("codec_type") == "audio" for s in streams):
            return None
        tags = {}
        for source in [info.get("format", {})] + streams:
            for key, value in (source.get("tags") or {}).items():
                tags.setdefault(key.lower(), value)
        title, artist = tags.get("title", ""), tags.get("artist", "")
        if not title:
            title, artist = split_name(Path(path).stem, artist)
        cover = self.cover_file(path)
        if any(s.get("codec_type") == "video" for s in streams):
            await run("ffmpeg", "-v", "error", "-nostdin", "-y", "-i", "file:" + path, "-an", "-frames:v", "1",
                      "-vf", "scale='min(600,iw)':-2", "-q:v", "3", "file:" + str(cover))
        return {"stamp": [stat.st_mtime, stat.st_size], "title": title, "artist": artist, "album": tags.get("album", ""),
                "albumArtist": tags.get("album_artist", ""), "v": 2, "track": number(tags.get("track")), "disc": number(tags.get("disc")) or 1,
                "seconds": round(float(info.get("format", {}).get("duration") or 0))}

    async def scan(self):
        try:
            async with self.lock:
                await self._scan()
        finally:
            self.ready.set()

    async def _scan(self):
        found = {}
        for folder, dirs, files in os.walk(self.music):
            dirs[:] = [d for d in dirs if not d.startswith(".")]
            for name in files:
                if Path(name).suffix.lower() in AUDIO and not name.startswith("."):
                    path = os.path.join(folder, name)
                    try:
                        found[path] = os.stat(path)
                    except OSError:
                        pass
        gate = asyncio.Semaphore(6)

        async def look(path, stat):
            async with gate:
                return path, await self.probe(path, stat)

        new = [(p, s) for p, s in found.items() if self.seen.get(p, {}).get("stamp") != [s.st_mtime, s.st_size] or self.seen[p].get("v") != 2]
        new.sort(key=lambda entry: -entry[1].st_mtime)
        many = len(new) > 24
        for start in range(0, len(new), 24):
            if many:        # a big folder takes a while: show what is known already
                self.build(found)
                self.tell()
                self.ready.set()
                say("scan", done=start, total=len(new))
            for path, song in await asyncio.gather(*(look(p, s) for p, s in new[start:start + 24])):
                if song:
                    self.seen[path] = song
                else:
                    self.seen.pop(path, None)
        gone = [p for p in self.seen if p not in found]
        for path in gone:
            del self.seen[path]
            if str(path).startswith(str(self.music)):
                self.cover_file(path).unlink(missing_ok=True)

        async def paint(path):
            async with gate:
                _, out, _ = await run("ffmpeg", "-v", "error", "-nostdin", "-i", "file:" + str(self.cover_file(path)),
                                      "-frames:v", "1", "-vf", "scale=24:24", "-f", "rawvideo", "-pix_fmt", "rgb24", "-")
                self.seen[path]["colour"] = main_colour(out)

        plain = [p for p, s in self.seen.items() if "colour" not in s and self.cover_file(p).exists()]
        await asyncio.gather(*(paint(p) for p in plain))
        if new or gone or plain:
            write_json(self.seen_file, self.seen)
        self.build(found)
        self.tell()
        say("scan", done=0, total=0)

    def folder_of(self, path):
        """The name of the folder a song lies in, which is its album when the file names none."""
        folder = Path(path).parent
        return "" if folder == self.music else folder.name

    def build(self, found):
        by_path = {path: vid for vid, path in self.ids.items()}
        self.songs = {}
        for path, s in self.seen.items():
            if path not in found:
                continue
            title, artist = tidy(s["title"], s["artist"]) if self.tidy else (s["title"], s["artist"])
            cover = self.cover_file(path)
            self.songs[path] = {
                "path": path, "title": title, "artist": artist, "album": s["album"] or self.folder_of(path), "seconds": s["seconds"],
                "albumId": "", "albumArtist": s.get("albumArtist", ""), "track": s.get("track", 0), "disc": s.get("disc", 1),
                "added": s["stamp"][0], "id": by_path.get(path, ""), "colour": s.get("colour", ""),
                "cover": str(cover) if cover.exists() else ""}
        self.add_remote()

    async def config(self, values):
        self.online = bool(values.get("online", True))
        moved = self.jellyfin.configure(values.get("jellyfinUrl"), values.get("jellyfinKey"), values.get("jellyfinUser"))
        if moved:
            say("jellyfin", users=self.jellyfin.users)
        wanted = bool(values.get("tidyNames", True))
        changed, self.tidy = moved or wanted != self.tidy, wanted
        if moved:       # before anything waits, so a first "play" already finds these songs
            self.songs = {p: s for p, s in self.songs.items() if not p.startswith(PREFIX)}
            self.add_remote()
        if changed and self.ready.is_set():
            async with self.lock:
                self.build(dict.fromkeys(self.songs))
                self.tell()
        if moved:
            await self.sync()

    def add_remote(self):
        for path, song in self.jellyfin.items.items():
            if song.get("file") in self.songs:      # a server on this computer has the same files
                continue
            cover = self.covers / f"jf-{song['image']}.jpg"
            self.songs[path] = {**{k: v for k, v in song.items() if k not in ("image", "file")}, "path": path, "id": "",
                                "colour": read_json(cover.with_suffix(".json"), {}).get("colour", ""),
                                "cover": str(cover) if song["image"] and cover.exists() else ""}

    async def sync(self):
        """Ask the server for its songs, then for the pictures that are still missing."""
        server = self.jellyfin
        if not server.set_up or not self.online:
            return
        async with self.syncing:
            url = server.url
            if self.host:
                await self.host.awake(url)
            self.loved_meanwhile = {}
            try:
                found = await asyncio.to_thread(server.fetch)
            except urllib.error.HTTPError as error:
                say("notice", kind="jellyfin_auth" if error.code in (401, 403) else "jellyfin")
                return
            except (OSError, ValueError, KeyError):
                say("notice", kind="jellyfin")
                return
            if url != server.url:
                return
            for path, value in self.loved_meanwhile.items():
                if path in found and "favorite" in found[path]:
                    found[path]["favorite"] = value
            say("jellyfin", users=server.users)
            if found and not server.user:
                say("notice", kind="jellyfin_user")
            server.items = found
            server.save()
            await self.refresh_remote()
            gate = asyncio.Semaphore(4)

            async def picture(image):
                target = self.covers / f"jf-{image}.jpg"
                if target.exists():
                    return False
                async with gate:
                    if not self.online:
                        return False
                    try:
                        data = await asyncio.to_thread(server.read, f"/Items/{image}/Images/Primary", maxWidth=600, format="Jpg")
                    except OSError:
                        return False
                    target.write_bytes(data)
                    _, out, _ = await run("ffmpeg", "-v", "error", "-nostdin", "-i", "file:" + str(target),
                                          "-frames:v", "1", "-vf", "scale=24:24", "-f", "rawvideo", "-pix_fmt", "rgb24", "-")
                    write_json(target.with_suffix(".json"), {"colour": main_colour(out)})
                    return True

            images = sorted({s["image"] for s in found.values() if s["image"]})
            for start in range(0, len(images), 24):
                if any(await asyncio.gather(*(picture(i) for i in images[start:start + 24]))):
                    await self.refresh_remote()

    async def love(self, path, value):
        server = self.jellyfin
        song = server.items.get(path)
        if not song or "favorite" not in song or not server.user:
            self.note(path, loved=value)        # a local file, or no user to ask for
            return

        def show(value):
            self.loved_meanwhile[path] = value
            for entry in (server.items.get(path), self.songs.get(path)):
                if entry:
                    entry["favorite"] = value
            self.tell()

        if not self.online:
            say("notice", kind="network")
            return
        before = song["favorite"]
        show(value)
        try:
            await asyncio.to_thread(server.favorite, path, value)
            server.save()
        except (OSError, ValueError):
            show(before)
            say("notice", kind="jellyfin_love")

    async def refresh_remote(self):
        async with self.lock:
            self.songs = {p: s for p, s in self.songs.items() if not p.startswith(PREFIX)}
            self.add_remote()
            self.tell()

    def tell(self):
        songs = []
        for song in sorted(self.songs.values(), key=lambda s: -s["added"]):
            own = self.stats["songs"].get(song["path"], {})
            songs.append({**song, "plays": own.get("plays", 0), "last": own.get("last", 0), "loved": song.get("favorite", own.get("loved", False))})
        say("library", folder=str(self.music), songs=songs, listened=self.stats["seconds"])

    def note(self, path, **values):
        """Remember something about a song: how often it played, or that it is loved."""
        self.stats["songs"].setdefault(path, {}).update(values)
        write_json(self.stats_file, self.stats)
        self.tell()

    def played(self, path):
        self.note(path, plays=self.stats["songs"].get(path, {}).get("plays", 0) + 1, last=round(time.time()))

    def tell_lists(self):
        # of a playlist from a file, only the songs that are still missing matter to the window
        say("playlists", playlists=[{**{k: v for k, v in p.items() if k not in ("plan", "from")}, "cover": self.picture(p), "missing": [
            {"title": s["title"], "artist": s["artist"], "seconds": s["seconds"]} for s in p.get("plan", []) if not s.get("path")]} for p in self.lists])

    def picture(self, entry):
        """The picture that was chosen for a playlist, or nothing."""
        path = self.pictures / str(entry.get("cover") or "-")
        return str(path) if path.is_file() else ""

    async def dress(self, id_, path, colour):
        """Give a playlist a picture, cut square. It is a copy, so the original can be moved. No path takes it away."""
        entry = self.change(id_)
        if not entry:
            return
        name = ""
        if path:
            if not shutil.which("ffmpeg"):
                say("notice", kind="ffmpeg")
                return
            self.pictures.mkdir(exist_ok=True)
            name = f"{id_}-{time.time_ns():x}.jpg"
            target = self.pictures / name
            # the colour lies behind pictures that are see-through
            back = colour if re.fullmatch(r"#[0-9a-fA-F]{6}", colour) else "#808080"
            code, _, _ = await run("ffmpeg", "-v", "error", "-nostdin", "-y", "-f", "lavfi", "-i", f"color={back}:s=600x600", "-i", "file:" + path,
                                   "-filter_complex", "[1]crop='min(iw,ih)':'min(iw,ih)',scale=600:600[p];[0][p]overlay=format=auto",
                                   "-frames:v", "1", "-q:v", "3", "file:" + str(target))
            if code != 0 or self.change(id_) is not entry:
                target.unlink(missing_ok=True)
                if code != 0:
                    say("notice", kind="picture")
                return
        self.undress(entry)
        if name:
            entry["cover"] = name
        self.save_lists()

    def undress(self, entry):
        old = self.picture(entry)
        if old:
            os.unlink(old)
        entry.pop("cover", None)

    def change(self, id_):
        return next((p for p in self.lists if p.get("id") == id_), None)

    def new_list(self, name, songs):
        entry = {"id": "%x" % time.time_ns(), "name": str(name).strip()[:80] or "?", "songs": songs}
        self.lists.append(entry)
        self.save_lists()
        return entry

    def save_lists(self):
        write_json(self.lists_file, self.lists)
        self.tell_lists()

    async def remove(self, path):
        """Move a song to the trash. Only songs of the library, never another file."""
        if path not in self.songs or path.startswith(PREFIX):
            return False
        words = Path(path).with_suffix(".lrc")      # goes along, unless another song has the same name
        shared = any(p != path and Path(p).with_suffix(".lrc") == words for p in self.songs)
        code, _, err = await run("gio", "trash", "--", path) if shutil.which("gio") else (1, b"", "")
        if code != 0:
            say("notice", kind="trash")
            return False
        if words.is_file() and not shared:
            await run("gio", "trash", "--", str(words))
        self.stats["songs"].pop(path, None)
        write_json(self.stats_file, self.stats)
        self.ids = {vid: p for vid, p in self.ids.items() if p != path}
        write_json(self.ids_file, self.ids)
        for entry in self.lists:
            entry["songs"] = [p for p in entry["songs"] if p != path]
        self.save_lists()
        await self.scan()
        return True


class Lyrics:
    """Words of a song: from a .lrc file beside it, from its tags, or from lrclib.net when that is allowed."""
    def __init__(self, library, cache):
        self.library = library
        self.folder = cache / "lyrics"
        self.folder.mkdir(parents=True, exist_ok=True)
        self.online = False
        self.wanted = ""

    async def find(self, path):
        self.wanted = path
        song = self.library.songs.get(path)
        if not song:
            return
        text, source = await self.own(path), "file"
        if not text and self.online:
            text, source = await self.fetch(song)
        elif not text:
            source = "off"
        if self.wanted == path:
            lines = self.lines(text)
            say("lyrics", path=path, lines=lines, timed=any(line[0] >= 0 for line in lines), source=source)

    async def keep(self, path):
        """Save the words of a downloaded song as a .lrc file beside it. One that is there stays."""
        song, file = self.library.songs.get(path), Path(path).with_suffix(".lrc")
        if not song or not self.online or file.exists():
            return
        text, _ = await self.fetch(song)
        if not text or not os.path.exists(path):
            return
        try:
            with open(file, "x", encoding="utf-8") as out:
                out.write(text.strip() + "\n")
        except OSError:
            pass        # the player still finds them online

    async def own(self, path):
        if path.startswith(PREFIX):
            return await asyncio.to_thread(self.library.jellyfin.lyrics, path) if self.library.online else ""
        try:
            return Path(path).with_suffix(".lrc").read_text("utf-8", "replace")
        except OSError:
            pass
        _, out, _ = await run("ffprobe", "-v", "error", "-show_entries", "format_tags:stream_tags", "-of", "json", "file:" + path)
        try:
            info = json.loads(out)
        except ValueError:
            return ""
        for source in [info.get("format", {})] + info.get("streams", []):
            for key, value in (source.get("tags") or {}).items():
                if "lyrics" in key.lower() and str(value).strip():
                    return str(value)
        return ""

    async def fetch(self, song):
        kept = self.folder / (hashlib.sha1(song["path"].encode()).hexdigest() + ".json")
        old = read_json(kept, {})
        names = [song["title"], song["artist"]]
        if old.get("text") or (old.get("names") == names and time.time() - old.get("at", 0) < 7 * 86400):
            return old.get("text", ""), "silent" if old.get("silent") else "online"
        try:
            text, silent = await asyncio.to_thread(self.ask, song)
        except urllib.error.HTTPError:
            text, silent = "", False
        except (OSError, ValueError):
            return "", "offline"
        write_json(kept, {"text": text, "silent": silent, "names": names, "at": time.time()})
        return text, "silent" if silent else "online"

    @staticmethod
    def ask(song):
        """The words, and whether the song is known to have none."""
        def get(what, **values):
            url = LYRICS + what + "?" + urllib.parse.urlencode(values)
            with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "serpantinum-music-player"}), timeout=12) as got:
                return json.loads(got.read(1 << 21))
        names = {"track_name": song["title"], "artist_name": song["artist"]}
        found = []
        try:
            found = [get("get", duration=song["seconds"], **names)]
        except urllib.error.HTTPError as error:
            if error.code != 404:
                raise
        if found and found[0].get("instrumental"):
            return "", True
        if not found or not found[0].get("syncedLyrics"):       # another entry may have the times
            found += get("search", **names)

        def alike(one, two):
            one, two = (re.sub(r"\W", "", str(text or "")).casefold() for text in (one, two))
            return bool(one and two) and (one in two or two in one)
        # the search also finds songs that only share a word
        found = [f for f in found if alike(f.get("trackName"), song["title"])]
        near = [f for f in found if abs((f.get("duration") or 0) - song["seconds"]) <= 6]
        # words from another length are a guess, so not when the right one is known to have none
        silent = any(f.get("instrumental") for f in near)
        found = [] if silent else [f for f in found if alike(f.get("artistName"), song["artist"])]
        for key, choices in (("syncedLyrics", near), ("plainLyrics", near), ("plainLyrics", found)):
            for entry in choices:
                if entry.get(key):
                    return entry[key], False
        return "", silent

    @staticmethod
    def lines(text):
        """[[seconds, words], ...] in order; seconds are -1 when the text has no times."""
        moved = re.search(r"\[offset:\s*([+-]?\d+)\s*\]", text or "")
        shift = int(moved[1]) / 1000 if moved else 0
        timed, plain = [], []
        for line in (text or "").splitlines():
            times = re.findall(r"\[(\d+):(\d+(?:[.:]\d+)?)\]", line)
            words = re.sub(r"\[[^\]]*\]|<\d+:[\d.:]+>", "", line).strip()
            for minutes, seconds in times:
                timed.append([max(0, round(int(minutes) * 60 + float(seconds.replace(":", ".")) - shift, 2)), words])
            if not times and not re.match(r"\s*\[\w+:", line):
                plain.append([-1, words])
        if timed:
            return sorted(timed, key=lambda line: line[0])
        while plain and not plain[-1][1]:
            plain.pop()
        return plain


class Downloads:
    def __init__(self, library, lyrics, data, cache):
        self.library = library
        self.lyrics = lyrics
        self.work = cache / "downloading"
        shutil.rmtree(self.work, ignore_errors=True)
        self.at_once = 2
        self.gate = asyncio.Semaphore(self.at_once)
        self.sets = {}      # playlist: the ids of a YouTube playlist that goes into it, in order
        self.albums = {}    # id of an album: its name, artist, year and, once asked for, songs
        self.parts = {}     # id of a song: the album that it is downloaded for
        self.looking = set()    # every yt-dlp that reads the songs of an album
        self.asked = None   # the last search for albums
        self.results = 20
        self.online = True
        self.format = "best"
        self.recent_file = data / "searches.json"
        self.recent = read_json(self.recent_file, [])
        self.running = {}
        self.tasks = {}     # id of a song: the work on its download
        self.wrong = {}     # and why the last one failed
        self.finding = None
        self.query = ""

    def config(self, values):
        self.online = bool(values.get("online", True))
        self.results = max(5, min(50, int(values.get("results", 20))))
        self.format = values.get("format", "best")
        at_once = max(1, min(6, int(values.get("atOnce", 2))))
        if at_once != self.at_once:     # a new gate forgets who is inside, so only when it has to be
            self.at_once = at_once
            self.gate = asyncio.Semaphore(at_once)
        if not self.online:
            self.disconnect()

    def disconnect(self):
        """The network permission is gone: end every search and download that still uses it."""
        for proc in self.looking:
            stop(proc)
        if self.finding:
            stop(self.finding)
            self.finding = None
            say("results", query=self.query, items=[], problem="network")
        for id_, proc in list(self.running.items()):
            # when yt-dlp has ended, only work on this computer is left
            if proc is None or proc.returncode is None:
                stop(self.running.pop(id_))
                self.fail(id_, "network")

    def remember(self, query):
        self.recent = ([query] + [q for q in self.recent if q.lower() != query.lower()])[:8] if query else []
        write_json(self.recent_file, self.recent)
        self.tell()

    def tell(self):
        say("recent", items=self.recent)

    async def search(self, query, source="all"):
        """Songs by name, from YouTube Music ("youtube"), SoundCloud ("soundcloud") or both, or what a link leads to."""
        self.query, self.asked = query, None
        stop(self.finding)
        self.finding = None
        if not self.online or not shutil.which("yt-dlp"):
            say("results", query=query, items=[], problem="yt-dlp" if self.online else "network")
            return
        album, link, whole = ALBUM_LINK.search(query), LINK.search(query), PLAYLIST.search(query)
        if album:
            await self.search_link(query, album[1] or album[2])
            return
        if not link and not whole and source == "youtube":
            await self.search_songs(query, None)
            return
        wanted = ("https://www.youtube.com/watch?v=" + link[1] if link else
                  "https://www.youtube.com/playlist?list=" + whole[1] if whole else f"scsearch{self.results}:{query}")
        proc = self.finding = await asyncio.create_subprocess_exec(
            "yt-dlp", "--ignore-config", "--no-playlist", "--flat-playlist", "--no-warnings", "--playlist-end", "200", "-J", "--", wanted,
            stdin=asyncio.subprocess.DEVNULL, stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.PIPE,
            start_new_session=True)
        if not self.online:     # taken away while yt-dlp was starting
            self.disconnect()
            await proc.communicate()
            return
        if not link and not whole:
            await self.search_songs(query, proc, source != "soundcloud")
            return
        out, err = await proc.communicate()
        if self.finding is not proc or self.query != query:
            return
        self.finding = None
        try:
            found = json.loads(out)
            entries = [found] if link else found.get("entries") or []
        except ValueError:
            say("results", query=query, items=[], problem=problem(err.decode("utf-8", "replace")))
            return
        items = []
        for entry in self.playable(entries):
            title, artist = split_name(entry.get("title"), entry.get("channel") or entry.get("uploader"))
            items.append({"id": entry["id"], "title": title, "artist": artist, "seconds": round(entry["duration"]),
                          "cover": f"https://i.ytimg.com/vi/{entry['id']}/mqdefault.jpg", "music": "music.youtube.com" in query})
        say("results", query=query, items=items, problem="", list=str(found.get("title") or "") if whole else "")

    @staticmethod
    def playable(entries):
        """Each song once. Channels, live streams and private videos have no length."""
        known = set()
        for entry in entries:
            id_ = str(entry.get("id") or "")
            if re.fullmatch(r"[\w-]{11}", id_) and entry.get("duration") and id_ not in known:
                known.add(id_)
                yield entry

    async def search_albums(self, query):
        """Albums of YouTube Music. SoundCloud can't be asked for them."""
        mine = self.asked = object()
        self.query = query
        stop(self.finding)
        self.finding = None
        items, wrong = [], ""
        if self.online:
            try:
                items = (await asyncio.to_thread(self.youtube_albums, query))[:self.results]
            except urllib.error.HTTPError as error:
                wrong = problem(str(error))
            except OSError:
                wrong = "offline"
            except ValueError:
                wrong = "failed"
        if self.asked is not mine:
            return
        if not self.online:     # also when it was taken away in between
            items, wrong = [], "network"
        for item in items:
            self.albums.setdefault(item["id"], {"songs": []}).update(name=item["title"], artist=item["artist"], year=item["year"])
        say("results", query=query, items=items, problem=wrong, list="", albums=True)
        if items:
            self.remember(query)

    async def open_album(self, cmd):
        """Tell the songs of an album. Returns them too."""
        id_ = str(cmd["id"])
        album = self.albums.setdefault(id_, {"songs": []})
        album.update(name=str(cmd["title"]), artist=str(cmd["artist"]), year=str(cmd.get("year", "")))
        wrong = "" if album["songs"] else await self.read_album(id_, album)
        say("album", id=id_, items=album["songs"], problem=wrong)
        return album["songs"]

    async def read_album(self, id_, album):
        """Ask YouTube for the songs of an album. Returns what went wrong."""
        if not self.online:
            return "network"
        if not ALBUM.fullmatch(id_):
            return "failed"
        if not shutil.which("yt-dlp"):
            return "yt-dlp"
        found, wrong = await self.look("--flat-playlist", "--playlist-end", "200", "--", "https://www.youtube.com/playlist?list=" + id_)
        if not wrong:
            album["songs"] = self.songs_of(found, album["artist"])
        return wrong or ("" if album["songs"] else "unavailable")

    async def look(self, *what):
        """Ask yt-dlp about something. Returns its answer, and what went wrong."""
        proc = await asyncio.create_subprocess_exec(
            "yt-dlp", "--ignore-config", "--no-warnings", "-J", *what,
            stdin=asyncio.subprocess.DEVNULL, stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.PIPE, start_new_session=True)
        self.looking.add(proc)
        if not self.online:     # taken away while yt-dlp was starting
            stop(proc)
        out, err = await proc.communicate()
        self.looking.discard(proc)
        if not self.online:
            return {}, "network"
        try:
            return dict(json.loads(out)), ""
        except (ValueError, TypeError):
            return {}, problem(err.decode("utf-8", "replace"))

    def songs_of(self, found, artist):
        """The songs of an album. Their titles are right as they are, also with a dash in them."""
        return [{
            "id": entry["id"], "title": entry.get("title") or "?",
            "artist": re.sub(r"\s*-\s*Topic$", "", entry.get("channel") or entry.get("uploader") or "") or artist, "music": True,
            "seconds": round(entry["duration"]), "cover": f"https://i.ytimg.com/vi/{entry['id']}/mqdefault.jpg"} for entry in self.playable(found.get("entries") or [])]

    async def search_link(self, query, id_):
        """The one album that a link leads to, shown like an album that was searched for."""
        mine = self.asked = object()
        found, wrong = await self.look("--flat-playlist", "--playlist-end", "200", "--", "https://music.youtube.com/" + ("browse/" if id_.startswith("MPREb_") else "playlist?list=") + id_)
        if self.asked is not mine:
            return
        items, id_ = [], str(found.get("id") or "")
        songs = self.songs_of(found, "") if ALBUM.fullmatch(id_) else []
        if songs:
            names = [song["artist"] for song in songs]
            name, artist = re.sub(r"^Album - ", "", str(found.get("title") or "?")), max(names, key=names.count)
            self.albums[id_] = {"songs": songs, "name": name, "artist": artist, "year": ""}
            items = [{"id": id_, "title": name, "artist": artist, "year": "", "kind": "Album", "cover": songs[0]["cover"]}]
        say("results", query=query, items=items, problem=wrong or ("" if items else "unavailable"), list="", albums=True)

    @staticmethod
    def about(id_):
        """The names of a song that only its link is known of."""
        with urllib.request.urlopen(ABOUT + urllib.parse.urlencode({"format": "json", "url": address(id_)}), timeout=12) as got:
            found = json.loads(got.read(1 << 20))
        title, artist = split_name(found.get("title"), found.get("author_name"))
        return {"id": id_, "title": title, "artist": artist}

    async def from_soundcloud(self, query):
        """A few songs of SoundCloud, or none when it can't be asked: it is only the second choice."""
        if not self.online or not shutil.which("yt-dlp"):
            return []
        found, _ = await self.look("--flat-playlist", "--", f"scsearch5:{query}")
        return self.soundcloud(found)

    def part(self, album_id, id_):
        """Remember that a song is downloaded for that album."""
        album = self.albums.get(album_id, {"songs": []})
        place = next((n for n, song in enumerate(album["songs"], 1) if song["id"] == id_), 0)
        if place:
            self.parts[id_] = {"album": album["name"], "artist": album["artist"], "year": album["year"], "track": place, "of": len(album["songs"])}

    async def start_album(self, cmd):
        """Download every song of an album that isn't there yet."""
        joined = False
        for song in await self.open_album(cmd):
            path = self.library.ids.get(song["id"])
            self.part(str(cmd["id"]), song["id"])
            if path in self.library.songs:
                joined = self.join(path, self.parts.pop(song["id"])) or joined
            else:
                self.start(song["id"], song["title"], song["artist"])
        if joined:
            await self.library.scan()

    def join(self, path, about):
        """A song that was downloaded alone before goes on its album too. The file stays where it is."""
        if self.library.songs[path].get("albumArtist") or not importlib.util.find_spec("mutagen"):
            return False
        try:
            before = os.stat(path)
            self.tag(path, about=about)
            os.utime(path, ns=(before.st_atime_ns, before.st_mtime_ns))     # it isn't new
        except OSError:
            return False
        self.library.seen.pop(path, None)
        return True

    async def search_songs(self, query, proc, music=True):
        """Songs from YouTube Music and, through the yt-dlp that is already running, from SoundCloud, in turns."""
        mine = self.asked = object()

        async def nothing(answer):
            return answer
        (out, err), youtube = await asyncio.gather(
            proc.communicate() if proc else nothing((b"{}", b"")),
            asyncio.to_thread(self.youtube, query) if music else nothing([]), return_exceptions=True)
        if self.asked is not mine or self.finding is not proc:
            return
        self.finding = None
        if not self.online:     # taken away in between
            say("results", query=query, items=[], problem="network")
            return
        errors = ""
        if isinstance(youtube, Exception):
            errors, youtube = str(youtube), []
        try:
            soundcloud = self.soundcloud(json.loads(out))
        except (ValueError, AttributeError):    # nothing, or "null"
            errors, soundcloud = err.decode("utf-8", "replace") + errors, []
        items, known = [], set()
        for item in (i for pair in itertools.zip_longest(youtube, soundcloud) for i in pair if i):
            name = (item["title"].casefold(), item["artist"].casefold())
            if name not in known:
                known.add(name)
                items.append(item)
        items = items[:self.results]
        # one of the two is enough
        say("results", query=query, items=items, problem=problem(errors) if errors and not items else "", list="")
        if items:
            self.remember(query)

    @staticmethod
    def ask_music(query, only):
        """What the search of YouTube Music answers, with one of its filters."""
        body = {"context": {"client": {"clientName": "WEB_REMIX", "clientVersion": "1.20241111.01.00", "hl": "en"}},
                "query": query, "params": only}
        ask = urllib.request.Request(SONGS, json.dumps(body).encode(), {
            "Content-Type": "application/json", "User-Agent": "Mozilla/5.0", "Origin": "https://music.youtube.com"})
        with urllib.request.urlopen(ask, timeout=12) as got:
            return json.loads(got.read(1 << 23))

    @staticmethod
    def youtube_albums(query):
        items = []
        for entry in every(Downloads.ask_music(query, ONLY_ALBUMS), "musicResponsiveListItemRenderer"):
            id_ = next((i for i in every(entry, "playlistId") if ALBUM.fullmatch(str(i))), "")
            # the name, then "Album • artist • 2001"
            texts = ["".join(str(run.get("text", "")) for run in runs) for runs in every(entry.get("flexColumns"), "runs")]
            about = texts[1].split(" • ") if len(texts) > 1 else []
            if not id_ or len(about) < 2 or about[0] == "Single" or any(i["id"] == id_ for i in items):
                continue
            year = about.pop() if re.fullmatch(r"\d{4}", about[-1]) else ""
            covers = [c.get("url", "") for some in every(entry.get("thumbnail"), "thumbnails") for c in some]
            items.append({"id": id_, "title": texts[0], "artist": " • ".join(about[1:]), "year": year, "kind": about[0],
                          "cover": re.sub(r"=w\d+-h\d+", "=w300-h300", covers[-1]) if covers else ""})
        return items

    @staticmethod
    def youtube(query):
        """What YouTube Music has as a song, so no videos. yt-dlp can search there too, but tells no artist and no length."""
        found = Downloads.ask_music(query, ONLY_SONGS)
        items = []
        for entry in every(found, "musicResponsiveListItemRenderer"):
            id_ = str((entry.get("playlistItemData") or {}).get("videoId") or "")
            # the title, then "artist • album • 3:20"
            texts = ["".join(str(run.get("text", "")) for run in runs) for runs in every(entry.get("flexColumns"), "runs")]
            if not ID.fullmatch(id_) or len(texts) < 2:
                continue
            about = texts[1].split(" • ")
            length = re.fullmatch(r"(?:(\d+):)?(\d+):(\d\d)", about[-1])
            if not length:
                continue
            hours, minutes, seconds = (int(n or 0) for n in length.groups())
            covers = [c.get("url", "") for some in every(entry.get("thumbnail"), "thumbnails") for c in some]
            items.append({"id": id_, "title": texts[0], "artist": about[0], "seconds": hours * 3600 + minutes * 60 + seconds, "music": True,
                          "cover": re.sub(r"=w\d+-h\d+", "=w300-h300", covers[-1]) if covers else ""})
        return items

    @staticmethod
    def soundcloud(found):
        items = []
        for entry in found.get("entries") or []:
            id_, length = "sc:" + str(entry.get("id")), entry.get("duration")
            # exactly 30 seconds is the taste of a song that only paying listeners get
            if not ID.fullmatch(id_) or not length or length == 30:
                continue
            title, artist = split_name(entry.get("title"), entry.get("uploader"))
            items.append({"id": id_, "title": title, "artist": artist, "seconds": round(length),
                          "cover": next((t["url"] for t in entry.get("thumbnails") or [] if t.get("id") == "t300x300"), "")})
        return items

    def start_all(self, name, items):
        """Download a whole YouTube playlist into a playlist of the same name."""
        items = [i for i in items if re.fullmatch(r"[\w-]{11}", str(i.get("id")))]
        ids = [i["id"] for i in items]
        have = [self.library.ids[i] for i in ids if self.library.ids.get(i) in self.library.songs]
        entry = self.library.new_list(name, list(dict.fromkeys(have)))
        self.sets[entry["id"]] = ids
        for item in items:
            if self.library.ids.get(item["id"]) not in self.library.songs:
                self.start(item["id"], str(item["title"]), str(item["artist"]))

    def sort_in(self, id_, path):
        """Put a finished song where it was in the YouTube playlist, whichever download ends first."""
        for list_id, ids in self.sets.items():
            entry = self.library.change(list_id)
            if id_ not in ids or not entry or path in entry["songs"]:
                continue
            place = {self.library.ids.get(vid): n for n, vid in enumerate(ids)}
            after = (n for n, p in enumerate(entry["songs"]) if place.get(p, -1) > place[path])
            entry["songs"].insert(next(after, len(entry["songs"])), path)
            self.library.save_lists()

    def fail(self, id_, kind, **more):
        self.wrong[id_] = kind
        say("download", id=id_, state="error", problem=kind, **more)

    def start(self, id_, title, artist):
        if id_ in self.running or not ID.fullmatch(id_):
            return
        self.wrong.pop(id_, None)
        if not self.online or not shutil.which("yt-dlp"):
            self.fail(id_, "yt-dlp" if self.online else "network", title=title, artist=artist)
            return
        self.running[id_] = None
        say("download", id=id_, state="waiting", progress=0, title=title, artist=artist)
        task = self.tasks[id_] = spawn(self.fetch(id_, title, artist, self.tasks.get(id_)))
        task.add_done_callback(lambda _: self.tasks.pop(id_, None) if self.tasks.get(id_) is task else None)

    def wanted(self, id_):
        """Whether the work that asks is still to be done: not when it was stopped, also when the song was started again since then."""
        return id_ in self.running and self.tasks.get(id_) is asyncio.current_task()

    async def fetch(self, id_, title, artist, before):
        folder = self.work / id_
        if before:      # the same song was stopped a moment ago, and still clears its folder
            await asyncio.wait([before])
        try:
            async with self.gate:
                if not self.wanted(id_):
                    return
                await self._fetch(id_, title, artist, folder)
        except OSError as e:
            self.fail(id_, "full" if e.errno == 28 else "folder")
        finally:
            if self.wanted(id_):
                del self.running[id_]
            shutil.rmtree(folder, ignore_errors=True)

    async def _fetch(self, id_, title, artist, folder):
        folder.mkdir(parents=True, exist_ok=True)
        # the best sound there is, kept as it is: converting it could only make it worse
        # unless the user wants one kind of file for another device
        kind = {"m4a": ["-f", "bestaudio[ext=m4a]/bestaudio/best", "--audio-format", "m4a"],
                "mp3": ["-f", "bestaudio/best", "--audio-format", "mp3", "--audio-quality", "0"]}
        argv = ["yt-dlp", "--ignore-config", "--no-playlist", "--newline", "--no-warnings", "-x",
                *kind.get(self.format, ["-f", "bestaudio/best"]),
                "--embed-metadata", "--write-thumbnail",
                "--progress-template", "download:at %(progress._percent_str)s",
                "-o", str(folder / "song.%(ext)s")]
        proc = await asyncio.create_subprocess_exec(
            *argv, "--", address(id_), stdin=asyncio.subprocess.DEVNULL,
            stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.PIPE, start_new_session=True)
        if not self.wanted(id_):        # stopped while yt-dlp was starting
            stop(proc)
            await proc.communicate()
            return
        self.running[id_] = proc
        errors = asyncio.ensure_future(proc.stderr.read())
        last = -1
        async for line in proc.stdout:
            found = re.match(rb"at\s+([\d.]+)%", line)
            if found and int(float(found[1])) != last:
                last = int(float(found[1]))
                say("download", id=id_, state="running", progress=last)
        text = (await errors).decode("utf-8", "replace")
        code = await proc.wait()
        if not self.wanted(id_):
            return
        song = next((f for f in folder.glob("song.*") if f.suffix.lower() in AUDIO), None)
        if code != 0 or song is None:
            self.fail(id_, problem(text))
            return
        cover = folder / "cover.jpg"
        picture = next((f for f in folder.glob("song.*") if f.suffix.lower() in (".webp", ".jpg", ".png")), None)
        if picture:
            # video pictures are wide: keep the square in the middle
            await run("ffmpeg", "-v", "error", "-nostdin", "-y", "-i", "file:" + str(picture), "-frames:v", "1", "-vf",
                      "crop='min(iw,ih)':'min(iw,ih)',scale='min(600,iw)':-2", "-q:v", "3", "file:" + str(cover))
        about = self.parts.get(id_)
        if importlib.util.find_spec("mutagen"):
            self.tag(song, title, artist, cover.read_bytes() if cover.exists() else b"", about)
        elif about:
            song = await self.mark(song, title, artist, about)
        place, name = self.library.music, file_name(f"{artist} - {title}" if artist else title)
        if about:       # an album has a folder of its own
            place = place / file_name(f"{about['artist']} - {about['album']}"[:80])
            name = file_name(f"{about['track']:02} {title}")
        place.mkdir(parents=True, exist_ok=True)
        target = place / (name + song.suffix)
        count = 2
        while target.exists():
            target = place / f"{name} ({count}){song.suffix}"
            count += 1
        if cover.exists():
            shutil.copyfile(cover, self.library.cover_file(str(target)))
        shutil.move(song, target)
        self.parts.pop(id_, None)
        self.library.ids[id_] = str(target)
        write_json(self.library.ids_file, self.library.ids)
        await self.library.scan()
        self.sort_in(id_, str(target))
        say("download", id=id_, state="done", path=str(target))
        spawn(self.lyrics.keep(str(target)))

    @staticmethod
    async def mark(song, title, artist, about):
        """Write the names with ffmpeg, for an album when mutagen is missing."""
        names = {"title": title, "artist": artist, "album": about["album"], "album_artist": about["artist"],
                 "track": f"{about['track']}/{about['of']}", "date": about["year"]}
        marked = song.with_name("marked" + song.suffix)
        code, _, _ = await run("ffmpeg", "-v", "error", "-nostdin", "-y", "-i", "file:" + str(song), "-map", "0:a", "-c", "copy",
                               *(part for key, value in names.items() for to in ("-metadata", "-metadata:s:a:0") for part in (to, f"{key}={value}")), "file:" + str(marked))
        return marked if code == 0 else song

    @staticmethod
    def tag(song, title="", artist="", cover=b"", about=None):
        """Write the tidy names, the cover and the album into the file, so other players show them too. What is empty stays as it is."""
        import mutagen
        from mutagen.flac import Picture
        from mutagen.id3 import APIC, TALB, TDRC, TIT2, TPE1, TPE2, TRCK
        from mutagen.mp3 import MP3
        from mutagen.mp4 import MP4, MP4Cover
        try:
            tags = mutagen.File(song)
            if isinstance(tags, MP4):
                if title:
                    tags["\xa9nam"], tags["\xa9ART"] = [title], [artist]
                if about:
                    tags["\xa9alb"], tags["aART"], tags["trkn"] = [about["album"]], [about["artist"]], [(about["track"], about["of"])]
                    if about["year"]:
                        tags["\xa9day"] = [about["year"]]
                if cover:
                    tags["covr"] = [MP4Cover(cover, MP4Cover.FORMAT_JPEG)]
            elif isinstance(tags, MP3):
                if tags.tags is None:
                    tags.add_tags()
                if title:
                    tags.tags.add(TIT2(encoding=3, text=[title]))
                    tags.tags.add(TPE1(encoding=3, text=[artist]))
                if about:
                    for kind, value in ((TALB, about["album"]), (TPE2, about["artist"]), (TRCK, f"{about['track']}/{about['of']}"), (TDRC, about["year"])):
                        if value:
                            tags.tags.add(kind(encoding=3, text=[value]))
                if cover:
                    tags.tags.add(APIC(encoding=3, mime="image/jpeg", type=3, desc="", data=cover))
            else:
                if title:
                    tags["title"], tags["artist"] = [title], [artist]
                if about:
                    tags["album"], tags["albumartist"], tags["tracknumber"] = [about["album"]], [about["artist"]], [str(about["track"])]
                    if about["year"]:
                        tags["date"] = [about["year"]]
                if cover:
                    picture = Picture()
                    picture.type, picture.mime, picture.data = 3, "image/jpeg", cover
                    tags["metadata_block_picture"] = [base64.b64encode(picture.write()).decode()]
            tags.save()
        except (mutagen.MutagenError, KeyError, TypeError, ValueError):
            pass

    def cancel(self, id_):
        if id_ in self.running:
            stop(self.running.pop(id_))
            self.parts.pop(id_, None)
            say("download", id=id_, state="cancelled")

    def cancel_all(self):
        for id_ in list(self.running):
            self.cancel(id_)

    def close(self):
        for proc in (self.finding, *self.looking, *self.running.values()):
            stop(proc)


class Player:
    def __init__(self, library, data, run_dir):
        self.library = library
        self.file = data / "player.json"
        self.socket = run_dir / "mpv.sock"
        self.saved = {"volume": 100, "shuffle": False, "repeat": "off", **read_json(self.file, {})}
        self.proc = self.writer = None
        self.waiting = {}
        self.number = 0
        self.order = []      # the queue as it was started
        self.queue = []      # the queue as mpv plays it
        self.path = ""
        self.paused = True
        self.position = 0    # as it was at `at`
        self.at = time.time()
        self.lock = asyncio.Lock()
        self.quiet = False
        self.fading = False
        self.sound = {}
        self.going = asyncio.Event()
        self.streams = {}   # address given to mpv: the song's path

    def here(self):
        """Where the song is now, worked out from the last time mpv said it."""
        return self.position + (0 if self.paused else (time.time() - self.at) * self.speed())

    def place(self, position):
        self.position, self.at = position, time.time()

    def tell(self):
        if self.quiet:
            return
        self.place(self.here())
        (self.going.set if self.path and not self.paused else self.going.clear)()
        say("state", path=self.path, playing=bool(self.path) and not self.paused, position=self.position,
            at=self.at * 1000, queue=self.queue, volume=self.saved["volume"], shuffle=self.saved["shuffle"],
            repeat=self.saved["repeat"], speed=self.speed(), last=self.saved.get("last", ""), rest=self.saved.get("rest", 0))

    def speed(self):
        return max(0.25, min(3, float(self.sound.get("speed", 1))))

    async def config(self, values):
        self.place(self.here())     # up to now it ran at the old speed
        old, self.sound = self.sound, {k: values.get(k) for k in ("bass", "treble", "loudness", "speed") if k in values}
        if old != self.sound and self.writer:
            await self.tune()
            await self.look()

    async def tune(self):
        """Bass, treble, one loudness for all songs, and the speed."""
        bass, treble = (max(-12, min(12, float(self.sound.get(k) or 0))) for k in ("bass", "treble"))
        chain = []
        if self.sound.get("loudness"):
            chain.append("lavfi=[dynaudnorm=f=400:g=21:p=0.9:m=6]")
        if bass:
            chain.append(f"lavfi=[bass=g={bass}:f=110]")
        if treble:
            chain.append(f"lavfi=[treble=g={treble}:f=6000]")
        if max(bass, treble) > 0:
            chain.append("lavfi=[alimiter=limit=0.95:level=0]")
        await self.ask("set_property", "af", ",".join(chain))
        await self.ask("set_property", "speed", self.speed())

    async def tally(self):
        """Count a song as played once half of it, or half a minute, was heard."""
        path, heard, counted = "", 0, False
        while True:
            await self.going.wait()
            await asyncio.sleep(5)
            if self.path != path:
                path, heard, counted = self.path, 0, False
            if self.paused or path not in self.library.songs:
                continue
            heard += 5
            self.library.stats["seconds"] += 5
            if not counted and heard >= min(30, self.library.songs[path]["seconds"] / 2):
                counted = True
                self.library.played(path)

    async def load(self, path, flags):
        """Give mpv a song. The key of a server goes in a header, so it never shows in an address."""
        server = self.library.jellyfin
        if not path.startswith(PREFIX):
            return await self.ask("loadfile", path, flags)
        if not self.library.online:
            say("notice", kind="network")
            return None
        url = server.stream(path)
        self.streams[url] = path
        await self.ask("set_property", "http-header-fields", [server.header()])
        song = self.library.songs.get(path, {})
        title = " - ".join(filter(None, (song.get("artist"), song.get("title"))))
        return await self.ask({"name": "loadfile", "url": url, "flags": flags, "options": {"force-media-title": title}})

    async def begin(self):
        if self.proc and self.proc.returncode is None:
            return True
        if not shutil.which("mpv"):
            say("notice", kind="mpv")
            return False
        self.socket.unlink(missing_ok=True)
        argv = ["mpv", "--no-config", "--idle=yes", "--no-terminal", "--vid=no", "--load-scripts=no", "--ytdl=no", "--osc=no",
                "--gapless-audio=weak", f"--volume={self.saved['volume']}", "--volume-max=100",
                f"--input-ipc-server={self.socket}"]
        plugin = next((p for p in MPRIS if os.path.exists(p)), None)
        if plugin:
            argv.append("--script=" + plugin)
        self.proc = await asyncio.create_subprocess_exec(
            *argv, stdin=asyncio.subprocess.DEVNULL, stdout=asyncio.subprocess.DEVNULL,
            stderr=asyncio.subprocess.DEVNULL, start_new_session=True)
        for _ in range(100):
            try:
                reader, self.writer = await asyncio.open_unix_connection(str(self.socket), limit=1 << 24)
                break
            except OSError:
                await asyncio.sleep(0.05)
        else:
            stop(self.proc)
            say("notice", kind="mpv")
            return False
        spawn(self.listen(reader))
        for i, name in enumerate(("pause", "path", "volume")):
            await self.ask("observe_property", i + 1, name)
        await self.repeat(self.saved["repeat"])
        await self.tune()
        return True

    async def ask(self, *command):
        if not self.writer:
            return None
        self.number += 1
        answer = self.waiting[self.number] = asyncio.get_running_loop().create_future()
        try:
            self.writer.write(json.dumps({"command": command[0] if isinstance(command[0], dict) else command, "request_id": self.number}).encode() + b"\n")
            await self.writer.drain()
            return await asyncio.wait_for(answer, 5)
        except (OSError, asyncio.TimeoutError):
            return None

    async def listen(self, reader):
        async for line in reader:
            try:
                got = json.loads(line)
            except ValueError:
                continue
            if "event" not in got:
                answer = self.waiting.pop(got.get("request_id"), None)
                if answer and not answer.done():
                    answer.set_result(got.get("data") if got.get("error") == "success" else None)
            elif got["event"] == "property-change":
                self.changed(got.get("name"), got.get("data"))
            elif got["event"] in ("playback-restart", "seek"):
                spawn(self.look())
        self.writer = None
        for answer in self.waiting.values():
            if not answer.done():
                answer.set_result(None)
        self.waiting.clear()
        self.path, self.paused = "", True
        self.place(0)
        self.tell()

    def changed(self, name, value):
        if name == "path":
            value = self.streams.get(value, value)
        if name == "pause":
            self.place(self.here())
            self.paused = bool(value)
            spawn(self.look())
            if self.paused:
                spawn(self.keep())
        elif name == "path" and (value or "") != self.path:
            self.path = value or ""
            self.place(0)
            if self.path:
                self.saved["last"], self.saved["rest"] = self.path, 0
                self.save()
            self.tell()
        elif name == "volume" and value is not None and not self.fading and round(value) != self.saved["volume"]:
            self.saved["volume"] = round(value)
            self.save()
            self.tell()

    async def look(self):
        self.place(await self.ask("get_property", "time-pos") or 0)
        self.tell()

    def save(self):
        write_json(self.file, self.saved)

    async def keep(self):
        """Remember where the song is, to go on there another day."""
        path = self.path
        if not path or not self.writer:
            return
        now = await self.ask("get_property", "time-pos") or 0
        length = self.library.songs.get(path, {}).get("seconds", 0)
        if path == self.path:
            self.saved["last"], self.saved["rest"] = path, round(now, 1) if 5 < now < length - 10 else 0
            self.save()

    async def fade(self):
        """Pause, but softly: for the sleep timer."""
        if not self.path or self.paused or self.fading:
            return
        self.fading = True
        try:
            for step in range(29, -1, -1):
                await self.ask("set_property", "volume", self.saved["volume"] * step / 30)
                await asyncio.sleep(0.2)
                if self.paused:
                    break
            await self.ask("set_property", "pause", True)
        finally:
            await self.ask("set_property", "volume", self.saved["volume"])
            await asyncio.sleep(0.1)
            self.fading = False

    async def play(self, paths, index, begin=0):
        await self.library.ready.wait()
        paths = [p for p in paths if p in self.library.songs]
        if not paths:
            return
        index = max(0, min(index, len(paths) - 1))
        if not self.library.online:
            # a server song must not even wait in mpv's list, which would ask for it when its turn comes
            if paths[index].startswith(PREFIX):
                say("notice", kind="network")
                return
            wanted = paths[index]
            paths = [p for p in paths if not p.startswith(PREFIX)]
            index = paths.index(wanted)
        async with self.lock:
            if not await self.begin():
                return
            self.order = list(paths)
            self.queue = self.mixed(paths[index]) if self.saved["shuffle"] else list(paths)
            self.quiet = True
            now = self.queue.index(paths[index])
            if begin:
                await self.ask("set_property", "start", str(begin))
            await self.load(self.queue[now], "replace")
            await self.ask("set_property", "pause", False)
            if begin:       # only for this song, so not before it has begun
                for _ in range(40):
                    if await self.ask("get_property", "time-pos") is not None:
                        break
                    await asyncio.sleep(0.05)
                await self.ask("set_property", "start", "none")
            await self.around(now)
            self.quiet = False
            self.path, self.paused = self.queue[now], False
            self.place(begin)
            self.saved["queue"], self.saved["last"], self.saved["rest"] = self.order, self.path, 0
            self.save()
            self.tell()

    def mixed(self, first):
        rest = list(self.order)
        rest.remove(first)
        random.shuffle(rest)
        return [first] + rest

    async def cut_off(self):
        """The network was taken away: stop a server song, and drop the ones that wait."""
        async with self.lock:
            if not any(p.startswith(PREFIX) for p in self.queue):
                return
            self.order = [p for p in self.order if not p.startswith(PREFIX)]
            self.queue = [p for p in self.queue if not p.startswith(PREFIX)]
            if self.path.startswith(PREFIX):
                self.queue, self.order = [], []
                await self.ask("stop")
                say("notice", kind="network")
            elif self.path in self.queue:
                await self.ask("playlist-clear")
                await self.around(self.queue.index(self.path))
        self.tell()

    async def around(self, now):
        """Put the rest of the queue around the song that plays, without interrupting it."""
        for path in self.queue[:now] + self.queue[now + 1:]:
            await self.load(path, "append")
        if now:
            await self.ask("playlist-move", 0, now + 1)

    async def shuffle(self, on):
        self.saved["shuffle"] = on
        self.save()
        async with self.lock:
            if self.path in self.order:
                self.queue = self.mixed(self.path) if on else list(self.order)
                await self.ask("playlist-clear")
                await self.around(self.queue.index(self.path))
        self.tell()

    async def repeat(self, mode):
        self.saved["repeat"] = mode if mode in ("off", "all", "one") else "off"
        self.save()
        await self.ask("set_property", "loop-playlist", "inf" if mode == "all" else "no")
        await self.ask("set_property", "loop-file", "inf" if mode == "one" else "no")
        self.tell()

    async def volume(self, value):
        self.saved["volume"] = max(0, min(100, round(value)))
        self.save()
        await self.ask("set_property", "volume", self.saved["volume"])
        self.tell()

    async def toggle(self):
        if self.path:
            await self.ask("cycle", "pause")
            return
        # nothing plays: go on with the last queue, or start with all songs
        await self.library.ready.wait()
        paths = [p for p in self.saved.get("queue", []) if p in self.library.songs]
        if not paths:
            paths = [s["path"] for s in sorted(self.library.songs.values(), key=lambda s: -s["added"])]
        last = self.saved.get("last")
        if last in paths:
            await self.play(paths, paths.index(last), self.saved.get("rest", 0))
        else:
            await self.play(paths, 0)

    async def seek(self, seconds):
        self.place(seconds)
        await self.ask("seek", seconds, "absolute")

    async def previous(self):
        if (await self.ask("get_property", "time-pos") or 0) > 4:
            await self.ask("seek", 0, "absolute")
        else:
            await self.ask("playlist-prev")

    async def move(self, old, new):
        """mpv puts an entry in front of the one it is given, so moving down needs one more."""
        await self.ask("playlist-move", old, new if new < old else new + 1)
        self.queue.insert(new, self.queue.pop(old))

    async def enqueue(self, path, after):
        """Play a song next, or after everything else."""
        if path not in self.library.songs or path == self.path:
            return
        if path.startswith(PREFIX) and not self.library.online:
            say("notice", kind="network")
            return
        if not self.path:
            await self.play([path], 0)
            return
        async with self.lock:
            if path not in self.queue:
                await self.load(path, "append")
                self.queue.append(path)
                self.order.insert(self.order.index(self.path) + 1 if after else len(self.order), path)
            old, now = self.queue.index(path), self.queue.index(self.path)
            await self.move(old, len(self.queue) - 1 if not after else now if old < now else now + 1)
            self.saved["queue"] = self.order
            self.save()
        self.tell()

    async def put(self, path, index):
        async with self.lock:
            if path in self.queue:
                await self.move(self.queue.index(path), max(0, min(index, len(self.queue) - 1)))
                if not self.saved["shuffle"]:
                    self.order = list(self.queue)
                    self.saved["queue"] = self.order
                    self.save()
        self.tell()

    async def jump(self, path):
        if path in self.queue:
            await self.ask("playlist-play-index", self.queue.index(path))
            await self.ask("set_property", "pause", False)

    async def only(self):
        """Empty the queue except for the song that plays."""
        await self.ask("playlist-clear")
        self.queue = self.order = [self.path] if self.path else []
        self.saved["queue"] = self.order
        self.save()
        self.tell()

    async def forget(self, path):
        """Take a song that is about to be removed out of the queue."""
        if path in self.queue:
            await self.ask("playlist-remove", self.queue.index(path))
            self.queue.remove(path)
            if path in self.order:
                self.order.remove(path)
            self.tell()

    def close(self):
        stop(self.proc)
        self.socket.unlink(missing_ok=True)


TASKS = set()


def spawn(work):
    task = asyncio.ensure_future(work)
    TASKS.add(task)
    task.add_done_callback(done)
    return task


def done(task):
    TASKS.discard(task)
    if not task.cancelled() and task.exception():
        error = task.exception()
        print(f"{type(error).__name__}: {error}", file=sys.stderr, flush=True)


async def show(path):
    """Open the file manager with the song selected, or else its folder."""
    link = "file://" + urllib.parse.quote(path)
    if shutil.which("gdbus"):
        code, _, _ = await run("gdbus", "call", "--session", "--dest", "org.freedesktop.FileManager1", "--object-path",
                               "/org/freedesktop/FileManager1", "--method", "org.freedesktop.FileManager1.ShowItems", f"['{link}']", "")
        if code == 0:
            return
    if shutil.which("xdg-open"):
        await run("xdg-open", os.path.dirname(path))


async def handle(cmd, library, downloads, player, lyrics, server, imports):
    name = cmd.get("cmd")
    if name == "scan":
        await asyncio.gather(library.scan(), library.sync())
    elif name == "search":
        if cmd.get("albums") and not ALBUM_LINK.search(str(cmd["query"])):
            await downloads.search_albums(str(cmd["query"]))
        else:
            await downloads.search(str(cmd["query"]), cmd.get("source", "all"))
    elif name == "import":
        await imports.open(str(cmd["path"]))
    elif name == "import-again":
        await imports.again(cmd["id"])
    elif name == "import-stop":
        imports.stop(cmd["id"])
    elif name == "import-forget":
        imports.forget(cmd["id"])
    elif name == "server":
        await server.do(cmd["do"], cmd.get("value"))
    elif name == "album":
        await downloads.open_album(cmd)
    elif name == "download-album":
        await downloads.start_album(cmd)
    elif name == "download":
        if cmd.get("album"):
            downloads.part(cmd["album"], cmd["id"])
        downloads.start(cmd["id"], cmd["title"], cmd["artist"])
    elif name == "cancel":
        downloads.cancel(cmd["id"])
    elif name == "download-all":
        downloads.start_all(cmd["name"], cmd["items"])
    elif name == "cancel-all":
        imports.stop_all()
        downloads.cancel_all()
    elif name == "remove":
        if await library.remove(cmd["path"]):
            await player.forget(cmd["path"])
    elif name == "play":
        await player.play(cmd["paths"], cmd["index"])
    elif name in ("toggle", "previous", "fade"):
        await getattr(player, name)()
    elif name == "config":
        downloads.config(cmd)
        lyrics.online = downloads.online and bool(cmd.get("lyricsOnline"))
        await player.config(cmd)
        library.online = server.online = bool(cmd.get("online", True))
        server.cut_off()
        if not library.online:
            await player.cut_off()
        await library.config(cmd)
    elif name == "lyrics":
        await lyrics.find(cmd["path"])
    elif name == "love" and cmd["path"] in library.songs:
        await library.love(cmd["path"], bool(cmd["value"]))
    elif name == "show" and cmd["path"] in library.songs and not cmd["path"].startswith(PREFIX):
        await show(cmd["path"])
    elif name == "forget-searches":
        downloads.remember("")
    elif name in ("queue-next", "queue-add"):
        await player.enqueue(cmd["path"], name == "queue-next")
    elif name == "queue-put":
        await player.put(cmd["path"], int(cmd["index"]))
    elif name == "queue-go":
        await player.jump(cmd["path"])
    elif name == "queue-take" and cmd["path"] != player.path:
        await player.forget(cmd["path"])
    elif name == "queue-only":
        await player.only()
    elif name == "next":
        await player.ask("playlist-next")
    elif name == "seek":
        await player.seek(cmd["seconds"])
    elif name in ("volume", "shuffle", "repeat"):
        await getattr(player, name)(cmd["value"])
    elif name == "list-new":
        library.new_list(cmd["name"], [p for p in cmd.get("songs", []) if p in library.songs])
    elif name == "list-cover":
        await library.dress(cmd["id"], str(cmd["path"]), str(cmd.get("colour", "")))
    elif name in ("list-name", "list-add", "list-take", "list-put", "list-remove"):
        entry = library.change(cmd["id"])
        if not entry:
            return
        if name == "list-name" and str(cmd["name"]).strip():
            entry["name"] = str(cmd["name"]).strip()[:80]
        elif name == "list-add" and cmd["path"] in library.songs and cmd["path"] not in entry["songs"]:
            entry["songs"].append(cmd["path"])
        elif name == "list-take":
            entry["songs"] = [p for p in entry["songs"] if p != cmd["path"]]
        elif name == "list-put" and cmd["path"] in entry["songs"]:
            # the index counts only songs that are there: a playlist can hold files that are gone
            entry["songs"].remove(cmd["path"])
            there = [p for p in entry["songs"] if p in library.songs][max(0, int(cmd["index"])):]
            entry["songs"].insert(entry["songs"].index(there[0]) if there else len(entry["songs"]), cmd["path"])
        elif name == "list-remove":
            imports.stop(cmd["id"])
            library.undress(entry)
            library.lists.remove(entry)
        library.save_lists()


async def main():
    data, cache, run_dir = (Path(p) for p in sys.argv[1:4])
    for folder in (data, cache, run_dir):
        folder.mkdir(parents=True, exist_ok=True)
    chosen = sys.argv[4] if len(sys.argv) > 4 else ""
    library = Library(data, cache, Path(chosen).expanduser() if chosen else music_dir())
    lyrics = Lyrics(library, cache)
    downloads = Downloads(library, lyrics, data, cache)
    imports = Imports(library, downloads, say, spawn)
    player = Player(library, data, run_dir)
    server = library.host = Server(data, library.music, run, say)

    say("ready", missing=[p for p in ("mpv", "yt-dlp", "ffmpeg") if not shutil.which(p)])
    player.tell()
    library.tell_lists()
    downloads.tell()
    spawn(player.tally())
    if shutil.which("ffprobe"):
        spawn(library.scan())
    else:
        library.ready.set()

    loop = asyncio.get_running_loop()
    stdin = asyncio.StreamReader(limit=1 << 24)
    await loop.connect_read_pipe(lambda: asyncio.StreamReaderProtocol(stdin), sys.stdin)
    ended = asyncio.Event()
    for sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
        loop.add_signal_handler(sig, ended.set)

    async def listen():
        async for line in stdin:
            try:
                spawn(handle(json.loads(line), library, downloads, player, lyrics, server, imports))
            except ValueError:
                pass
        ended.set()

    reading = asyncio.ensure_future(listen())
    await ended.wait()
    reading.cancel()
    server.ended = "cancelled"
    await player.keep()
    downloads.close()
    player.close()
    write_json(library.stats_file, library.stats)


if __name__ == "__main__":
    asyncio.run(main())
