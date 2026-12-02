# Sokoban (Godot 4.3+)

Classic Sokoban. No setup beyond opening the project.

## Run it
1. Open Godot 4.3 or newer -> **Import** -> select `project.godot`.
2. Let it import the assets (first open only), then press **F5**.

The title screen's **Admin Walkthrough** opens every world and level in a read-only review mode.
Choose a level to see its starting board and challenge notes, use the floor buttons to inspect
multi-floor levels, and choose **Play This Level** whenever you want to play that level instead.
Review navigation does not change player unlocks or saved progress.

## Controls
| Action | Keys |
|---|---|
| Move | Arrow keys / WASD |
| Undo | Z |
| Restart level (free) | R |
| Next level (on the clear screen) | Enter |

On touchscreens the on-screen arrows appear automatically
(or tick `Always Show Touch Controls` on the Game node to see them on desktop).

## Edit scripts in VS Code
1. Install the **godot-tools** extension (the project recommends it).
2. In Godot: *Editor -> Editor Settings -> Text Editor -> External*
   - Use External Editor: **on**
   - Exec Path: path to `code` (e.g. `code` on Linux/macOS, `C:\Users\<you>\AppData\Local\Programs\Microsoft VS Code\Code.exe` on Windows)
   - Exec Flags: `{project} --goto {file}:{line}:{col}`
3. Open this folder in VS Code. Scripts use tabs (see `.editorconfig`).

## Coins, hints and saving
- Restarts and undo are free.
- Clearing a level for the first time gives +5 coins.
- Spend 2 coins on a move suggestion with the **Hint** button.
- Best move counts, best times and best star ratings are saved for each level.
- Progress, coins, cleared levels and best scores are saved to `user://sokoban_save.cfg`.
- The Shop's coin packs are demo-only; no real money is charged.

### Real-money purchases
`scripts/payment_service.gd` is in **demo mode**: no money is charged. To sell coin packs for real,
implement `_start_platform_purchase()` with your platform's billing (Google Play Billing, Apple IAP,
Steam, or a payment provider via your own server), verify the purchase, then emit `purchase_succeeded`.
Never handle card or bank details inside the game.

## Layout
```
project.godot
scenes/   home  world_select  level_select  game  crate  player  completion_panel  shop_panel (.tscn)
scripts/  game.gd          main controller (input, drawing, floors, stars, hints)
          puzzle.gd        rules engine for one floor (all mechanics live here)
          intro_panel.gd   level and floor introduction screens
          world_visuals.gd per-world textures, tile set, particles, music
          world_select.gd, level_select.gd, home.gd
          game_state.gd (autoload)  saves lives, coins, stars, floor progress
          payment_service.gd (autoload), ui_theme.gd, crate.gd
levels/   levels.gd        10 worlds, 100 levels, 225 floors, intro texts
assets/   worlds/ (floor, wall, crate, target, background for each world)
          mech/   (cracked tiles, doors, lava, portals, stairs, colored crates, hero 2, chaser)
audio/    world_1 ... world_9 (.wav music loops) + the original track for World 1
```

## Worlds
| World | Levels | Main challenge |
|---|---|---|
| 1 Ancient Dungeon | 1-10 | Classic Sokoban |
| 2 Crumbling Ruins | 11-20 | Disappearing tiles (cracked tiles vanish after you step off) |
| 3 The Sealed Passage | 21-30 | One-way doors (arrow gates in corridors, loops and chambers) |
| 4 The Color Kingdom | 31-40 | Color-coded boxes in irregular rooms |
| 5 The Limitless Trial | 41-50 | Limited movements (moves-left counter) |
| 6 Lava Fortress | 51-60 | Lava destroys crates; many lava tiles and narrow safe paths |
| 7 The Dark Dimension | 61-70 | Small flickering lamp; crates outside it are ghosts; move limits from level 66 |
| 8 The Twin Chambers | 71-80 | Two heroes (Tab / Switch button) |
| 9 The Portal Dimension | 81-90 | Portals, then inverted controls, then both |
| 10 The Ultimate Dimension | 91-100 | Combinations and the chaser; level 100 combines two heroes, portals and the chaser |

Every world has its own floor, wall, crate and target art, background, particles, music loop and sound pitch.
Every level opens with an introduction screen (world, description, new challenge and how it works, a reminder
for known mechanics, what is harder this time, floor count, tip). Levels that become harder than the previous one
say what changed. Restarting a floor skips the intro.

## Floors (levels 30 and up)
- Levels 1-29 are single floor. From level 30 some levels have several floors: 2 floors (30-40), 2-3 (41-60), 3-4 (61-90), 4-5 (91-100).
- Solve a floor to open the stairs, then walk onto them. The floor counter is shown (Floor 2 / 3). A floor that brings something new shows a short floor intro.
- Progress is saved after every floor; leaving and coming back resumes at the last completed floor.
- Stars are awarded after the last floor, using the combined moves and time of all floors.
- **Restart floor (R)** restarts only the current floor. **Restart level** (multi-floor levels) starts again from floor 1 and resets that level's accumulated moves and time.

## Mechanics (rules in scripts/puzzle.gd)
- **Cracked tile (~):** collapses when you step off it. Crates can rest on it.
- **One-way door (^ v < >):** you and crates can only enter and leave it in the arrow's direction.
- **Colored crates / targets:** a crate only counts on a target of the same color.
- **Move limit:** every step and push counts; at zero the floor must be restarted.
- **Lava:** blocks you, destroys crates. Levels keep enough crates (some have a spare).
- **Dark floors:** a lamp follows you. Crates far from the lamp are faded; targets always stay visible.
- **Two heroes:** Tab switches the active hero (free). They block each other and both can push.
- **Portals (1 2 3):** step in to appear at the twin; crates teleport too when the twin is free.
- **Inverted tile (I):** while you stand on it up/down and left/right are swapped. Only direction input is affected, never menu buttons, Undo or Restart.
- **Chaser (E):** moves one step toward the nearest hero after every second move. It cannot walk through crates, walls or lava.
- Undo (Z) and Restart work with every mechanic. If a floor is lost (caught, out of moves, not enough crates) a panel offers Undo and Restart.

## Stars and level unlocking
- Each level gives 1 to 3 stars. Both standards met = 3 stars, one met = 2 stars, neither = 1 star. The timer starts on your first move.
- Only the best rating of each level is kept: a worse replay never lowers it.
- Inside a world, clearing a level unlocks the next one.
- **World gate:** the next world unlocks only when every level of the current world has 3 stars. Replay your 1- and 2-star levels (any unlocked level can be replayed) until the whole world is perfect.
- The first time a world becomes perfect, a World Complete screen shows the stars and a **Continue to World N** button.
- Ordinary level completions show a small result bar under the board (stars, moves, Replay, Next) instead of a pop-up.
- The world introduction pop-up appears once, on the first level of a world the first time you enter it. Floor changes inside a level only show a short message.
- Stars, best moves/times, unlocks, shown world intros and floor progress are saved in `user://sokoban_save.cfg`.
- Star standards live in `levels/levels.gd` (`moves` and `time` per level).

## Settings and sound
Settings (home screen, or Menu > Settings while playing) has Master, Music and Sound effects sliders (0-100 %), Mute and Fullscreen.
Volumes are saved in `user://gridlock_settings.cfg` (autoload `scripts/audio_settings.gd`). Music plays on the `Music` bus, effects on `SFX`.

## Hints
A hint costs 2 coins and tells you the next move of a verified shortest solution. If you have left that route it says how many moves to undo.

## Board size
The board is the biggest element: it scales to fill the free play area (up to 2.6x) and is re-fitted when the window changes. On narrow screens the side panels move above the board.

## Adding or editing levels
Use the symbols in the header of `levels/levels.gd`. Each floor needs a map, a `par` and (optionally) a `sol` string
for hints (u d l r for hero 1, U D L R for hero 2), plus optional `limit` and `dark`. Every level shipped here was
solved by a search program before it was accepted, so keep a floor solvable when you edit it.

## Notes
- The TileSet for `Terrain` and `Targets` is built in code (`_build_tileset()` in `game.gd`) from the PNGs in `assets/`, so swapping art is just replacing the 64x64 PNGs.
- `scenes/game.tscn` instances the standalone `completion_panel.tscn` and `shop_panel.tscn` scenes, and shows editor previews of Level 1 and both panels. Edit level maps in `levels/levels.gd`; at runtime the game loads maps from that file, the shop starts closed, and the completion panel appears only after winning.
- Input actions (`move_up`, `undo`, ...) are registered in code; you can also define them in Project Settings -> Input Map and the script will use yours.
- Floor tiles are only drawn inside the walls (flood fill from the player).
