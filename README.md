# Ultimate Records

A mod for [Dungeon Rampage Haxe](https://github.com/Tutez64/Dungeon-Rampage-Haxe): a board of your Ultimate Rampage floors, for every hero on every map.

<!-- drh:show -->
See at a glance how deep each of your heroes got on each Ultimate Rampage map, and what you still need this week. Handy to pick who plays which hero before a duo or trio run.

Open it from the **round chest button** under the options button, on the town's home screen and in dungeons, or with the **U** key. You can change the key under CONTROLS. In the game's MODS tab you choose where the button shows, in town, in dungeons, in both or nowhere, and the key works either way. When more than one mod has a button, they share one MODS button that lists them.

- **This week:** each hero's floor on each map, as the game's server counts it for the week. Colors and icons show the best goal reached, from the legendary chest to the last floor. Separate views show one goal at a time, with a green check where you got it.
- **Compare:** your week next to a friend's. Your friend presses COPY MINE and sends you the text, and you press PASTE FRIEND. Only text made by COPY MINE is taken, and anything else is refused. The mod itself sends nothing.
- **Best ever:** the deepest floor each hero reached on each map, from the runs you play with this mod, plus this week's. Floor 55, the last one, is in yellow.
- **Recent runs:** your runs of this week and last week, with the time, the weapons, pet and items you took, and the map's kill switches.

Click a hero or a map to show only that one, and hold **Ctrl** to choose more than one. Double click the board for full screen. **HELP** explains every tab. ORIGINAL shows each tab as the simple board it was before.
<!-- /drh:show -->

## Changelog

### 0.2.2

- The button is now in the game's own list of mod buttons. You choose where it shows, in town, in dungeons, in both or nowhere. This takes the place of the Dungeon button setting.
- The U key opens the board even when the button is hidden.
- PASTE FRIEND checks the text strictly. Text that is too long, damaged or made to do harm is refused.
- Your saved records are checked when they are read, and a copy of the last good file is kept. A damaged file is set aside and never written over.
- The title is in the middle of its banner.

### 0.2.1

- The maps' pictures now come from the game's own world map.
- Runs replayed with Dungeon Replay Cinema are no longer saved in Recent Runs.

### 0.2.0

- New COMPARE tab, with your week next to a friend's.
- This Week has colors and icons for each goal, a view for each goal, and counts per hero and map.
- Recent Runs keeps this week and last week, with the time, loadout and kill switches of each run.
- Heroes and maps can be chosen to show only those, with Ctrl for more than one.
- Pictures of the maps, a help page and a full screen size.
- Heroes not unlocked yet say so, with their price in the shop.
- ORIGINAL on every tab keeps the board as it was.
- After closing the board, keys work right away.
- Last week's runs are no longer lost when the game stops during a run.

### 0.1.6

- The button also shows in dungeons, with a setting to keep it in town only.
- The U key opens and closes the board, and Esc only closes the board.
- The town button no longer goes missing after going from home straight into a run.

## How it works

- **This week** reads the weekly scores the game's server already sends for the world map (`getIIAvatarScoreForNode`), so it includes runs played before the mod was installed.
- **Best ever** and **Recent runs** come from the floors the mod sees you enter in Ultimate Rampage. They are saved in the mod's data folder, the records in `records.json` and the runs in `runs.json`. The board's own choices are in `board.json`. Each file is read with a limit on its size and on every value in it. The one before it stays as `.bak`, and one that can not be read is set aside as `.bad`.
- **Compare** uses the clipboard only when you press COPY MINE or PASTE FRIEND.
- The board is the game's own town popup and buttons, with its fonts and icons, loaded from the game.
- Nothing runs between clicks. The board, its icons and the list of runs are let go when it closes.

It reaches the game's own classes (popups, account scores), so it is an `extends` mod: a DRH update may break it.

## Credits

Made by THEYAKUZI. RB7 helps to maintain it.
