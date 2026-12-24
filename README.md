<img src="assets/icon.svg" width="64" height="64" alt="">

# Slippery Slope

*Ninjas vs pirates vs paperwork.* A cartoon open-sea adventure about a ski town that slid into the
Caribbean, four schoolchildren (one is a pelican) and one permission slip.

This is an original game with its own characters, town, story, art and music.

![Moss duels the pirate captain on deck](docs/screenshots/duel.png)

## Play on Windows

1. Download the Windows zip from
   [www.ministryofinternet.ca/sloppy-pirates](https://www.ministryofinternet.ca/sloppy-pirates) or the
   [latest release](https://github.com/megaschlong/slippery-slope/releases/latest).
2. Unzip the whole folder and double-click `SlipperySlope.exe`. Nothing else is needed.

Windows may warn about an unknown publisher, because the game is not signed. Choose **More info**,
then **Run anyway**. It needs 64-bit Windows 10 or 11 and a graphics card with Vulkan or Direct3D 12.

## Play on Linux

1. Download the Flatpak from [www.ministryofinternet.ca/sloppy-pirates](https://www.ministryofinternet.ca/sloppy-pirates).
2. Install and start it. Flatpak fetches what else it needs from Flathub the first time:

```
flatpak install --user slippery-slope-1.0.0-x86_64.flatpak
flatpak run ca.ministryofinternet.SlipperySlope
```

It keeps its saved games in `~/.var/app/ca.ministryofinternet.SlipperySlope/data/godot/app_userdata/Slippery Slope`.

## Build and install on Linux

You need git, a graphics card with working Vulkan drivers, and **Godot 4.8** or a later 4.x. None
of this needs root.

**1. Get Godot.** Use your distribution's package if `godot --version` says 4.8 or later.
Otherwise use the official download, which is a single file:

```
curl -LO https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip
unzip Godot_v4.8-stable_linux.x86_64.zip -d ~/.local/bin
ln -s Godot_v4.8-stable_linux.x86_64 ~/.local/bin/godot
```

**2. Build and install the game.**

```
git clone https://github.com/megaschlong/slippery-slope.git
cd slippery-slope
./install.sh
```

This takes under a minute and installs under `~/.local`. Start the game from your applications
menu, or with `slippery-slope`. If that command is not found, `~/.local/bin` is not on your `PATH`:
use `~/.local/bin/slippery-slope`.

| | |
|---|---|
| Godot is somewhere else | `GODOT=/path/to/godot ./install.sh` |
| Install somewhere else | `PREFIX=/some/folder ./install.sh` |
| Update | `git pull && ./install.sh` |
| Uninstall | `./install.sh --remove` (keeps saved games) |
| Play without installing | `./play.sh` |

Saved games are in `~/.local/share/godot/app_userdata/Slippery Slope`.

### Stand-alone builds

A stand-alone build runs on computers without Godot. It needs Godot's export templates (a 1.3 GB
download), once:

```
curl -LO https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz
unzip Godot_v4.8-stable_export_templates.tpz
mkdir -p ~/.local/share/godot/export_templates
mv templates ~/.local/share/godot/export_templates/4.8.stable
```

Then `tools/build.sh linux`, `tools/build.sh windows` or `tools/build.sh flatpak` puts a finished
package in `build/`. The templates must match your Godot version exactly. The Flatpak also needs
Flatpak's own tools, once:

```
flatpak install --user flathub org.flatpak.Builder org.freedesktop.{Platform,Sdk}//26.08
```

## Controls

| | |
|---|---|
| Walk | WASD, Shift to run, Space to jump, C to dodge |
| Fight | Left click combo, right click spin, 1 2 3 4 for the party's abilities |
| Talk, use, dig, dock | E |
| Sail | W S sails, A D steer, click to fire the side you look at |
| At sea | R shot type, G change flag, F board |
| Journal, chart, pause | J, M, Esc |

A gamepad also works. The game saves by itself when you land, set sail or finish a quest.
Difficulty and graphics are under Settings.

## More

- [How it was designed and built](docs/DESIGN.md)
- [How to add quests and dialogue](docs/WRITING.md)

## Licence

The game, including its art, writing, music and code, is under the
[BSD 3-Clause licence](LICENSE). The fonts (Bangers, Nunito and Courier Prime) are not: they are
under the SIL Open Font License, in `fonts/*-OFL.txt`. Packaged builds also contain the Godot
engine, whose notices are included in their `licences` folder.

Created in [T3 Code](https://t3.codes).
