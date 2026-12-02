# Gridlock changelog

## V3_10 (on top of V3_9) — swapped World 2 and World 3

Swapped Sealed Passage and Color Kingdom: Color Kingdom (grab/pull, colored crates) is now World 2 (levels
11-20), and Sealed Passage (one-way doors) is now World 3 (levels 21-30), since Color Kingdom was playing easier
than its old World 3 slot. Only those two worlds moved — same levels, same floors, same content, just swapped
positions. That meant swapping together, as one unit: the level data for both worlds, their tile art, their music
track, their SFX pitch, and their particle-effect color, all of which are looked up by world number. Difficulty
labels stayed put per slot ("Easy to Medium" at World 2, "Medium" at World 3), since the point was to fix which
content sits at which difficulty position, not to relabel anything.

This project had moved on since my last pass here (a different scene transition, a reworked World 7, and an
unrelated world-completion change) — I worked from this file's actual current content rather than my own memory
of it, and confirmed neither of those other changes reference World 2 or World 3 by number anywhere in game text,
so the swap doesn't leave anything stale. Verified level numbering, world ranges, and every floor's crate/target
counts are still internally consistent after the move; this was a data move only, so there was no new puzzle
content to re-solve.

Same caveat as always: this reshuffles level numbers again, so save data from before this swap will point at
different content than it did before.

---

## V3_9 (on top of V3_8) — transitions and World 7 challenge redesign

### Testing status (read this first)
No Godot editor was available, so **nothing was run in Godot**. All 33 floors in World 7 were checked with a
movement simulator for the stored routes, including two heroes, one-way gates and crumbling tiles.

### What changed
`SceneTransition` (`scripts/scene_transition.gd`) now uses a smooth fade to deep green with an orange sweep,
replacing the old tile wipe. The title screen also fades in with a staggered logo and rising menu.

The game's Home action uses the same scene transition. The home-screen Quit button exits immediately.

World 7 (The Twin Chambers) now combines its two-hero puzzles with one-way doors from World 2. Gates build up
across the 10 levels, and the terrain was tightened across the 33 floors. The final Temple of Two floor also
received a corrected 22-move solution.

### World completion and replay progression
Level replays preserve each level's highest star rating, and only newly earned best stars increase the total.
Reaching the existing full-world star requirement now shows the animated completion panel even when the final
star is earned by replaying an earlier level. Continue opens World Select on the newly unlocked world; unlock
rules and star requirements remain unchanged.

### Not done / caveats
- Please playtest the new gates and layouts in Godot; the simulator verifies the stored routes but does not replace
  an in-engine visual/gameplay pass.
- The world completion flow and its scene layout could not be run in Godot because the editor is unavailable here.

---

## V3_8 (on top of V3_7) — world rearrangement, difficulty rebalance, visual pass

### Testing status (read this first)
No Godot editor was available, so **nothing was run in Godot**. Every new or edited floor (Crown Jewel floor 2,
Temple of Two floor 5, Last Footing floors 1-2, The Collapse floors 1-2) was solved end-to-end by a Python
reimplementation of `puzzle.gd`'s rules (push, pull, crumble, colored crates, two heroes, exits) that I wrote and
validated against three known-good existing levels (including a colored-crate level and a two-hero level) before
trusting it. All other 94 untouched levels were left exactly as they were in V3_7, just renumbered.

### World rearrangement
Worlds reordered per spec: 1,3,4,5,6,7,8,2,9,10 (old numbering) now play as 1-10. This moved more than level
order — tile art, music track, and SFX pitch are all looked up by world index, so those were physically renamed to
follow their world to its new slot (verified by checksum against the originals). Difficulty labels were
recalculated as a clean 10-step ladder (Easy -> Easy to Medium -> ... -> Expert) so the label always matches
actual position, and the World/Level Select difficulty badge color (previously keyword-matched on "Hard" /
"Medium", which left "Expert" showing the Easy/green color) now follows the same 10-step gradient instead.

### New mechanics
- **Grab and Pull** (World 3, Color Kingdom): new `Puzzle.try_pull()` lets the player pull a crate from behind
  instead of pushing one in front, toggled with a Grab button / G key. Hint notation extended (n/s/e/w for pulls)
  so hints still work on pull levels. Applied to The Crown Jewel's final floor (redesigned around a crate that
  can only be freed by pulling it out of a dead end) — confirmed solvable with pulling, and confirmed *unsolvable*
  push-only, so the mechanic is load-bearing, not cosmetic.
- **One-way crossing** (World 7, Twin Chambers): reuses the existing crumbling-tile mechanic as a twist on the
  two-hero puzzles. Added as a new final floor on Temple of Two (a one-time footbridge). Perfect Pair was
  evaluated but its existing floors all need more crossings than a single crumbling tile allows without becoming
  unsolvable, so it was left unchanged rather than forced.

### Additional floors
World 8 (Crumbling Ruins, moved from position 2 to the harder position 8) gained a second floor on its two
hardest levels, Last Footing and The Collapse, each denser with cracked tiles than the floor before it.

### Tile art
New themed floor/wall/target/crate art for Color Kingdom (faceted crystal), Limitless Trial (glowing circuit/rune),
and Portal Dimension (warped-space energy rings) — same icon language as every other world (ring = target, X =
needs a crate, check = done), just redrawn and more detailed. Not checked for seamless tiling at scale; worth a
visual pass in-editor.

### UI
Home screen buttons now scale up and brighten on hover and dip on press (tweened, not a hard swap).

### Not done / caveats
- Perfect Pair (World 7) was left without the one-way-crossing twist — see above.
- Existing save data will no longer line up: level numbers now point at different content than before. Recommend
  starting fresh (or clearing GameState's save) after this update.
- Nothing here was opened in the Godot editor; the usual "please playtest" caveat applies, doubly so for the two
  brand-new mechanics.

---

## V3_7 (on top of V3_5_1)

### Testing status (read this first)
No Godot editor was available, so **nothing was run in Godot**. Machine-checked: all 225 floors (all 100 levels) replay
their stored `sol` to a completed floor under a Python copy of `puzzle.gd`; the solvers matched the stored shortest solutions of
the original floors they were tested on. Not checked: the GDScript/scene edits below (tiny, but unrun), and how the new levels *feel*.

### Bug fixes
- **Missing G on the title:** in `home.tscn` the G letter loaded a cached file under `.godot/imported/`, which does not exist after a
  fresh import. It now uses the real `gridlock_title.png` like the other letters.
- **Undo as a move (non-QWERTY keyboards):** Z/R/E/Tab fell back to their physical key position, so on AZERTY the Undo key (Z) moved the
  hero up. Fixed in `game.gd`. The Undo logic itself already restores moves, pushes, crates and hero from a snapshot; I found no other cause.

### Levels changed (everything else identical to V3_5_1; World 2 = levels 11-20 is byte-identical to the original)
- World 1: levels 4, 5, 6, 9, 10 are new, harder boards (par 22, 27, 31, 44, 47). Levels 1-3, 7, 8 unchanged. Level 7 (par 28) now sits just below level 6 (31).
- World 3: levels 23 and 24 replaced; removing their arrows makes the shortest solution 15 and 13 moves longer, so the arrows are needed.
- World 5: floors unchanged; move limits on levels 41-48 and 50 tightened (spare moves 4-10 above the shortest solution).
  This project has no "upper section" in World 5, so nothing was changed for that.
- World 8: levels 72-80 rebuilt. In all 29 new floors the second hero is required (before: 8 of 32). Pars 18-28 per floor.
- Star standards for changed levels: moves = 1.27 x par + 1, time from a formula (untested by human play).

### Not done
- Worlds 4, 6, 7 were not changed in this version. World 8 floors are generated, not hand-tuned. Please playtest and report levels that feel off.
- Old saved star ratings on changed levels are kept.

---

Built on top of your V3_5_1 (warehouse background on home / world select / level select is kept exactly as you made it).
Only these files differ from V3_5_1: game.gd, game_state.gd, home.gd, ui_theme.gd, level_select.gd and world_select.gd (text only),
home.tscn (how-to text only), project.godot (AudioSettings autoload), levels.gd (levels 21-40, 51-70), README.md,
plus new audio_settings.gd and settings_popup.gd.

## IMPORTANT: testing status
No Godot editor was available while this was made. The GDScript was proofread but **has never been run**.
What WAS machine-checked: every new/changed floor in levels 21-40 and 51-70 (75 floors) was solved by a
search program that mirrors `puzzle.gd`, and its stored `sol` string replays to a completed floor.
The Python/C++ solver was first validated against the 43 original floors of worlds 3, 4 and 6 (same `par` on all).
Please open the project in Godot 4.3+ and play through; report any parse error and it can be fixed quickly.

## Progression
- World gate: the next world unlocks only when every level of the current world has 3 stars (`game_state.gd`).
- Best star rating is kept; a worse replay never lowers it. Any unlocked level can be replayed.
- World intro pop-up: only on the first level of a world, once (saved in `seen_world_intros`; old saves are migrated).
- Ordinary level completion: no pop-up. A small result bar under the board (stars, Replay, Next >). Enter = Next.
- World Complete screen: only the first time a world becomes all 3-star: total stars, Continue to World N, World Select.
- Floor changes inside a level: a short message instead of a pop-up.
- Level select / world select / how-to texts updated to the new rule.

## Settings
- Master, Music and Sound effects sliders (0-100 %, live percentage), Mute, Fullscreen.
- Applied immediately, saved in `user://gridlock_settings.cfg`, restored at start. Reachable from Home and Menu > Settings.
- `AudioSettings` autoload; music plays on bus `Music`, effects on bus `SFX`.

## UI
- New header: dark green rounded bar with accent border, GRIDLOCK title, "WORLD n - LEVEL n", undo and menu icons.
- Left card: world, level name, floor, collapsible STARS & GOALS, OVERALL PROGRESS (stars of the current world).
- Right card: Shop, coins, MOVES / TIME / PUSHES / CRATES grid, moves left, Restart, Hint, Switch, Restart level.
- Messages appear in a strip under the board.

## Levels (only 21-40 and 51-70 changed; all other levels are identical to the original)
- World 3 (21-30): arrow gates placed in corridors and open rooms; each kept only if solutions really cross arrows
  and the level is clearly harder than the same map without arrows. Shapes: twin rooms, three chambers, loops, pillar hall, comb, zigzag.
- World 4 (31-40): non-rectangular rooms (cross, L, triangle, hourglass, diamond, castle, H, chevron, T, ring) with 2-4 colours.
- World 6 (51-60): 6-18 lava tiles per floor, irregular shapes, one spare crate; par rises from 28 to 130.
- World 7 (61-70): lamp radius 3.6-2.2 -> 2.5-1.5 tiles (smaller on each later floor), flicker, crates outside the light are ghosts,
  new corridor/maze floors for 66-70 and move limits from level 66.
- Par, 3-star moves and time standards were recomputed for changed levels (moves = 1.27 x par + 1).
- Pars rise within each world, so levels within worlds 3, 4 and 6 are ordered by difficulty; names and floors stay consistent per level.

## Known limits
- Some generated World 4 floors are easy (levels with a ratio near 1.0 for colour dependence); World 6 floors were picked by solver
  difficulty, not hand-tuned. Please play-test and tell me which levels feel off.
- Old saved best-star data is kept even for changed levels.
