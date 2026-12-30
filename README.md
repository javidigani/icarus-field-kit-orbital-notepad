# Icarus Orbital Notepad

An in-game to-do list and shared task list mod for the Steam game **Icarus**, built as a [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) Lua mod.

**For players who love Icarus but can't play it every day.** These mods don't play the game for you. They get you back into it faster. This one helps you **pick up where you left off**: write down what you were doing, and read it when you come back.

- Shows your open tasks on the screen while you play, until they are ticked. The F2 menu hides them.
- Has tasks just for you, and tasks for everyone on the server. Any player can tick a task for everyone, and then it is done for all players.
- Adds a **TO-DO LIST** button to the Orbital Exchange screen, beside REQUEST EQUIPMENT. That is where you add and tick tasks.
- Keeps separate lists for each prospect. Every Orbital Exchange in the prospect opens the same ones.
- Shows the open tasks for everyone in the chat to anyone who types `!todo`, even without the mod on their PC.
- Goes on the PC of each player who wants to use the list, and on the **server** for the tasks for everyone. On a server without the mod, your own tasks still work.

It does not change any game file or save data. The tasks are kept in small text files, yours on your PC and the ones for everyone on the server.

Part of the **Icarus Vanilla+** package: the [Icarus Vanilla+ Mod Manager](https://github.com/javidigani/icarus-vanilla-plus-mod-manager) installs these mods, keeps them up to date and turns each one on or off.

## Install with the mod manager (easiest)

The mod manager is the easiest way to install the Vanilla+ mods and turn them on or off. It is a small Windows app, and it can install UE4SS for you too.

1. Download [IcarusVanillaPlus-Setup.exe](https://github.com/javidigani/icarus-vanilla-plus-mod-manager/releases/latest/download/IcarusVanillaPlus-Setup.exe) and run it. Windows may warn about an unknown publisher, because the app isn't signed. To run it anyway, choose **More info**, then **Run anyway**.
2. Open **Icarus Vanilla+ Mod Manager** from the Start menu.
3. Confirm the Icarus folder it finds, or choose the folder yourself.
4. Close Icarus. If the manager offers to install UE4SS, do that first. Then turn on **Orbital Notepad** with its switch. The first time, that also installs it.

If you'd rather not install the manager, its [releases page](https://github.com/javidigani/icarus-vanilla-plus-mod-manager/releases/latest) also has a zip with the same app. Extract it into a folder of its own and open `Icarus Vanilla+ Mod Manager.exe`.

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
   the players' tasks.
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
   After you add a task and leave the exchange, it shows at the right edge of the screen.

### Updating

The mod manager updates the mod for you. If you installed it without the manager:

Close Icarus and replace the mod's folder with the new one. The tasks and settings are kept beside it, in the `IcarusVanillaPlus_OrbitalNotepad_*.txt` files in `ue4ss\Mods`. On a dedicated server, stop the server and do the same there.

The first versions had one text box instead of tasks. Each line of that text becomes a task for everyone. Update the server and all players together.

Earlier versions kept the lists in the mod's folder. If the old folder still has `list_*.txt` files, copy the new folder over the old one instead of deleting it first. Each list is moved out the first time it is opened.

The folder was called `IcarusOrbitalNotepad` before. If you have that one, close Icarus, rename it to `IcarusVanillaPlus_OrbitalNotepad`, and copy the new folder over it. If `ue4ss\Mods\mods.txt` has a line for `IcarusOrbitalNotepad`, delete that line. Files in `ue4ss\Mods` that start with `IcarusOrbitalNotepad_` are renamed by the mod. If both folders are there and turned on, only the old one runs.

### Dedicated server

If you play alone or host from your own game, your PC is the server and you can skip this part.

1. Stop the dedicated server (Windows).
2. Follow steps 1 to 3 above, but use the server's `Icarus\Binaries\Win64` folder. It holds `IcarusServer-Win64-Shipping.exe`.
3. In `ue4ss\UE4SS-settings.ini`, set `GuiConsoleEnabled = 0` and `GuiConsoleVisible = 0`.
4. Start the server. Once a prospect is loaded, `ue4ss\UE4SS.log` shows `[IcarusVanillaPlus_OrbitalNotepad] ready to keep lists`.

A rented server works only if the host lets you upload `.dll` files.

## Controls

| Control | Action |
| --- | --- |
| **F2** | Open or close the menu: **To-do list** hides or shows the tasks on the screen |
| **TO-DO LIST** on the Orbital Exchange | Open the list |
| Type a task, then Enter or **ADD FOR ME** | Add a task that only you see |
| Type a task, then **ADD FOR EVERYONE** | Add a task that all players see |
| Click a task | Tick it, or untick it |
| **REMOVE TICKED** | Remove the ticked tasks from both lists |
| **CLOSE** or Esc | Close the list. Every change is already saved |
| `!todo` in the chat | Show the open tasks for everyone in the chat. Longer lists are shown 10 tasks at a time: `!todo 2` shows the next ones |

### The menu

With several Vanilla+ mods, F2 opens one round menu for all of them. Move the mouse to **To-do list** and click. The middle of the menu says what a click does. F2 or Esc closes it without a choice. If this is the only one with something to show, F2 shows and hides it directly, without the menu.

The key is the same for all Vanilla+ mods. To use another one, change `KEY` in `ue4ss\Mods\IcarusVanillaPlus_menu.txt` and restart the game. The file appears after the first start. Pick a key the game doesn't use: F3, for example, is its Take Screenshot key.

### On the screen

Open tasks show at the right edge, just under the weather and region, yours first and then the ones for everyone. A ticked task leaves the screen at once, for all players if it was for everyone. The tasks are hidden in menus, and when there are none left.

If there are more than 8 open tasks, the rest is counted as "+2 more". The Network Graph and Upkeep Board mods use the same side of the screen, so their panels can overlap the tasks while they are open.

### Settings

They are in `ue4ss\Mods\IcarusVanillaPlus_OrbitalNotepad_settings.txt`, which is made the first time the game starts with the mod. Restart the game after a change.

| Setting | Default | What it does |
| --- | --- | --- |
| `HUD` | `true` | `false` keeps the tasks off the screen. The list on the exchange still works |
| `MAX_ROWS` | `8` | Most tasks shown on the screen at once |
| `LEFT` | `false` | `true` shows the tasks at the left edge |
| `TOP` | `24` | How far down the tasks start, in percent of the screen's height |

### The chat command

`!todo` works for every player on a server with the mod, also from places far from an exchange. Only the player who types it gets the answer. A player's own tasks are never shown in the chat. The chat can only read the list, not change it.

### How saving works

Every change is saved right away. If two players change the tasks for everyone at the same moment, the mod combines both changes.

A task holds up to 120 characters and a list up to 2,000, fewer with accented letters or symbols.

## Where the tasks are kept

In text files in `...\ue4ss\Mods`, one for each prospect. They are not part of the Icarus save, so back them up and move them along with your saves.

- Tasks for everyone: on the server, in `IcarusVanillaPlus_OrbitalNotepad_list_<prospect>.txt`
- Your own tasks: on your PC, in `IcarusVanillaPlus_OrbitalNotepad_my_list_<prospect>.txt`

## Uninstall

Delete the `IcarusVanillaPlus_OrbitalNotepad` folder. The tasks and settings stay in the `IcarusVanillaPlus_OrbitalNotepad_*.txt` files beside it. Delete those too if you don't need them. If you remove all Vanilla+ mods, delete `IcarusVanillaPlus_menu.txt` there too. To remove UE4SS entirely, delete `dwmapi.dll` and the `ue4ss` folder from `Win64`.

## Troubleshooting

Look in `...\Win64\ue4ss\UE4SS.log` for lines starting with `[IcarusVanillaPlus_OrbitalNotepad]`.

| Line or message | What it means |
| --- | --- |
| `loaded` | The mod started |
| `ready to keep lists` | This PC or server can keep lists |
| `ready for !todo in chat` | This PC or server can answer `!todo` |
| `first answer from the server` | The connection to the server's copy of the mod works |
| `tasks shown on the screen` | The tasks were put on the screen for the first time in this prospect |
| `the list file is damaged, not touching it` | The first line of that list file is not `version` and a number. Fix the file, or move it away to start an empty list |
| The window says that the server doesn't have the mod | Install it there and check the server's own `UE4SS.log` |

## Files

| Path | What it does |
| --- | --- |
| `Scripts/main.lua` | Entry point: connects the parts below |
| `Scripts/renamed.lua` | Keeps the mod from running twice while a copy under its earlier name is still turned on |
| `Scripts/bar.lua` | Tells the optional Icarus Vanilla+ icon bar that this mod is running |
| `Scripts/menu.lua`, `Scripts/wheel.lua` | The menu, the same in every Vanilla+ mod that has something to show |
| `menu/` | The pictures of the menu |
| `IcarusVanillaPlus_menu.txt` | In `ue4ss\Mods`: the key that opens the menu |
| `Scripts/exchange.lua` | Finds the open exchange screen and adds the button |
| `Scripts/window.lua` | The window with the list |
| `Scripts/hud.lua` | The open tasks on the screen |
| `Scripts/ui.lua`, `Scripts/fonts.lua` | Panels and buttons in the game's style |
| `Scripts/notes.lua` | Changes that are not saved yet, and combining them |
| `Scripts/tasks.lua` | Adding, ticking and removing tasks |
| `Scripts/options.lua` | Reads the settings |
| `Scripts/client.lua`, `Scripts/protocol.lua` | The player's side of the connection |
| `Scripts/server.lua`, `Scripts/store.lua` | The server's side, and the list files |
| `Scripts/keep.lua` | Keeps the task files outside the mod's folder |
| `Scripts/chat.lua` | The `!todo` chat command, on the server |
| `Scripts/tracker.lua` | Finds game objects without repeated scans |
| `tests/` | Tests against a stand-in for the game: `pip install lupa`, then `python tests/run.py`, and `python tests/run_menu.py` for the menu |
| `docs/` | Interactive simulation of the list and the chat command, see [docs/README.md](docs/README.md) |
| `.github/` | Publishes a release with the mod's zip, started by hand from the Actions tab |

Tested with Icarus 3.1.1 and UE4SS v4.0.0 on a PC that is its own server: the tasks on the screen, adding a task for yourself, ticking and removing tasks for everyone, reading the lists again after a restart, and `!todo` in an earlier version. A dedicated server, two players at once, a server without the mod, and lists too long for the screen or the chat have only been tested against a stand-in for the game. The menu was tested in single player.

## How does this mod control performance impact and lag?

Icarus can lag on its own, so this mod is built to stay out of the way:

- **Almost no network traffic.** Your game asks for the tasks when you enter a prospect, when you open the exchange, once a minute after that, and every 1.5 seconds while the list is open. Each message is about 2 KB at most. If the server doesn't have the mod, your game stops asking after 6 tries. Your own tasks are never sent.
- **The server only answers.** It does nothing until a player asks, and writes the file only when the list changes. It then sends the new list to the players with the mod. The lists stay in memory in between. It looks at each chat message only to see whether it is `!todo`.
- **No full-object scans during play.** Scanning every object in the game is what usually causes hitches in UE4SS mods. This mod does one scan per map load to find existing exchange screens. After that the game tells it when a new one is created. It also looks through the game's text labels once, the first time it needs the game's fonts.
- **Light per-frame work.** While the exchange is closed, each frame only checks whether its screen has opened. Five times a second the mod checks whether the tasks have changed, and redraws them only if they have.
- **No changes to the game world.** The mod never changes game state or save data.
- **The menu costs almost nothing while it is closed.** Each frame it only looks whether you pressed the key or chose something. Its pictures are loaded when you first open it in a world.
- **Easy to turn off.** Set `HUD = false` to keep the tasks off the screen, or delete `enabled.txt` from the mod folder to turn off the whole mod. Then restart. The tasks stay where they are.

## License

Apache License 2.0, see [LICENSE](LICENSE).
