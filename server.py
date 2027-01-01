"""A Jellyfin server for people who have none. Nothing here happens before they press the button for it.

It is the official build, run by systemd as a service of the user, with everything in one folder of the plugin's data.
Without "lan" only this computer can reach it."""
import asyncio
import hashlib
import json
import os
import platform
import secrets
import shutil
import socket
import tarfile
import time
import urllib.error
import urllib.request
from pathlib import Path

VERSION = "12.4"
ADDRESS = "https://repo.jellyfin.org/files/server/linux/stable/v{0}/{1}/jellyfin_{0}-{1}.tar.xz"
SUMS = {        # SHA-256 of exactly these files; anything else is refused
    "amd64": "29831bfda5699018d1d3058085c6b837fb31da34b5eab3c98259aa12da80375f",
    "arm64": "df3fb741e5be00810861ea1035bd282f0afff228fcc62812e898e6489676768a"}
KINDS = {"x86_64": "amd64", "aarch64": "arm64"}
UNIT = "serpantinum-music-jellyfin.service"
ROOM = 700 << 20        # the download, and what comes out of it
USER = "music"


class Trouble(Exception):
    """What went wrong, as a kind that the player has words for."""


def home_address():
    """The address of this computer in the home network. Nothing is sent for that."""
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
        try:
            probe.connect(("192.0.2.1", 9))
            return probe.getsockname()[0]
        except OSError:
            return ""


def free_port():
    for port in range(8096, 8120):
        with socket.socket() as probe:
            try:
                probe.bind(("0.0.0.0", port))
                return port
            except OSError:
                pass
    raise Trouble("server")


def quoted(path):
    """For a line of a systemd unit."""
    return '"' + str(path).replace("\\", "\\\\").replace('"', '\\"').replace("%", "%%").replace("$", "$$") + '"'


class Server:
    def __init__(self, data, music, run, say):
        self.folder = data / "jellyfin"
        self.file = self.folder / "server.json"
        self.unit = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "systemd/user" / UNIT
        self.music, self.run, self.say = music, run, say
        self.online = True
        self.step, self.progress = "", 0
        self.ended = ""         # why the setup has to stop, when it has to
        self.busy = asyncio.Lock()
        try:
            self.saved = json.loads(self.file.read_text())
        except (OSError, ValueError):
            self.saved = {}

    @property
    def url(self):
        return f"http://127.0.0.1:{self.saved['port']}" if self.saved.get("key") else ""

    async def tell(self, problem="", connect=None):
        """`connect` asks the player to use this server (True) or to forget it (False)."""
        self.report(not self.step and bool(self.url) and await self.control("is-active", "--quiet", UNIT) == 0, problem, connect)

    def report(self, running=False, problem="", connect=None):
        ready = bool(self.url)
        address = home_address() if ready and self.saved.get("lan") else ""
        self.say("server", state="working" if self.step else "ready" if ready else "none", step=self.step, progress=self.progress,
                 running=running, lan=bool(self.saved.get("lan")), old=ready and self.saved.get("version") != VERSION, problem=problem, connect=connect,
                 url=self.url, key=self.saved.get("key", ""), address=f"http://{address}:{self.saved['port']}" if address else "",
                 user=USER, password=self.saved.get("password", ""))

    def moved(self, progress):
        """Only while it downloads: a late one must not hide what went wrong."""
        if self.step == "download":
            self.progress = progress
            self.report()

    async def control(self, *what):
        if not shutil.which("systemctl"):
            return 1
        return (await self.run("systemctl", "--user", *what))[0]

    async def do(self, what, value=None):
        if what == "cancel":
            self.ended = "cancelled"
        elif what == "status" and self.busy.locked():
            await self.tell()
        else:
            async with self.busy:
                await {"status": self.look, "install": self.install, "on": lambda: self.turn(bool(value)),
                       "lan": lambda: self.open(bool(value)), "remove": self.remove}[what]()

    async def look(self):
        if not self.url and self.unit.exists():     # a setup that was interrupted
            await self.clear()
        await self.tell()

    def cut_off(self):
        """The network permission is gone: a download ends."""
        if not self.online and self.step:
            self.ended = "network"

    async def at(self, step):
        self.check()
        self.step, self.progress = step, 0
        await self.tell()

    def check(self):
        if self.ended:
            raise Trouble(self.ended)

    async def install(self):
        """Set it up, or bring an older one up to date."""
        fresh, self.ended, problem = not self.saved.get("key"), "", ""
        try:
            kind = KINDS.get(platform.machine()) if platform.libc_ver()[0] == "glibc" else None
            if not kind:
                raise Trouble("server_kind")
            if await self.control("show-environment") != 0:
                raise Trouble("server_systemd")
            if not self.online:
                raise Trouble("network")
            if fresh:       # also what an earlier try left behind
                await self.control("disable", "--now", UNIT)
                shutil.rmtree(self.folder, ignore_errors=True)
            self.folder.mkdir(parents=True, exist_ok=True)
            self.folder.chmod(0o700)
            if shutil.disk_usage(self.folder).free < ROOM:
                raise Trouble("full")
            await self.at("download")
            work = self.folder / "new"
            shutil.rmtree(work, ignore_errors=True)
            work.mkdir()
            await asyncio.to_thread(self.fetch, kind, work / "jellyfin.tar.xz", asyncio.get_running_loop())
            await self.at("unpack")
            await asyncio.to_thread(self.unpack, work / "jellyfin.tar.xz", work)
            await self.at("start")
            await self.control("stop", UNIT)
            app = self.folder / "app"
            shutil.rmtree(app, ignore_errors=True)
            (work / "jellyfin").rename(app)
            shutil.rmtree(work, ignore_errors=True)
            if fresh:
                self.saved = {"port": free_port(), "lan": False}
                self.write_network()
            self.write_unit()
            if await self.control("daemon-reload") != 0 or await self.control("enable", "--now", UNIT) != 0:
                raise Trouble("server")
            await self.up()
            if fresh:
                self.check()
                self.saved.update(await asyncio.to_thread(self.first_time))
            self.saved["version"] = VERSION
            self.save()
        except Trouble as trouble:
            problem = str(trouble)
        except urllib.error.URLError as error:
            problem = "server" if isinstance(error, urllib.error.HTTPError) else "offline"
        except OSError as error:
            problem = "full" if error.errno == 28 else "server"
        except (ValueError, KeyError, tarfile.TarError):
            problem = "server"
        if problem and fresh:
            await self.clear()
        elif problem:
            shutil.rmtree(self.folder / "new", ignore_errors=True)
            if (self.folder / "app").exists():
                await self.control("start", UNIT)
        self.step = ""
        await self.tell("" if problem == "cancelled" else problem, connect=True if fresh and not problem else None)

    def fetch(self, kind, file, loop):
        """Download and check it. Blocking."""
        seen, got, last = hashlib.sha256(), 0, -1
        with urllib.request.urlopen(ADDRESS.format(VERSION, kind), timeout=20) as answer, open(file, "wb") as out:
            size = int(answer.headers.get("Content-Length") or 0)
            while part := answer.read(1 << 18):
                self.check()
                out.write(part)
                seen.update(part)
                got += len(part)
                if size and got * 100 // size != last:
                    last = got * 100 // size
                    loop.call_soon_threadsafe(self.moved, last)
        if seen.hexdigest() != SUMS[kind]:
            raise Trouble("server_sum")

    @staticmethod
    def unpack(file, folder):
        with tarfile.open(file) as packed:
            packed.extractall(folder, filter="data")
        file.unlink()

    def write_network(self):
        """Only this computer, or also the home network. Never the internet."""
        only = "" if self.saved["lan"] else "<string>127.0.0.1</string>"
        place = self.folder / "config"
        place.mkdir(exist_ok=True)
        (place / "network.xml").write_text(f"""<?xml version="1.0" encoding="utf-8"?>
<NetworkConfiguration xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
  <InternalHttpPort>{self.saved['port']}</InternalHttpPort>
  <PublicHttpPort>{self.saved['port']}</PublicHttpPort>
  <AutoDiscovery>{str(self.saved['lan']).lower()}</AutoDiscovery>
  <EnableUPnP>false</EnableUPnP>
  <EnableRemoteAccess>false</EnableRemoteAccess>
  <LocalNetworkAddresses>{only}</LocalNetworkAddresses>
</NetworkConfiguration>
""")

    def write_unit(self):
        app, at = self.folder / "app", self.folder
        self.unit.parent.mkdir(parents=True, exist_ok=True)
        # without the plugin it doesn't start any more
        self.unit.write_text(f"""[Unit]
Description=Jellyfin, set up by the Serpantinum music player
ConditionPathExists={str(Path(__file__).resolve()).replace('%', '%%')}

[Service]
ExecStart={quoted(app / 'jellyfin')} --datadir {quoted(at / 'data')} --configdir {quoted(at / 'config')} --cachedir {quoted(at / 'cache')} --logdir {quoted(at / 'log')} --webdir {quoted(app / 'jellyfin-web')} --ffmpeg {quoted(shutil.which('ffmpeg') or 'ffmpeg')}
Restart=on-failure
Nice=5

[Install]
WantedBy=default.target
""")

    def save(self):
        part = self.file.with_suffix(".part")
        part.touch(0o600)
        part.write_text(json.dumps(self.saved))
        part.replace(self.file)

    def ask(self, method, where, body=None, token=""):
        """Blocking."""
        who = 'MediaBrowser Client="Music player", Device="Serpantinum", DeviceId="serpantinum-music-player", Version="1"'
        question = urllib.request.Request(f"http://127.0.0.1:{self.saved['port']}{where}", method=method, data=None if body is None else json.dumps(body).encode(),
                                          headers={"Content-Type": "application/json", "Authorization": who + (f', Token="{token}"' if token else "")})
        with urllib.request.urlopen(question, timeout=30) as got:
            text = got.read()
            return json.loads(text) if text else None

    def answers(self):
        """While it starts, a stand-in of Jellyfin answers, which writes its keys in another way. Blocking."""
        try:
            return "StartupWizardCompleted" in self.ask("GET", "/System/Info/Public")
        except (OSError, ValueError, TypeError):
            return False

    async def up(self, seconds=90):
        end = time.monotonic() + seconds
        while not await asyncio.to_thread(self.answers):
            self.check()
            if time.monotonic() > end:
                raise Trouble("server")
            await asyncio.sleep(0.4)

    def first_time(self):
        """A user with a password, the Music folder, and a key for the player. Blocking."""
        signs = "abcdefghjkmnpqrstuvwxyz23456789"       # none that look alike, since it is typed on a phone
        password = "-".join("".join(secrets.choice(signs) for _ in range(4)) for _ in range(4))
        self.ask("POST", "/Startup/Configuration", {"UICulture": "en-US", "MetadataCountryCode": "US", "PreferredMetadataLanguage": "en"})
        self.ask("GET", "/Startup/User")
        self.ask("POST", "/Startup/User", {"Name": USER, "Password": password})
        self.ask("POST", "/Startup/RemoteAccess", {"EnableRemoteAccess": False, "EnableAutomaticPortMapping": False})
        self.ask("POST", "/Startup/Complete")
        token = self.ask("POST", "/Users/AuthenticateByName", {"Username": USER, "Pw": password})["AccessToken"]
        self.music.mkdir(parents=True, exist_ok=True)
        # it reads the files as they are, asks nobody about them, and writes nothing beside them
        quiet = [{"Type": kind, "MetadataFetchers": [], "MetadataFetcherOrder": [], "ImageFetchers": [], "ImageFetcherOrder": []} for kind in ("MusicArtist", "MusicAlbum", "Audio")]
        self.ask("POST", "/Library/VirtualFolders?name=Music&collectionType=music&refreshLibrary=true", {"LibraryOptions": {
            "Enabled": True, "EnableRealtimeMonitor": True, "SaveLocalMetadata": False, "SaveLyricsWithMedia": False, "TypeOptions": quiet, "PathInfos": [{"Path": str(self.music)}]}}, token)
        self.ask("POST", "/Auth/Keys?app=Serpantinum%20music%20player", None, token)
        return {"password": password, "key": self.ask("GET", "/Auth/Keys", None, token)["Items"][0]["AccessToken"]}

    async def turn(self, on):
        """Run it, now and after every login, or not."""
        problem, self.ended = "", ""
        if self.url:
            await self.control("enable" if on else "disable", "--now", UNIT)
            try:
                if on:
                    await self.up()
            except Trouble as trouble:
                problem = str(trouble)
        await self.tell(problem, connect=on and not problem)

    async def open(self, on):
        """Let phones and other devices in the home network in, or not."""
        problem, self.ended = "", ""
        if self.url:
            self.saved["lan"] = on
            self.write_network()
            self.save()
            await self.control("restart", UNIT)
            try:
                await self.up()
            except Trouble as trouble:
                problem = str(trouble)
        await self.tell(problem)

    async def remove(self):
        await self.clear()
        await self.tell(connect=False)

    async def clear(self):
        """Away with the program, its data and its service. The music stays."""
        await self.control("disable", "--now", UNIT)
        self.unit.unlink(missing_ok=True)
        await self.control("daemon-reload")
        await asyncio.to_thread(shutil.rmtree, self.folder, True)
        self.saved = {}

    async def awake(self, url):
        """After a login it may still be starting when the player already asks it."""
        if url and url == self.url and await self.control("is-active", "--quiet", UNIT) == 0:
            try:
                await self.up(25)
            except Trouble:
                pass
