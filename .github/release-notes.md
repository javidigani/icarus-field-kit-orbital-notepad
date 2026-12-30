Tasks for yourself and for everyone, added at the Orbital Exchange and shown on the screen.

## Install

The easiest way is the [Icarus Vanilla+ Mod Manager](https://github.com/javidigani/icarus-vanilla-plus-mod-manager/releases).

By hand: install the stable [UE4SS v4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases) if you don't have it, close Icarus, and extract `@ZIP@` into `<Steam library>\steamapps\common\Icarus\Icarus\Binaries\Win64\ue4ss\Mods\`. If the folder is already there, copy over it instead of deleting it first.

On a dedicated server, the same folder also goes on the server. If you play alone or host, your PC is the server. The [README](https://github.com/javidigani/icarus-vanilla-plus-orbital-notepad#readme) has the full steps.

## Changes

- One key for all the mods: **F2** opens a round menu that shows and hides them. **To-do list** hides and shows the tasks on the screen. F6 is no longer used. Update all your Vanilla+ mods together, so that none of them still listens to its old key.
- The key can be changed for all mods at once in `IcarusVanillaPlus_menu.txt`, in the `ue4ss\Mods` folder. A `KEY` line in this mod's own settings file no longer does anything.

## Status

Tested on a PC that is its own server. Dedicated servers and two players at once have not been tried yet. The menu opens in the game, but hiding the tasks with it has only been tested against a stand-in for the game.
