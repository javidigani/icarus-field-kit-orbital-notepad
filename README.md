# Icarus Orbital Notepad

An in-game to-do list and shared notepad mod for the Steam game **Icarus**, built as a [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) Lua mod.

**For players who love Icarus but can't play it every day.** These mods don't play the game for you. They get you back into it faster. This one helps you **pick up where you left off**: write down what you were doing, and read it when you come back.

- Adds a **TO-DO LIST** button to the Orbital Exchange screen, beside REQUEST EQUIPMENT.
- Opens a plain text notepad that every player with the mod can read and change.
- Keeps one list per prospect. Every Orbital Exchange in the prospect opens the same one.
- Shows the list in the chat to anyone who types `!todo`, even without the mod on their PC.
- Combines the changes when two players edit at the same time.
- Goes on the **server** and on the PC of each player who wants to use the list. Players without the mod don't see the button, but can read the list with `!todo`.

It does not change any game file or save data. The list is kept in a small text file on the server.

Part of the **Icarus Vanilla+** package: the [Icarus Vanilla+ Mod Manager](https://github.com/javidigani/icarus-vanilla-plus-mod-manager) installs these mods, keeps them up to date and turns each one on or off.

## Install with the mod manager (easiest)

The mod manager is the easiest way to install the Vanilla+ mods and turn them on or off. It is a small Windows app, and it can install UE4SS for you too.

1. Download the `IcarusVanillaPlus` zip from the manager's [releases page](https://github.com/javidigani/icarus-vanilla-plus-mod-manager/releases), extract it anywhere, and open `Icarus Vanilla+ Mod Manager.exe`. Windows may warn about an unknown publisher, because the app isn't signed. To open it anyway, choose **More info**, then **Run anyway**.
2. Confirm the Icarus folder it finds, or choose the folder yourself.
3. Close Icarus. If the manager offers to install UE4SS, do that first. Then turn on **Orbital Notepad** with its switch. The first time, that also installs it.

The manager looks after the mods on a player's PC. For a dedicated server, use the steps under [Dedicated server](#dedicated-server).

If you only want this one mod, you can install it without the manager, with an AI agent or by hand:

## Install with an AI agent

If you use an AI coding agent that can work with files on your PC (for example Claude Code), paste this prompt into it. Do this on each player's PC and on the server PC:

```text
Install the Icarus Orbital Notepad mod from
https://github.com/javidigani/icarus-vanilla-plus-orbital-notepad on this Windows PC, following the
"Manual install" steps in its README.

1. Ask me whether this PC is for playing, runs the dedicated server, or both.
   - For playing: find my Icarus install through Steam (check every Steam library folder
     listed in steamapps\libraryfolders.vdf). The target folder is
     <library>\steamapps\common\Icarus\Icarus\Binaries\Win64.
   - For the dedicated server: the target is the Icarus\Binaries\Win64 folder that holds
     IcarusServer-Win64-Shipping.exe. Ask me to stop the server first.
2. If UE4SS is not already there (no dwmapi.dll and ue4ss folder in Win64), download the
   stable UE4SS v4.0.0 zip (UE4SS_v4.0.0.zip, not the zDEV one) from
   https://github.com/UE4SS-RE/RE-UE4SS/releases and extract dwmapi.dll and the ue4ss
   folder into Win64.
3. On the server only: in ue4ss\UE4SS-settings.ini, set GuiConsoleEnabled and
   GuiConsoleVisible to 0.
4. Copy the IcarusVanillaPlus_OrbitalNotepad folder from the repository into Win64\ue4ss\Mods\,
   keeping its enabled.txt file. If an older copy is there, copy over it and don't
   delete anything. Keep every file with "list_" in its name, there and in Mods: those are
   the players' lists.
   If there is a folder called IcarusOrbitalNotepad, the mod's earlier name, rename it to
   IcarusVanillaPlus_OrbitalNotepad before copying, and remove its line from Mods\mods.txt if it has one.
5. Only add new files, apart from the two settings in step 3. Don't change, move or delete
   any existing game file, and don't touch my save data.
6. Before each step, tell me what you will download, copy or change and where, and wait for
   my OK. At the end, list every file you added so I can remove them later.
```

Then start the server and the game, and open an Orbital Exchange. Check the agent's steps before you approve them, as you would with any download.

## Manual install

You only copy UE4SS and this mod folder into the `Win64` folder by hand. The mod folder is the same for players and the server.

1. Download the **stable UE4SS v4.0.0** release (the `UE4SS_v4.0.0` zip, not the `zDEV` one) from
   https://github.com/UE4SS-RE/RE-UE4SS/releases
2. Extract `dwmapi.dll` and the `ue4ss` folder into
   `<Steam library>\steamapps\common\Icarus\Icarus\Binaries\Win64`.
   These are new files; no existing game file is changed.
3. Copy the `IcarusVanillaPlus_OrbitalNotepad` folder from this repository into
   `...\Win64\ue4ss\Mods\`, so you end up with `...\Win64\ue4ss\Mods\IcarusVanillaPlus_OrbitalNotepad\Scripts\main.lua`.
   The `enabled.txt` file inside it turns the mod on.
4. Start Icarus (if it was running, close it completely first) and load into a prospect.
   Open an Orbital Exchange: the **TO-DO LIST** button is beside REQUEST EQUIPMENT.

### Updating

The mod manager updates the mod for you. If you installed it without the manager:

Close Icarus and replace the mod's folder with the new one. The lists are kept beside it, in the `IcarusVanillaPlus_OrbitalNotepad_list_*.txt` files in `ue4ss\Mods`. On a dedicated server, stop the server and do the same there.

Earlier versions kept them in the mod's folder. If the old folder still has `list_*.txt` files, copy the new folder over the old one instead of deleting it first. Each list is moved out the first time it is opened.

The folder was called `IcarusOrbitalNotepad` before. If you have that one, close Icarus, rename it to `IcarusVanillaPlus_OrbitalNotepad`, and copy the new folder over it. If `ue4ss\Mods\mods.txt` has a line for `IcarusOrbitalNotepad`, delete that line. Files in `ue4ss\Mods` that start with `IcarusOrbitalNotepad_` are renamed by the mod. If both folders are there and turned on, only the old one runs.

### Dedicated server

If you play alone or host from your own game, your PC is the server and you can skip this part.

1. Stop the dedicated server (Windows).
2. Follow steps 1 to 3 above, but use the server's `Icarus\Binaries\Win64` folder. It holds `IcarusServer-Win64-Shipping.exe`.
3. In `ue4ss\UE4SS-settings.ini`, set `GuiConsoleEnabled = 0` and `GuiConsoleVisible = 0`.
4. Start the server. Once a prospect is loaded, `ue4ss\UE4SS.log` shows `[IcarusVanillaPlus_OrbitalNotepad] ready to keep lists`.

A rented server works only if the host lets you upload `.dll` files.

## Controls

The mod has no hotkeys and no settings. The list is opened on the Orbital Exchange screen, or read in the chat.

| Control | Action |
| --- | --- |
| **TO-DO LIST** on the Orbital Exchange | Open the list |
| **SAVE** | Save the list for everyone |
| **CLOSE** or Esc | Save and close |
| `!todo` in the chat | Show the list in the chat. Longer lists are shown 10 lines at a time: `!todo 2` shows the next ones |

To write in a shared list without starting the game, download [docs/simulation.html](docs/simulation.html) and open it in a browser.

### The chat command

`!todo` works for every player on a server with the mod, also from places far from an exchange. Only the player who types it gets the answer. It shows the saved list, so text that someone is still typing is not in it. The chat can only read the list, not change it.

### How saving works

Closing the exchange or walking away from it saves too. A list holds up to 2,000 characters, fewer with accented letters or symbols.

If someone else saved while you were typing, the mod combines their changes with yours when you save.

## Where the list is kept

On the server, in `...\ue4ss\Mods\IcarusVanillaPlus_OrbitalNotepad_list_<prospect>.txt`. It is not part of the Icarus save, so back it up and move it along with your saves.

## Uninstall

Delete the `IcarusVanillaPlus_OrbitalNotepad` folder. The lists stay in the `IcarusVanillaPlus_OrbitalNotepad_list_*.txt` files beside it, on the server or on a PC that you play alone or host on. Delete those too if you don't need them. To remove UE4SS entirely, delete `dwmapi.dll` and the `ue4ss` folder from `Win64`.

## Troubleshooting

Look in `...\Win64\ue4ss\UE4SS.log` for lines starting with `[IcarusVanillaPlus_OrbitalNotepad]`.

| Line or message | What it means |
| --- | --- |
| `loaded` | The mod started |
| `ready to keep lists` | This PC or server can keep lists |
| `ready for !todo in chat` | This PC or server can answer `!todo` |
| `first answer from the server` | The connection to the server's copy of the mod works |
| `the list file is damaged, not touching it` | The first line of that list file is not `version` and a number. Fix the file, or move it away to start an empty list |
| The window says that the server doesn't have the mod | Install it there and check the server's own `UE4SS.log` |

## Files

| Path | What it does |
| --- | --- |
| `Scripts/main.lua` | Entry point: connects the parts below |
| `Scripts/renamed.lua` | Keeps the mod from running twice while a copy under its earlier name is still turned on |
| `Scripts/exchange.lua` | Finds the open exchange screen and adds the button |
| `Scripts/window.lua`, `Scripts/ui.lua`, `Scripts/fonts.lua` | The notepad window in the game's style |
| `Scripts/notes.lua` | Unsaved changes, and combining edits |
| `Scripts/client.lua`, `Scripts/protocol.lua` | The player's side of the connection |
| `Scripts/server.lua`, `Scripts/store.lua` | The server's side, and the list files |
| `Scripts/keep.lua` | Keeps the list files outside the mod's folder |
| `Scripts/chat.lua` | The `!todo` chat command, on the server |
| `Scripts/tracker.lua` | Finds game objects without repeated scans |
| `tests/` | Tests against a stand-in for the game: `pip install lupa`, then `python tests/run.py` |
| `docs/` | Interactive simulation of the list and the chat command, see [docs/README.md](docs/README.md) |

Tested with Icarus 3.1.1 and UE4SS v4.0.0 on a PC that is its own server: the button, the window, typing, saving, reading the list again after a restart, and `!todo`. A dedicated server, two players editing at once, `!todo` from a player without the mod, and lists longer than 10 lines in the chat have only been tested against a stand-in for the game.

## How does this mod control performance impact and lag?

Icarus can lag on its own, so this mod is built to stay out of the way:

- **Almost no network traffic.** Your game asks for the list when you open the exchange, and then every 1.5 seconds while the list is open. Each message is about 2 KB at most. With the exchange closed, it sends nothing, except to finish a save.
- **The server only answers.** It does nothing until a player asks, and writes the file only when the list changes. The lists stay in memory in between. It looks at each chat message only to see whether it is `!todo`.
- **No full-object scans during play.** Scanning every object in the game is what usually causes hitches in UE4SS mods. This mod does one scan per map load to find existing exchange screens. After that the game tells it when a new one is created. It also looks through the game's text labels once, the first time it needs the game's fonts.
- **Light per-frame work.** While the exchange is closed, each frame only checks whether its screen has opened.
- **No changes to the game world.** The mod never changes game state or save data.
- **Easy to turn off.** Delete `enabled.txt` from the mod folder and restart. The lists stay where they are.

## License

Apache License 2.0, see [LICENSE](LICENSE).
