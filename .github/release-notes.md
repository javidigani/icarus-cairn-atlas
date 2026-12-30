A full map with the stone cairns you have named as markers.

## Install

The easiest way is the [Icarus Vanilla+ Mod Manager](https://github.com/javidigani/icarus-vanilla-plus-mod-manager/releases).

By hand: install the stable [UE4SS v4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases) if you don't have it, close Icarus, and extract `@ZIP@` into `<Steam library>\steamapps\common\Icarus\Icarus\Binaries\Win64\ue4ss\Mods\`. If the folder is already there, copy over it instead of deleting it first.

Install it on your own PC. A dedicated server needs nothing installed. The [README](https://github.com/javidigani/icarus-vanilla-plus-cairn-atlas#readme) has the full steps.

## Changes

- One key for all the mods: **F2** opens a round menu that shows and hides them. Choose **Cairn Atlas** there. F5 and Ctrl+F5 are no longer used: the cairns on the minimap now have a checkbox in the minimap's settings. Update all your Vanilla+ mods together, so that none of them still listens to its old key.
- The key can be changed for all mods at once in `IcarusVanillaPlus_menu.txt`, in the `ue4ss\Mods` folder. A `KEY` line in this mod's own settings file no longer does anything.

## Status

Earlier versions were tested in single player and on a dedicated server. The menu has not been tried in the game yet.
