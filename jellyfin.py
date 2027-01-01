"""Jellyfin as a second source of songs. A song's "path" is jellyfin:<item id>."""
import datetime
import json
import urllib.error
import urllib.parse
import urllib.request

PREFIX = "jellyfin:"


class Jellyfin:
    def __init__(self, cache):
        self.file = cache / "jellyfin.json"
        self.url = self.key = self.name = ""
        self.user = ""      # id of the user whose favorites are shown
        self.users = []     # the names of all users on the server
        self.items = {}     # path: song, as the server last listed it

    @property
    def set_up(self):
        return bool(self.url and self.key)

    def configure(self, url, key, name=""):
        """True when something changed. Loads the last list of this server, so it shows at once."""
        url, key = str(url or "").strip().rstrip("/"), str(key or "").strip()
        if url and "://" not in url:
            url = "http://" + url
        name = str(name or "").strip()
        if (url, key, name) == (self.url, self.key, self.name):
            return False
        if (url, key) != (self.url, self.key):
            self.users = []
        self.url, self.key, self.name, self.user = url, key, name, ""
        try:
            kept = json.loads(self.file.read_text())
            self.items = kept["items"] if self.set_up and kept["url"] == url else {}
        except (OSError, ValueError, KeyError, TypeError):
            self.items = {}
        return True

    def header(self):
        return f'Authorization: MediaBrowser Token="{self.key}"'

    def read(self, where, limit=1 << 25, method="GET", **values):
        """Blocking, so call it through asyncio.to_thread."""
        url = self.url + where + ("?" + urllib.parse.urlencode(values) if values else "")
        name, value = self.header().split(": ", 1)
        with urllib.request.urlopen(urllib.request.Request(url, headers={name: value}, method=method), timeout=20) as got:
            return got.read(limit)

    def stream(self, path):
        return f"{self.url}/Audio/{urllib.parse.quote(path[len(PREFIX):])}/stream?static=true"

    def fetch(self):
        """Every song of the server. Blocking."""
        # A song only names its album when its file has the tag. The album itself always has a name.
        albums = {item["Id"]: item for item in self.every("MusicAlbum")}
        # the folders of the libraries themselves: songs lying loose in one are on no album
        try:
            roots = {where.replace("\\", "/").rstrip("/") for library in json.loads(self.read("/Library/VirtualFolders"))
                     for where in library.get("Locations") or []}
        except (OSError, ValueError):
            roots = set()
        found = {}
        for item in self.every("Audio", Fields="DateCreated,Path"):
            song = found[PREFIX + item["Id"]] = self.song(item)
            song["file"] = item.get("Path") or ""
            album = albums.get(song["albumId"])
            if album:
                song["album"] = album.get("Name") or song["album"]
                song["albumArtist"] = album.get("AlbumArtist") or song["albumArtist"]
                continue
            # no album on the server: the folder of the file is one
            folder = (item.get("Path") or "").replace("\\", "/").rpartition("/")[0]
            if folder and folder not in roots:
                song["albumId"] = "folder:" + folder
                song["album"] = song["album"] or folder.rpartition("/")[2]
            elif song["album"]:
                song["albumId"] = f"tag:{song['album']}\n{song['albumArtist']}"
        # favorites belong to a user, and a key has none of its own
        self.user = self.find_user()
        if self.user:
            favorites = {PREFIX + item["Id"] for item in self.every("Audio", userId=self.user, Filters="IsFavorite")}
            for path, song in found.items():
                song["favorite"] = path in favorites
        return found

    def find_user(self):
        """The only user there is, or the one chosen in the settings. Blocking."""
        users = json.loads(self.read("/Users"))
        self.users = [u.get("Name", "") for u in users]
        if len(users) == 1:
            return users[0]["Id"]
        return next((u["Id"] for u in users if self.name and u.get("Name", "").casefold() == self.name.casefold()), "")

    def favorite(self, path, value):
        """Blocking."""
        item, method = urllib.parse.quote(path[len(PREFIX):]), "POST" if value else "DELETE"
        try:
            self.read(f"/UserFavoriteItems/{item}", method=method, userId=self.user)
        except urllib.error.HTTPError as error:
            if error.code != 404:
                raise
            self.read(f"/Users/{self.user}/FavoriteItems/{item}", method=method)       # servers before 10.9

    def every(self, kind, **values):
        """All items of one kind, page by page. Blocking."""
        start = 0
        while True:
            page = json.loads(self.read("/Items", Recursive="true", IncludeItemTypes=kind, StartIndex=start, Limit=500, **values))
            yield from page["Items"]
            start += len(page["Items"])
            if not page["Items"] or start >= page.get("TotalRecordCount", 0):
                return

    @staticmethod
    def song(item):
        try:
            added = datetime.datetime.fromisoformat(item["DateCreated"][:19] + "+00:00").timestamp()
        except (KeyError, ValueError):
            added = 0
        album = item.get("AlbumId") or ""
        # the album's picture, so that one download serves all its songs
        image = album if album and item.get("AlbumPrimaryImageTag") else \
            item["Id"] if (item.get("ImageTags") or {}).get("Primary") else ""
        return {"title": item.get("Name") or "?", "artist": ", ".join(item.get("Artists") or []) or item.get("AlbumArtist") or "",
                "album": item.get("Album") or "", "albumId": album, "albumArtist": item.get("AlbumArtist") or "",
                "disc": item.get("ParentIndexNumber") or 1, "track": item.get("IndexNumber") or 0,
                "seconds": round((item.get("RunTimeTicks") or 0) / 1e7), "added": added, "image": image}

    def save(self):
        part = self.file.with_suffix(".part")
        part.write_text(json.dumps({"url": self.url, "items": self.items}, ensure_ascii=False))
        part.replace(self.file)

    def lyrics(self, path):
        """As .lrc text, or nothing. Blocking."""
        try:
            lines = json.loads(self.read(f"/Audio/{path[len(PREFIX):]}/Lyrics")).get("Lyrics") or []
        except (OSError, ValueError):
            return ""
        out = []
        for line in lines:
            text, start = line.get("Text") or "", line.get("Start")
            if start is not None:
                minutes, seconds = divmod(start / 1e7, 60)
                text = f"[{int(minutes):02}:{seconds:05.2f}]{text}"
            out.append(text)
        return "\n".join(out)
