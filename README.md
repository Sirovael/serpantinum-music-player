# Music player and downloader for Serpantinum

**Download music and play it**, without leaving the shell. Search YouTube Music and SoundCloud, click download, and the song is saved as an audio file in your Music folder. Sort your songs into playlists, or import a playlist file, and play them offline, all in the look of Serpantinum's Material widgets. It also plays from your own Jellyfin server.

> **HUGE thanks to [mus138](https://github.com/mus138)!** The whole Jellyfin support and the Albums page are their work, a gift to everyone who uses this player.

![The player playing a song, with the sound drawn around the cover](screenshots/playing.png)

| | |
| --- | --- |
| ![The home page](screenshots/home.png) | ![The player in the colours of another wallpaper](screenshots/colours.png) |
| Home: your songs, last played and most played | The colours follow your wallpaper |
| ![Lyrics that follow the song](screenshots/lyrics.png) | ![The settings page with eight looks](screenshots/options.png) |
| Lyrics that follow the song | 8 looks and 71 settings |

<img src="screenshots/mini.png" alt="The mini player under the bar" width="260">

The mini player, under its bar button.

## Downloading music

1. Open the player and go to **Search**. Type a song or an artist, or paste a link from YouTube Music or YouTube. The results are songs only, no videos. The buttons below the field choose where to search: **YouTube Music**, **SoundCloud** or both. A logo on each song shows where it is from.
2. Click the download button beside a result. Several songs can download at the same time, and a strip at the top shows how far they are on every page. If one doesn't work, you can try it again from there.
3. The song appears under **Songs** with its cover. The title and artist are written into the file. From there you can play it, love it or add it to playlists.
4. Its lyrics are saved beside it as a `.lrc` file, when lrclib.net has them and "Find lyrics online" is on.

**Whole albums:** choose **Albums** beside the search field. The search then finds only albums, on YouTube Music. The button beside one downloads all its songs; a click on it shows them, so you can also take single ones. An album gets a folder of its own, `Artist - Album`, with numbered songs, and shows up on the **Albums** page. A song of it that you already have is not downloaded again. Singles are left out.

**Playlist files:** open **Playlists** and click **Import** to turn a `.m3u8` or `.m3u` file into a playlist, for example one that you exported from another player or a streaming service. Songs you already have are used as they are. The others are searched for on YouTube Music, then on SoundCloud, and downloaded, and the playlist keeps the order of the file.

- Artist, title and length have to fit, so that a cover version or a live recording doesn't slip in. Songs that aren't clearly found are listed as missing. Click one to search for it yourself.
- You can stop at any time, and go on with **Try again**, also after a restart. Importing the same file again only adds what is new in it.
- A `.m3u8` file can also be a video stream from a website. That isn't a playlist of songs, and the player says so.

Some more things to know:

- Songs are normal audio files in your Music folder (or another folder you choose), so other players can use them too.
- They keep the best sound there is online. You can also have them saved as M4A or MP3.
- Songs you already have in that folder show up as well.
- Paste the link of a playlist on YouTube Music or YouTube to see its songs (up to 200). **Download all** saves them into a playlist of the same name, in the same order. The link of an album on YouTube Music opens that album. A link to a video only ever gives you that one song.

Only download what you are allowed to.

## What it has

- **Search and downloads** from YouTube Music and SoundCloud, with `yt-dlp`, and a search for whole albums. SoundCloud songs that only paying listeners can hear in full are left out.
- **Playlists** of your downloaded songs, or imported from a `.m3u8` file, sorted by dragging, with your own picture as the cover. Open a playlist and click its cover to choose one.
- **Player** in three sizes (mini, normal, large) with pages for home, search, songs, playlists, lyrics and queue, and settings.
- **Lyrics** that follow the song. Click a line to go there.
- **Albums**, of your own files and of a Jellyfin server.
- **Jellyfin**: the songs, covers, lyrics and favorites of your server, next to your own files. No server yet? One button sets one up.
- **Queue** that you can sort by dragging and save as a playlist, and "play next" on a right click.
- **Goes on where you stopped**, in the same song and at the same place, also after a restart.
- **Tidy names**: "(Official Video)" and an artist in front of the title are hidden. The files stay as they are.
- **Loved songs, play counts and last played**, used for the shelves on the home page and for sorting.
- **Sleep timer** that fades the music out, **playing speed, bass, treble** and one loudness for all songs.
- **Bar button** with the cover, a ring that shows how far the song is, sound bars and buttons. You choose what every click and the wheel do.
- **Sixteen desktop widgets**: player card, record player, cover, strip, sound bars, lyrics, one big lyric line, up next, playlists, a shelf with your recent, most played, loved or new songs, a clock with the cover in it, a progress ring, buttons, a cassette, a photo and your numbers.
- **Options for each widget**, in the row below it while you edit the desktop: card and what moves in it, text size, which buttons and whether they wait for the pointer, what a click and the mouse wheel do, hiding while nothing plays, and more that fits the widget.
- **Launcher**: type `music` and part of a name to play a song or a playlist.
- **System panel**: a small player, when you turn it on.

The player uses the shell's own buttons, text fields, seek bar, font and colours, and follows the opacity, blur and liquid glass of your theme. Playback shows up as a normal media player, so media keys and Serpantinum's own music popup work with it.

## Jellyfin

Made by [mus138](https://github.com/mus138).

**You have no server?** Press **Set up Jellyfin for me** in Settings > Jellyfin. The player then downloads the official Jellyfin 12.4 (about 90 MB, 240 MB on the disk), checks that it is exactly the expected file, makes a user with a random password, adds your Music folder and connects itself. Nothing is installed before you press it, and it needs no root.

- It runs as a service of your user (`serpantinum-music-jellyfin.service`), now and after every login, with about 280 MB of memory. A switch turns that off.
- Only this computer can reach it. **Let your phone in** opens it to your home network, never to the internet; the Jellyfin app then needs the address and the login that the settings show.
- Songs that are both in your Music folder and on the server show up once.
- Hold the bin to remove the program, its data and the service. Your music stays. Do that before you uninstall the plugin; otherwise the files stay in the plugin's data folder, and the service no longer starts.
- It needs systemd and a 64-bit PC or ARM computer with glibc.

**You have one:** Enter the server address and an API key (Jellyfin dashboard > API keys) in Settings > Jellyfin. The server's songs then show beside your local files. An **Albums** page appears with a server, or when local files have an album tag or lie in a subfolder, which then counts as an album. Favorites are those of your Jellyfin user, and the heart changes them on the server. With several users on the server, the settings show their names, and you pick yours. The key gives full access to your server and is kept as plain text in the plugin's settings. Searches for lyrics and covers go to that server.

## Settings

The bar button has two styles under **Bar and panel**: the classic one, and a media strip with the time and previous, play and next.

There are 71 settings and 8 ready-made looks. Open them with the cog in the player, or in Settings > Plugins > Music player. Both show the same page.

| Section | What you can change |
| --- | --- |
| Looks | Material, Vinyl, Aurora, Party, Cinema, Candy, Calm, Minimal, or a random one |
| Colours | Main colour (theme, from the cover, or any colour), tint, moving background, corner shapes, own transparency and rounding |
| Cover | Shape, record or tile, 9 shapes, size, turning, halo, flying notes, hearts, stars or bubbles |
| Sound picture | A ring of bars or waves that follows the shape of the cover, or bars or a wave below; detail, height, how sharply it reacts, glow, peak dots, rings on a kick, bounce with the beat |
| Motion | On or off, speed, springiness, how lists come in, bursts |
| Layout | Size, side, list or covers, order of the songs, row height, text size, seek bar, time that is left, first page |
| Bar and panel | What the bar button shows and does, panel player, messages for new songs and finished downloads |
| Sound and lyrics | Bass, treble, loudness, speed, lyrics online, lyrics size |
| Downloads | Folder, tidy names, file type, number of results, downloads at the same time |
| Jellyfin | Server address, API key, whose favorites (only with several users) |

## Keys in the player

| Key | What it does |
| --- | --- |
| Space | Play or pause |
| Left, Right | 5 seconds back or on |
| Ctrl+Left, Ctrl+Right | Previous or next song |
| Up, Down | Volume |
| M | Mute |
| L, S, R | Love, shuffle, repeat |
| Tab, 1 to 6 (7 with albums) | Change the page |
| / or Ctrl+F | Search |
| Enter in the Songs search | Play what was found |

## What it needs

Serpantinum 2.8.3 or newer, `python3`, `mpv`, `yt-dlp` and `ffmpeg`. On Arch: `sudo pacman -S python mpv yt-dlp ffmpeg`. If one is missing, the player says which. Optional: `mpv-mpris` for media keys, `python-mutagen` to write covers and names into the files, and `gio` (glib2) to move deleted songs to the trash. Without `gio` songs can't be deleted from the player.

## Install

From Settings > Plugins, or:

```
serpantinum plugin install sirovael.music-player
```

It asks for two permissions: **run commands**, for the programs above, and **network**, for searching, downloading and lyrics. Without the network permission everything you already have still plays.

Then add **Music player** to the bar or the desktop in Serpantinum's settings.

## Commands for key bindings

```
serpantinum plugin popup sirovael.music-player player toggle
serpantinum plugin ipc sirovael.music-player toggle
```

Instead of `toggle` the second one also takes `next`, `previous`, `love`, `mute`, `mini`, `status`, `volume 40` (or `volume +5`), `play "part of a name"`, `playlist "a name"`, `sleep 30` (minutes, 0 turns it off), `search "a song"`, `albums "an album"`, `importList "/path/to/file.m3u8"`, `open <page>` (home, search, songs, playlists, albums, playing, settings), `look <name>` (or `look surprise`) and `set <option> <value>`, for example `set accent cover`. The names of all options are in `Options.js`.

## Where things are

- Songs: your Music folder, or the folder chosen in the settings. Every audio file in it shows up, not only downloaded ones.
- Playlists and their covers, loved songs and play counts: `~/.local/share/serpantinum/plugin-data/sirovael.music-player/`
- Lyrics: a `.lrc` file with the same name beside the song, lyrics inside the file, or lrclib.net.

Deleting a playlist never deletes its songs. Deleting a song moves the file and the `.lrc` file beside it to the trash.

## Privacy

- Searches go to YouTube Music and SoundCloud, and downloads to the one that has the song. Covers in the search results are loaded from their image servers.
- Importing a playlist file sends the artist and title of each song you don't have yet to YouTube Music and, when it isn't there, to SoundCloud. The file itself stays on your computer.
- While lyrics are shown for a song that has none of its own, its title, artist and length go to lrclib.net. The same happens once after a download, to save the lyrics. Turn off "Find lyrics online" to stop both.
- **Set up Jellyfin for me** downloads Jellyfin from repo.jellyfin.org, once per press. That server doesn't look up your music on the internet. Its login and key are kept in the plugin's data folder, in a file that only your user can read; the key is also in the plugin's settings.
- Jellyfin songs, covers and favorites come from the server you enter in the settings, and only from there. Without one, no Jellyfin server is contacted.

Nothing else leaves the computer.

## Files

- `player.py` runs in the background, starts when the player is first used, and does the searching, downloading and playing. `Main.qml` talks to it, and the other QML files only show what `Main.qml` knows.
- `importer.py` reads playlist files and decides which search result is the right song.
- `jellyfin.py` asks a Jellyfin server for its songs, covers, lyrics and favorites.
- `server.py` sets up and looks after a Jellyfin server of its own, and `ServerCard.qml` is its part of the settings.
- `Options.js` lists every option with its default. `Look.qml` turns them into colours, sizes and motion, and every part of the player asks it. `OptionsView.qml` is the settings page. A new option needs a line in `Options.js` and its texts in `i18n/en.json`.
- `shaders/` holds the drawing that follows the shape of a cover (`outline`), the cut-out covers (`cover`) and the fading edges of lists (`fade`). After a change run `shaders/build.sh`, which needs `qsb` from Qt's shader tools. The compiled files are included, so using the plugin doesn't need it.
- `Surface.qml` and `Card.qml` hold the opacity, blur and glass rules.
- `Sound.qml` runs the shell's analyser (`serpantinum-audio visualizer`) while something shows the sound, and `Levels.js` turns its bands into bars, peaks and kicks. `SoundRing.qml` and `SoundBars.qml` draw them. Without the analyser everything still works, only without the movement.
