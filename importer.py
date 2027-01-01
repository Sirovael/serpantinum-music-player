"""Playlist files (.m3u8, .m3u): reads them, finds their songs, and has the missing ones downloaded.

Such a file names songs, but a program can only guess which recording is meant. So every song that a
search finds gets a score, and one that isn't clearly the right one is told as missing instead.
"""
import asyncio
import os
import re
import unicodedata
import urllib.error
import urllib.parse
from difflib import SequenceMatcher
from pathlib import Path

LINK = re.compile(r"(?:youtube\.com/\S*?[?&]v=|youtube\.com/shorts/|youtu\.be/)([\w-]{11})")
DASH = re.compile(r"\s+[-–—]\s+")
SOUND = re.compile(r"\.(?:mp3|m4a|m4b|mp4|opus|ogg|oga|flac|wav|aac|wma|aiff?|ape|wv|alac|mka|webm|mpc|dsf)$", re.I)
TRACK = re.compile(r"^(?:\d{1,3}\s*[._-]+\s*|\d{1,2}-\d\d\s+|0\d\s+)(?=\S)")      # "01 ", "1-07 ", "12. " in front of a file name
PLACES = {"", "home", "users", "media", "mnt", "run", "storage", "emulated", "0", "music", "musik", "musica", "música", "musique",
          "музыка", "my music", "downloads", "download", "songs", "itunes", "itunes media", "playlists"}      # folders that are no artist
# words that make another recording of a song, and words that only say something about the file
OTHER = {"live", "remix", "rmx", "mix", "karaoke", "instrumental", "cover", "acoustic", "demo", "sped", "slowed", "nightcore", "reverb",
         "8d", "tribute", "rehearsal", "orchestral", "piano", "lofi", "extended", "acapella", "unplugged", "ii", "iii", "iv"}
SAME = {"remaster", "remastered", "feat", "ft", "featuring", "official", "video", "audio", "lyrics", "lyric", "version", "album", "single", "original",
        "mono", "stereo", "radio", "edit", "explicit", "clean", "bonus", "track", "and", "the", "music", "hd", "hq"}
GOOD = 0.78         # the least score of a song that is downloaded
MINE = 0.93         # and of one in the library that is taken for the song in the file
HALT = {"network", "offline", "blocked", "yt-dlp", "full", "folder"}       # the next song would fail as well


def words(text):
    text = unicodedata.normalize("NFKD", str(text or "")).casefold().replace("'", "").replace("’", "")
    return re.findall(r"\w+", "".join(c for c in text if not unicodedata.combining(c)))


def core(title):
    """A title without what stands in brackets or after a dash."""
    short = re.sub(r"[(\[【][^)\]】]*[)\]】]", " ", str(title))
    short = re.split(r"\s+[-–—]\s+|\s+(?:feat|ft)\b\.?", short, maxsplit=1, flags=re.I)[0]
    return "".join(words(short)) or "".join(words(title))


def like(one, two):
    return 0 if not one or not two else 1 if one == two else SequenceMatcher(None, one, two, autojunk=False).ratio()


def people(names):
    """Every artist in a text, and the text as a whole: some names have a comma or an "and" in them."""
    alone = re.split(r"\s*(?:[,;/&+•]|\b(?:feat|ft|featuring|with|and|x|vs)\b\.?)\s*", str(names or ""), flags=re.I)
    return {"".join(w for w in words(n) if w != "the") or "".join(words(n)) for n in [names, *alone]} - {""}


def pairs(song):
    """(title, artist) as the file may mean them. Most programs write "Artist - Title", a few the other way round."""
    yield song["title"], song["artist"]
    parts = DASH.split(song.get("label", ""))
    if len(parts) > 1:
        yield " - ".join(parts[:-1]), parts[-1]


def score(song, item):
    """How sure it is that an item of a search is the song: 1 is certain, more when the length fits too."""
    best = 0
    said = [w for w in words(item["title"]) if w not in SAME]
    for title, artist in pairs(song):
        mine = [w for w in words(title) if w not in SAME]
        name = 0.7 * like(core(title), core(item["title"])) + 0.3 * (like("".join(mine), "".join(said)) if mine and said else 1)
        if name < 0.6:
            continue
        if not artist:
            who = 0.6
        else:
            one, two = people(artist), people(item["artist"])
            who = max((like(a, b) for a in one for b in two), default=0)
            if who < 0.75:      # the same artist can be written in another alphabet, and a folder is only a guess
                latin = [bool(re.search(r"[a-z]", "".join(names))) for names in (one, two)]
                who = 0.5 if latin[0] != latin[1] or song.get("guess") else 0
        gap = abs(song["seconds"] - item["seconds"]) if song["seconds"] > 0 and item.get("seconds") else None
        time = 0 if gap is None else 0.1 if gap <= 3 else 0.05 if gap <= 8 else -0.05 if gap <= 20 else -0.2 if gap <= 60 else -0.5
        marks = [{w for w in of if w in OTHER or (w.isdigit() and len(w) < 4)} for of in (mine, said)]
        best = max(best, 0.1 + 0.55 * name + 0.35 * who + time - (0.3 if marks[0] != marks[1] else 0))
    return best


def choose(song, items):
    """The items that are the song, the surest first."""
    rated = [(score(song, item) - 0.005 * place, item) for place, item in enumerate(items)]
    return [item for rate, item in sorted(rated, key=lambda r: -r[0]) if rate >= GOOD]


def decode(raw):
    if raw[:2] in (b"\xff\xfe", b"\xfe\xff"):
        return raw.decode("utf-16", "replace")
    try:
        return raw.decode("utf-8-sig")
    except UnicodeDecodeError:      # an old .m3u
        return raw.decode("cp1252", "replace")


def describe(place, label, seconds, artist, folder):
    """One song of the file: what it is called, how long it is, and where the file says it lies."""
    web = re.match(r"(?!file:)\w{2,}://", place, re.I)
    if web:
        where = urllib.parse.unquote(urllib.parse.urlsplit(place).path)
    else:
        where = urllib.parse.unquote(re.sub(r"^file://[^/]*", "", place, flags=re.I)) if place[:5].lower() == "file:" else place
        if "\\" in where:
            where = where.replace("\\", "/")
        if "%" in where and not os.path.exists(os.path.join(folder, where)):
            where = urllib.parse.unquote(where)
    steps = [s for s in where.split("/") if s not in ("", ".", "..")]
    link = LINK.search(place) if web else None
    song = {"title": "", "artist": artist, "seconds": seconds, "id": link[1] if link else "",
            "file": os.path.normpath(os.path.join(folder, where)) if steps and not web else ""}
    if not label and steps and (not web or "soundcloud.com" in place):
        label = SOUND.sub("", steps[-1])
        label = TRACK.sub("", label)
        if " " not in label:
            label = re.sub(r"[_-]+" if web else "_+", " ", label)
    above = steps[-3] if len(steps) > 2 and not web else ""     # Artist/Album/Song
    if above.casefold() in PLACES or steps[-2].casefold() in PLACES or re.fullmatch(r"\w:", above):
        above = ""
    parts = DASH.split(label.strip())
    sure = people(artist) or people(above)
    if len(parts) < 2:
        song["title"] = parts[0]
        if not artist and above:
            song["artist"], song["guess"] = above, True
    elif people(parts[-1]) & sure and not people(parts[0]) & sure:
        song["title"], song["artist"] = " - ".join(parts[:-1]), parts[-1]
    else:
        song["title"], song["artist"] = " - ".join(parts[1:]), parts[0]
        if not people(parts[0]) & sure:
            song["label"] = label.strip()
    return song


def read(path):
    """The name of the playlist and its songs, in order. Raises ValueError with the kind of problem."""
    path = Path(path)
    if path.stat().st_size > 1 << 23:
        raise ValueError("list_empty")
    name, songs, folder = "", [], str(path.parent)
    label, seconds, artist, waits = "", 0, "", False

    def add(place):
        song = describe(place, label, seconds, artist, folder)
        if song["title"] or song["id"]:
            songs.append(song)

    for line in decode(path.read_bytes()).splitlines():
        line = line.strip()
        tag, _, value = line.partition(":")
        if tag.startswith("#EXT-X-"):       # the other thing that is called .m3u8: the pieces of a video on the internet
            raise ValueError("list_stream")
        if tag == "#PLAYLIST":
            name = value.strip()
        elif tag == "#EXTINF":
            if waits:       # a song without a file
                add("")
            found = re.match(r"\s*(-?\d+(?:\.\d+)?)?(?:\s[^,]*?=\"[^\"]*\")*[^,]*,?(.*)", value)
            label, seconds, artist, waits = found[2].strip(), max(0, round(float(found[1] or 0))), "", True
        elif tag == "#EXTART":
            artist = value.strip()
        elif line and not line.startswith("#"):
            add(line)
            label, seconds, artist, waits = "", 0, "", False
    if waits:
        add("")
    if not songs:
        raise ValueError("list_empty")
    return name or path.stem, songs


class Imports:
    """Every playlist that came from a file. What is still missing is kept in the playlist itself, so it can go on after a restart."""
    def __init__(self, library, downloads, say, spawn):
        self.library = library
        self.downloads = downloads
        self.say = say
        self.spawn = spawn
        self.tasks = {}             # id of a playlist: the work on it
        self.counts = {}            # and how far that is: songs that are done, all songs
        self.mine = {}              # and what it downloads right now
        self.wrong = {}             # and why it stopped
        self.turn = asyncio.Lock()  # one file after the other

    async def open(self, path):
        """Make a playlist out of a file. The same file again fills the same playlist."""
        if path.startswith("file://"):
            path = urllib.parse.unquote(path[7:])
        path = os.path.abspath(os.path.expanduser(path))
        await self.library.ready.wait()
        try:
            name, plan = await asyncio.to_thread(read, path)
        except ValueError as error:
            self.say("notice", kind=str(error) if str(error).startswith("list_") else "list_empty")
            return
        except OSError:
            self.say("notice", kind="list_file")
            return
        entry = next((p for p in self.library.lists if p.get("from") == path), None)
        if entry:
            self.stop(entry["id"])
            known = {self.line(s): s["path"] for s in entry.get("plan", []) if s.get("path") in self.library.songs}
            for song in plan:
                if self.line(song) in known:
                    song["path"] = known[self.line(song)]
        else:
            entry = self.library.new_list(name, [])
        entry["from"], entry["plan"] = path, plan
        self.take_mine(entry)
        self.say("import", id=entry["id"], name=entry["name"], done=0, total=0, busy=False, missing=0, problem="", opened=True)
        self.start(entry["id"])

    @staticmethod
    def line(song):
        return song["title"], song["artist"], song["seconds"], song["id"]

    def take_mine(self, entry):
        """Put in every song that is in the library already."""
        library, files, titles = self.library.songs, {}, {}
        for path, song in library.items():
            files["/".join(path.split("/")[-2:])] = path
            titles.setdefault(core(song["title"]), []).append(song)
        for song in entry.get("plan", []):
            if not song.get("path"):
                path = song["file"] if song["file"] in library else self.library.ids.get(song["id"])
                if path not in library:     # a file from another computer, or from a phone
                    path = files.get("/".join(song["file"].split("/")[-2:])) if song["file"].count("/") > 1 else None
                if path not in library:
                    alike = [(score(song, s), s["path"]) for key in {core(title) for title, _ in pairs(song)} for s in titles.get(key, [])]
                    path = next((p for rate, p in sorted(alike, reverse=True) if rate >= MINE), None)
                if path:
                    song["path"] = path
        plan = entry.get("plan", [])
        for song in plan:
            if song.get("path"):
                self.put(entry, plan, song)
        self.library.save_lists()

    @staticmethod
    def put(entry, plan, song):
        """Put a song where it is in the file, whichever download ends first."""
        if song["path"] in entry["songs"]:
            return
        place = {}
        for n, other in enumerate(plan):
            place.setdefault(other.get("path"), n)
        after = (n for n, p in enumerate(entry["songs"]) if place.get(p, -1) > place[song["path"]])
        entry["songs"].insert(next(after, len(entry["songs"])), song["path"])

    @staticmethod
    def missing(entry):
        return [song for song in entry.get("plan", []) if not song.get("path")]

    def start(self, id_):
        """Get what a playlist still misses."""
        entry = self.library.change(id_)
        if entry and self.missing(entry) and id_ not in self.tasks:
            self.wrong.pop(id_, None)
            self.tasks[id_] = self.spawn(self.work(id_, entry["plan"]))

    async def again(self, id_):
        entry = self.library.change(id_)
        if entry and id_ not in self.tasks:
            self.take_mine(entry)       # maybe they came another way since then
            self.start(id_)

    def stop(self, id_):
        task = self.tasks.pop(id_, None)
        if task:
            self.wrong[id_] = "stopped"
            task.cancel()
            for song in list(self.mine.get(id_, ())):
                self.downloads.cancel(song)

    def stop_all(self):
        for id_ in list(self.tasks):
            self.stop(id_)

    def forget(self, id_):
        """Be content with the songs that are there."""
        self.stop(id_)
        entry = self.library.change(id_)
        if entry and self.missing(entry):
            entry["plan"] = [song for song in entry["plan"] if song.get("path")]
            self.library.save_lists()

    def tell(self, id_, busy=True):
        entry = self.library.change(id_)
        done, total = self.counts.get(id_, (0, 0))
        self.say("import", id=id_, name=entry["name"] if entry else "", done=done, total=total, busy=busy,
                 missing=len(self.missing(entry)) if entry else 0, problem=self.wrong.get(id_, ""))

    async def work(self, id_, plan):
        me = asyncio.current_task()
        todo = [song for song in plan if not song.get("path")]
        self.counts[id_] = (len(plan) - len(todo), len(plan))
        self.mine[id_] = set()
        self.tell(id_)
        try:
            async with self.turn:
                line = iter(todo)
                await asyncio.gather(*(self.worker(id_, plan, line) for _ in range(max(4, self.downloads.at_once + 2))))
        finally:
            if self.tasks.get(id_) in (me, None):       # not when the same file was opened again
                self.tasks.pop(id_, None)
                self.mine.pop(id_, None)
                self.tell(id_, busy=False)

    async def worker(self, id_, plan, line):
        for song in line:
            if id_ in self.wrong:
                return
            path, wrong = await self.get(id_, song)
            entry = self.library.change(id_)
            if not entry:
                return
            if path:
                song["path"] = path
                self.put(entry, plan, song)
                self.library.save_lists()
            elif wrong in HALT:
                self.wrong[id_] = wrong
                return
            self.counts[id_] = (self.counts[id_][0] + 1, self.counts[id_][1])
            self.tell(id_)

    async def get(self, id_, song):
        """Download a song. Returns where it is, or what went wrong."""
        wrong = ""
        try:
            async for item in self.offers(song):
                path, wrong = await self.download(id_, item)
                if path or wrong in HALT or not wrong:      # with nothing wrong the user stopped it
                    return path, wrong
        except urllib.error.HTTPError as error:
            return "", "blocked" if error.code == 429 else "failed"
        except OSError:
            return "", "offline" if self.downloads.online else "network"
        except ValueError:
            return "", "failed"
        return "", wrong

    async def offers(self, song):
        """What could be the song, the best first: the link in the file, then YouTube Music, then SoundCloud."""
        if song["id"]:
            yield {"id": song["id"], "title": song["title"], "artist": song["artist"]} if song["title"] else await self.ask(self.downloads.about, song["id"])
        if not song["title"]:
            return
        query = " ".join(DASH.sub(" ", f"{song['artist']} {song['title']}").split())
        found = []
        for wanted in dict.fromkeys((query, song["title"]) if song.get("guess") else (query,)):
            found = found or choose(song, await self.ask(self.downloads.youtube, wanted))
        for item in found[:2]:
            yield item
        for item in choose(song, await self.downloads.from_soundcloud(query))[:1]:
            yield item

    async def ask(self, what, value):
        """Ask the internet, and once more when it doesn't answer."""
        for last in (False, True):
            if not self.downloads.online:
                raise OSError("no permission")
            try:
                return await asyncio.to_thread(what, value)
            except urllib.error.HTTPError:
                raise
            except OSError:
                if last:
                    raise
                await asyncio.sleep(2)

    async def download(self, id_, item):
        downloads, library = self.downloads, self.library
        if library.ids.get(item["id"]) not in library.songs:
            self.mine[id_].add(item["id"])
            downloads.start(item["id"], item["title"], item["artist"])
            if item["id"] in downloads.tasks:
                await asyncio.wait([downloads.tasks[item["id"]]])
            self.mine[id_].discard(item["id"])
        path = library.ids.get(item["id"])
        if path in library.songs:
            return path, ""
        wrong = downloads.wrong.pop(item["id"], "")
        if wrong:       # it counts as a missing song of the playlist, not as a failed download
            self.say("download", id=item["id"], state="cancelled")
        return "", wrong
