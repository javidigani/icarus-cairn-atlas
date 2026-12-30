# Icarus Cairn Atlas

A map marker mod for the Steam game **Icarus** that shows the stone cairns you name as custom markers on a full map, built as a [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) Lua mod.

**For players who love Icarus but can't play it every day.** These mods don't play the game for you. They get you back into it faster. This one helps you **find your way**. Exploring is still up to you: it never reveals a part of the map you haven't been to.

- Build the game's own stone cairn, give it any name, such as "Big cave by the lake", and it shows on a full map with that name.
- Shows you and the other players near you in your in-game colours.
- Respects the game's fog of war: places you haven't explored stay dark, and cairns there stay hidden.
- Remembers the named cairns you have seen, per prospect, also when you are far away from them.
- The game itself saves and shares the names, so friends with the mod see the same markers, and the names survive without it.
- Can also show the cairns on [Icarus Minimap](https://github.com/javidigani/icarus-vanilla-plus-minimap), if you have it (optional).

It only reads game state. It does not change any game file or save data. It writes four files of its own: `IcarusVanillaPlus_CairnAtlas_cairns.txt`, `IcarusVanillaPlus_CairnAtlas_settings.txt` and `IcarusVanillaPlus_menu.txt` in `ue4ss\Mods`, and `fog.png` in the mod's folder.

Part of the **Icarus Vanilla+** package: the [Icarus Vanilla+ Mod Manager](https://github.com/javidigani/icarus-vanilla-plus-mod-manager) installs these mods, keeps them up to date and turns each one on or off.

## Install with the mod manager (easiest)

The mod manager is the easiest way to install the Vanilla+ mods and turn them on or off. It is a small Windows app, and it can install UE4SS for you too.

1. Download [IcarusVanillaPlus-Setup.exe](https://github.com/javidigani/icarus-vanilla-plus-mod-manager/releases/latest/download/IcarusVanillaPlus-Setup.exe) and run it. Windows may warn about an unknown publisher, because the app isn't signed. To run it anyway, choose **More info**, then **Run anyway**.
2. Open **Icarus Vanilla+ Mod Manager** from the Start menu.
3. Confirm the Icarus folder it finds, or choose the folder yourself.
4. Close Icarus. If the manager offers to install UE4SS, do that first. Then turn on **Cairn Atlas** with its switch. The first time, that also installs it.

If you'd rather not install the manager, its [releases page](https://github.com/javidigani/icarus-vanilla-plus-mod-manager/releases/latest) also has a zip with the same app. Extract it into a folder of its own and open `Icarus Vanilla+ Mod Manager.exe`.

If you only want this one mod, you can install it without the manager, with an AI agent or by hand:

## Install with an AI agent

If you use an AI coding agent that can work with files on your PC (for example Claude Code), paste this prompt into it:

```text
Install the Icarus cairn atlas mod from https://github.com/javidigani/icarus-vanilla-plus-cairn-atlas on
this Windows PC, following the "Manual install" steps in its README.

1. Find my Icarus install through Steam (check every Steam library folder listed in
   steamapps\libraryfolders.vdf). The target folder is
   <library>\steamapps\common\Icarus\Icarus\Binaries\Win64.
2. If UE4SS is not already there (no dwmapi.dll and ue4ss folder in Win64), download the
   stable UE4SS v4.0.0 zip (UE4SS_v4.0.0.zip, not the zDEV one) from
   https://github.com/UE4SS-RE/RE-UE4SS/releases and extract dwmapi.dll and the ue4ss
   folder into Win64.
3. Copy the IcarusVanillaPlus_CairnAtlas folder from the repository into Win64\ue4ss\Mods\, keeping
   its enabled.txt file. If an older copy of this mod is already there, copy over it
   and don't delete anything: a cairns.txt inside it holds the cairns I have found. Keep the
   IcarusVanillaPlus_CairnAtlas_*.txt files in Mods too.
   If there is a folder called IcarusCairnAtlas, the mod's earlier name, rename it to
   IcarusVanillaPlus_CairnAtlas before copying, and remove its line from Mods\mods.txt if it has one.
4. Apart from replacing an older copy of this mod, only add new files. Don't change, move
   or delete any existing game file, and don't touch my save data.
5. Before each step, tell me what you will download or copy and where, and wait for my OK.
   At the end, list every file you added so I can remove them later.
```

Then start Icarus and load into a prospect. Check the agent's steps before you approve them, as you would with any download.

## Manual install

You only copy UE4SS and this mod folder into the game's `Win64` folder by hand.

1. Download the **stable UE4SS v4.0.0** release (the `UE4SS_v4.0.0` zip, not the `zDEV` one) from
   https://github.com/UE4SS-RE/RE-UE4SS/releases
2. Extract `dwmapi.dll` and the `ue4ss` folder into
   `<Steam library>\steamapps\common\Icarus\Icarus\Binaries\Win64`.
   These are new files; no existing game file is changed.
3. Copy the `IcarusVanillaPlus_CairnAtlas` folder from this repository into
   `...\Win64\ue4ss\Mods\`, so you end up with `...\Win64\ue4ss\Mods\IcarusVanillaPlus_CairnAtlas\Scripts\main.lua`.
   The `enabled.txt` file inside it turns the mod on.
4. Start Icarus and load into a prospect. Wait about 30 seconds, then press F2 and click **Cairn Atlas**, if a menu opens. The map opens with "CAIRN ATLAS" at the top.

A dedicated server needs nothing installed.

### Updating

The mod manager updates the mod for you. If you installed it without the manager:

Close Icarus and replace the mod's folder with the new one. Your cairns and settings are kept beside it, in the `IcarusVanillaPlus_CairnAtlas_*.txt` files in `ue4ss\Mods`.

If the old folder still has a `cairns.txt` in it, copy the new folder over the old one instead of deleting it first. The mod moves that file out the next time the game starts.

The folder was called `IcarusCairnAtlas` before. If you have that one, close Icarus, rename it to `IcarusVanillaPlus_CairnAtlas`, and copy the new folder over it. If `ue4ss\Mods\mods.txt` has a line for `IcarusCairnAtlas`, delete that line. Files in `ue4ss\Mods` that start with `IcarusCairnAtlas_` are renamed by the mod. If both folders are there and turned on, only the old one runs.

## Controls

| Key | Action |
| --- | --- |
| F2 | Open or close the menu: **Cairn Atlas** opens or closes the atlas (a game menu also closes it) |

With several Vanilla+ mods, F2 opens one round menu for all of them. Move the mouse to **Cairn Atlas** and click. The middle of the menu says what a click does. F2 or Esc closes it without a choice. If this is the only one with something to show, F2 shows and hides it directly, without the menu.

The key is the same for all Vanilla+ mods. To use another one, change `KEY` in `ue4ss\Mods\IcarusVanillaPlus_menu.txt` and restart the game. The file appears after the first start. Pick a key the game doesn't use: F3, for example, is its Take Screenshot key.

To explore a map and name cairns without starting the game, download [docs/simulation.html](docs/simulation.html) and open it in a browser.

### Naming cairns

Unnamed cairns stay hidden, and so do cairns still called by the default name ("Waystone" in English).
Open a cairn in the game to name it. Clear the name to take it off the map. Only cairns that are placed in the world count, not ones you carry.

### Remembered cairns

A dedicated server only sends cairns within about 1 km of you, so the mod keeps the named cairns you have seen
in `ue4ss\Mods\IcarusVanillaPlus_CairnAtlas_cairns.txt`. It forgets one when you come near and it is gone. Delete that file to forget them all.

### Fog of war

The atlas clears around the places you have explored, with a soft edge modelled on the game's own map, and updates as you explore.
If the mod can't read what you have explored, the whole map stays dark.

## Works with Icarus Minimap (optional)

If a version of [Icarus Minimap](https://github.com/javidigani/icarus-vanilla-plus-minimap) that shares its position is installed too,
the same cairns appear on it. To hide them there, untick **Cairns on the minimap** in the minimap's settings. Neither mod needs the other.

## Uninstall

Delete the `IcarusVanillaPlus_CairnAtlas` folder. The list of cairns you have seen and your settings stay in the `IcarusVanillaPlus_CairnAtlas_*.txt` files beside it. Delete those too if you don't need them. If you remove all Vanilla+ mods, delete `IcarusVanillaPlus_menu.txt` there too. The cairns and their names stay in the game.
To remove UE4SS entirely, delete `dwmapi.dll` and the `ue4ss` folder from `Win64`.

## Troubleshooting

Look in `...\Win64\ue4ss\UE4SS.log` for lines starting with `[IcarusVanillaPlus_CairnAtlas]`.

| Message | What it means |
| --- | --- |
| `no map data for ...` | The atlas doesn't know this map, so it doesn't open there |
| `The map stays covered` | The game's record of explored places isn't there yet. If the map is still dark after a minute, it couldn't be read |
| `drawing the fog failed` | The fog image couldn't be made or loaded. The map stays as dark as it was |
| `no minimap that shares its position yet` | Normal without Icarus Minimap. With it, that version doesn't share its position |

## Files

| Path | What it does |
| --- | --- |
| `docs/` | Interactive simulation of the atlas, see [docs/README.md](docs/README.md) |
| `tests/menu_test.lua` | Checks the menu against a small stand-in for the game: `pip install lupa`, then `python tests/run_menu.py` |
| `.github/` | Publishes a release with the mod's zip, started by hand from the Actions tab |
| `Scripts/main.lua` | Entry point: reads game state, timers, key binds |
| `Scripts/renamed.lua` | Keeps the mod from running twice while a copy under its earlier name is still turned on |
| `Scripts/bar.lua` | Tells the optional Icarus Vanilla+ icon bar that this mod is running |
| `Scripts/menu.lua`, `Scripts/wheel.lua` | The menu, the same in every Vanilla+ mod that has something to show |
| `Scripts/fonts.lua` | Finds the game's own fonts |
| `menu/` | The pictures of the menu |
| `IcarusVanillaPlus_menu.txt` | In `ue4ss\Mods`: the key that opens the menu |
| `Scripts/cairns.lua` | Finds named cairns and remembers them |
| `Scripts/atlas.lua` | Builds and draws the full map |
| `Scripts/fog.lua`, `Scripts/png.lua` | Reads what you have explored and draws the fog as an image |
| `Scripts/minimap.lua` | Draws the cairns on Icarus Minimap (optional) |
| `Scripts/players.lua`, `Scripts/identity.lua` | Players and their colours |
| `Scripts/mapdata.lua` | Map bounds and texture paths per map |
| `Scripts/tracker.lua` | Keeps track of game objects without repeated scans |
| `Scripts/ui.lua` | Shared drawing helpers |
| `Scripts/keep.lua`, `Scripts/options.lua` | Keep your cairns and settings outside the mod's folder |
| `fog.png` | Written by the mod while you play |
| `IcarusVanillaPlus_CairnAtlas_cairns.txt`, `IcarusVanillaPlus_CairnAtlas_settings.txt` | In `ue4ss\Mods`: the cairns you have seen, and your settings |

Tested with Icarus 3.1.1 and UE4SS v4.0.0, in single player and on a dedicated server. The menu was tested in single player.

## How does this mod control performance impact and lag?

Icarus can lag on its own, so this mod is built to stay out of the way:

- **Client-side only.** It runs on your PC and sends nothing to the server or other players. It can't add server lag or network traffic.
- **No full-object scans during play.** Scanning every object in the game is what usually causes hitches in UE4SS mods. This mod scans when a map loads, to find existing cairns and the game's map data. After that the game tells it when new ones appear, and it looks them up by name.
- **Cairns are read once a second.** Never per frame. The cairns file is only written when you join a prospect or a named cairn changes.
- **The atlas is built ahead of time.** After you join, it is put together in small steps and kept hidden, so opening it only has to show it. In a test on Olympus this took 13 ms in total, and the slowest step took 1 ms. The map uses the game's own textures.
- **The fog is drawn in small steps.** Reading and drawing it takes about 3 ms at a time, ten times a second. The image is redrawn only when you have explored something new, and at most every 5 seconds. Loading it took 5 ms in the same test.
- **Light work while the atlas is open.** It updates ten times a second, not every frame.
- **Little work while it is closed.** Each frame it only checks whether there is something to show. Cairns on the minimap follow it every frame, but only while the minimap shows and there are cairns to draw.
- **The menu costs almost nothing while it is closed.** Each frame it only looks whether you pressed the key or chose something. Its pictures are loaded when you first open it in a world.
- **Read-only.** It never changes game state or save data.
- **Optional extras can be turned off.** The cairns on the minimap have a checkbox in the minimap's settings. `CAIRNS_ON_MINIMAP = false` in `IcarusVanillaPlus_CairnAtlas_settings.txt` does the same.

## License

Apache License 2.0, see [LICENSE](LICENSE).
