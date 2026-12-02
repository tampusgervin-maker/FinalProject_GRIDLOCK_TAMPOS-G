extends RefCounted
## Gridlock level data: 10 worlds, 100 levels. Every floor was checked with a solver.
##
## Map symbols:
##   #  wall            (space) floor        .  target        $  crate        @  player
##   *  crate on target  +  player on target  &  second hero   E  chaser
##   ~  cracked tile (collapses after you leave it)
##   ^ v < >  one-way door (can only be entered and left in that direction)
##   L  lava (destroys crates, blocks you)      1 2 3  portal pairs
##   I  inverted-control tile                   X  stairs to the next floor (opens when the floor is solved)
##   r g b y  colored crates       R G B Y  colored targets
##
## Per level: name, world, par (sum of the floors' shortest solutions), moves + time (the 3-star
## standards, edit freely), map (first floor), floors, intro. Per floor: map, par, sol (one shortest
## solution, used by hints), optional limit (move limit) and dark (lamp radius in tiles).

const WORLDS := [
{
		"name": "Ancient Dungeon",
		"first": 1,
		"last": 10,
		"difficulty": "Easy",
		"challenge": "Classic Sokoban",
		"accent": Color("f09a3c"),
		"theme": "An ancient underground dungeon with stone walls, wooden crates and flickering torches.",
		"welcome": "Welcome to the Ancient Dungeon. Torches burn along stone walls, and wooden crates wait to be pushed onto their targets."
	},
{
		"name": "The Color Kingdom",
		"first": 11,
		"last": 20,
		"difficulty": "Easy to Medium",
		"challenge": "Color-Coded Boxes",
		"accent": Color("ff78c8"),
		"show_challenge_popups": false,
		"theme": "A magical kingdom of colorful crystals, glowing platforms and enchanted chambers.",
		"welcome": "Crystals glow in every color of the rainbow. Each crate belongs on the target that shares its color."
	},
{
		"name": "The Sealed Passage",
		"first": 21,
		"last": 30,
		"difficulty": "Medium",
		"challenge": "One-Way Doors",
		"accent": Color("ebb446"),
		"theme": "An ancient fortress filled with directional doors, locked passages and mysterious chambers.",
		"welcome": "Steel plates and iron doors line the fortress. Every door only opens in one direction."
	},
{
		"name": "The Limitless Trial",
		"first": 31,
		"last": 40,
		"difficulty": "Medium to Hard",
		"challenge": "Limited Movements",
		"accent": Color("50e6d2"),
		"theme": "A mysterious trial chamber where every movement counts.",
		"welcome": "Glowing runes cover the trial chamber. Here you can only take a limited number of moves."
	},
{
		"name": "Lava Fortress",
		"first": 41,
		"last": 50,
		"difficulty": "Hard",
		"challenge": "Lava and Destruction Tiles",
		"accent": Color("ff6e1e"),
		"theme": "A dangerous fortress surrounded by lava, burning platforms and volcanic chambers.",
		"welcome": "Rivers of lava cut through the obsidian fortress. Anything pushed into the lava is destroyed."
	},
{
		"name": "The Dark Dimension",
		"first": 51,
		"last": 60,
		"difficulty": "Hard to Very Hard",
		"challenge": "Moving Lamp and Limited Vision",
		"accent": Color("aa78ff"),
		"theme": "A dark underground dimension that you explore with a lamp.",
		"welcome": "Darkness covers this dimension. Your lamp lights only the tiles around you."
	},
{
		"name": "The Twin Chambers",
		"first": 61,
		"last": 70,
		"difficulty": "Very Hard",
		"challenge": "Double Character + One-Way Doors",
		"accent": Color("e6aa28"),
		"theme": "A mysterious temple of twin heroes, one-way gates and narrow, interlocking passages.",
		"welcome": "Golden light fills the temple of twins. Two heroes must cooperate through one-way gates that neither hero nor crate can cross backwards."
	},
{
		"name": "Crumbling Ruins",
		"first": 71,
		"last": 80,
		"difficulty": "Very Hard to Extremely Hard",
		"challenge": "Disappearing Tiles",
		"accent": Color("a0c060"),
		"theme": "An abandoned ruin where the floor is unstable and ancient pathways collapse.",
		"welcome": "The sandstone ruins are falling apart. Some floor tiles will disappear once you have stepped on them."
	},
{
		"name": "The Portal Dimension",
		"first": 81,
		"last": 90,
		"difficulty": "Extremely Hard",
		"challenge": "Portals and Inverted Controls",
		"accent": Color("5af0ff"),
		"theme": "A strange dimension of magical portals, distorted spaces and unstable reality.",
		"welcome": "Reality bends in the portal dimension. Gateways link distant places and some tiles flip your controls."
	},
{
		"name": "The Ultimate Dimension",
		"first": 91,
		"last": 100,
		"difficulty": "Expert",
		"challenge": "Ultimate Combination",
		"accent": Color("ffc846"),
		"theme": "The final dimension, where every earlier challenge returns and a deadly chaser joins the hunt.",
		"welcome": "This is the final dimension. Every challenge you have met comes back, and something is chasing you."
	}
]

const TAGS := {
	"classic": {"title": "Classic Sokoban", "tile": "target", "how": "Push every crate onto a target. You can push one crate at a time and you cannot pull.", "short": "Push every crate onto a target."},
	"crumble": {"title": "Disappearing Tiles", "tile": "crumble", "how": "Cracked tiles disappear after you step off them. Crates can rest on them, but once you walk over one and leave, it is gone for good.", "short": "Cracked tiles vanish once you step off them."},
	"doors": {"title": "One-Way Doors", "tile": "door_right", "how": "Door tiles show an arrow. You and the crates can only pass through in the direction of the arrow: no entering from the side and no going back.", "short": "Doors only allow movement in the arrow's direction."},
	"colors": {"title": "Color-Coded Boxes", "tile": "crate_r", "how": "Each colored crate must end on the target ring of the same color. A crate on the wrong color does not count.", "short": "Each crate must reach the target of its own color."},
	"grab": {"title": "Grab and Pull", "tile": "crate_r", "how": "Press the Grab button (or G) to toggle Grab mode. While it is on, your next move pulls the crate directly behind you instead of pushing one in front of you. Toggle it off to push normally again.", "short": "Toggle Grab to pull a crate instead of pushing one."},
	"limit": {"title": "Limited Movements", "tile": "exit_open", "how": "Every step counts, and pushing counts as one step too. The counter shows how many moves are left. If it reaches zero before you finish the floor, restart the floor.", "short": "You have a limited number of moves on each floor."},
	"lava": {"title": "Lava Tiles", "tile": "lava", "how": "Crates pushed into lava are destroyed, and you cannot walk on lava yourself. Make sure enough crates survive to fill every target.", "short": "Crates that touch lava are destroyed."},
	"dark": {"title": "Limited Vision", "tile": "player", "how": "Your lamp follows you and only lights the area around you. Far crates look faded and the walls are hidden, but targets always stay visible.", "short": "Your lamp only lights the area around you."},
	"two": {"title": "Double Character", "tile": "player2", "how": "You control two heroes. Press Tab or the Switch button to change the active hero. Switching is free, both can push crates, and they cannot walk through each other.", "short": "Press Tab to switch between your two heroes."},
	"portal": {"title": "Portals", "tile": "portal_1", "how": "Walk into a portal to appear at its twin with the same color. Pushed crates are teleported too. A portal only works while its twin tile is free.", "short": "Portals link to their twin of the same color."},
	"invert": {"title": "Inverted Controls", "tile": "invert", "how": "Purple arrow tiles reverse your direction keys while you stand on them: up becomes down and left becomes right. A warning appears, and menu buttons are never inverted.", "short": "Purple tiles reverse your direction controls."},
	"chaser": {"title": "The Chaser", "tile": "enemy", "how": "The chaser follows you and moves one step after every second move you make. If it touches you, undo or restart the floor. Crates and walls block it.", "short": "The chaser moves toward you after your moves."}
}

const DATA := [
{
		"name": "First Steps",
		"world": 0,
		"par": 1,
		"moves": 3,
		"time": 30,
		"map": ["#########", "#       #", "#   .   #", "#   $   #", "#   @   #", "#       #", "#########"],
		"floors": [
			{"map": ["#########", "#       #", "#   .   #", "#   $   #", "#   @   #", "#       #", "#########"], "par": 1, "sol": "u"}
		],
		"intro": {"description": "Torches flicker along the entrance hall. One crate, one target and a short walk make this the perfect place to learn how pushing works.", "tip": "Walk behind the crate, then push it toward the glowing target.", "world_intro": true, "tags": ["classic"], "new_tags": ["classic"], "changes": []}
	},
{
		"name": "Twin Cargo",
		"world": 0,
		"par": 9,
		"moves": 12,
		"time": 50,
		"map": ["#########", "#       #", "# .   . #", "# $   $ #", "#   @   #", "#       #", "#########"],
		"floors": [
			{"map": ["#########", "#       #", "# .   . #", "# $   $ #", "#   @   #", "#       #", "#########"], "par": 9, "sol": "lludrrrru"}
		],
		"intro": {"description": "Two crates wait in the hall of pillars. Each needs its own target, so think about which one to push first.", "tip": "Solve one crate completely, then start on the next.", "world_intro": false, "tags": ["classic"], "new_tags": [], "changes": []}
	},
{
		"name": "Around the Corner",
		"world": 0,
		"par": 7,
		"moves": 9,
		"time": 40,
		"map": ["########", "#      #", "#    . #", "#      #", "#@$    #", "#      #", "########"],
		"floors": [
			{"map": ["########", "#      #", "#    . #", "#      #", "#@$    #", "#      #", "########"], "par": 7, "sol": "rrrdruu"}
		],
		"intro": {"description": "The corridor bends here. A crate can only be pushed, never pulled, so line up your pushes carefully.", "tip": "Think about which side of the crate you need to stand on before every push.", "world_intro": false, "tags": ["classic"], "new_tags": [], "changes": []}
	},
{
		"name": "Three's Company",
		"world": 0,
		"par": 22,
		"moves": 29,
		"time": 80,
		"map": ["###########", "#  . ######", "#.    #####", "#    $ ####", "# $$  @ ###", "#       .##", "###########"],
		"floors": [
			{"map": ["###########", "#  . ######", "#.    #####", "#    $ ####", "# $$  @ ###", "#       .##", "###########"], "par": 22, "sol": "ulllldluddrruuudddrrrr"}
		],
		"intro": {"description": "The guards left three crates behind. With more crates around, the order of your pushes starts to matter.", "tip": "Push the crate that is farthest from you first.", "world_intro": false, "tags": ["classic"], "new_tags": [], "changes": []}
	},
{
		"name": "Detour",
		"world": 0,
		"par": 27,
		"moves": 35,
		"time": 90,
		"map": ["###########", "#    #    #", "#. $ #    #", "#$        #", "#    #$   #", "# .  # @ .#", "###########"],
		"floors": [
			{"map": ["###########", "#    #    #", "#. $ #    #", "#$        #", "#    #$   #", "# .  # @ .#", "###########"], "par": 27, "sol": "lurulllululdddlurrrrrrrurdd"}
		],
		"intro": {"description": "A fallen pillar blocks the straight path. Find a way around it before you push.", "tip": "Look at the walls around a target: they tell you which direction to push from.", "world_intro": false, "tags": ["classic"], "new_tags": [], "changes": []}
	},
{
		"name": "Corner Trap",
		"world": 0,
		"par": 31,
		"moves": 40,
		"time": 100,
		"map": ["#########", "#  .. ###", "#     ###", "#@    ###", "#  $ $  #", "# .  $  #", "#########"],
		"floors": [
			{"map": ["#########", "#  .. ###", "#     ###", "#@    ###", "#  $ $  #", "# .  $  #", "#########"], "par": 31, "sol": "drrdrrurrdllluuurdlddrrulldluuu"}
		],
		"intro": {"description": "Corners are dangerous. A crate pushed into a corner can never be moved again.", "tip": "If a crate touches two walls in a corner it is stuck for good. Use Undo (Z) if that happens.", "world_intro": false, "tags": ["classic"], "new_tags": [], "changes": []}
	},
{
		"name": "Two Rooms",
		"world": 0,
		"par": 28,
		"moves": 35,
		"time": 80,
		"map": ["###########", "#    #    #", "# $  #  . #", "# @    $  #", "#    #  . #", "#    #    #", "###########"],
		"floors": [
			{"map": ["###########", "#    #    #", "# $  #  . #", "# @    $  #", "#    #  . #", "#    #    #", "###########"], "par": 28, "sol": "rrrrurdllluulldldrrrrrdrulur"}
		],
		"intro": {"description": "Two chambers share one puzzle. Moving between them may take a few extra steps.", "tip": "Leave a gap so you can walk back through the doorway.", "world_intro": false, "tags": ["classic"], "new_tags": [], "changes": []}
	},
{
		"name": "Lane Change",
		"world": 0,
		"par": 43,
		"moves": 54,
		"time": 110,
		"map": ["###########", "#    #    #", "# $  #  . #", "#  $   $ .#", "# @  #  . #", "#    #    #", "###########"],
		"floors": [
			{"map": ["###########", "#    #    #", "# $  #  . #", "#  $   $ .#", "# @  #  . #", "#    #    #", "###########"], "par": 43, "sol": "rrurrurdllldllurrrrdrulurdllluulldldrrrrrrr"}
		],
		"intro": {"description": "A narrow lane splits the room. Plan your route so crates do not block your own path.", "tip": "Count the steps before you commit: fewer moves means more stars.", "world_intro": false, "tags": ["classic"], "new_tags": [], "changes": []}
	},
{
		"name": "Crossroads",
		"world": 0,
		"par": 44,
		"moves": 57,
		"time": 135,
		"map": ["#########", "#    .  #", "# ## ## #", "# $  $ .#", "# ## ##@#", "# .   $ #", "#########"],
		"floors": [
			{"map": ["#########", "#    .  #", "# ## ## #", "# $  $ .#", "# ## ##@#", "# .   $ #", "#########"], "par": 44, "sol": "ullrrddllllruurrruullllllddrrrudllluurrrddrr"}
		],
		"intro": {"description": "Paths cross in the middle of the room. Leave yourself space to walk around each crate.", "tip": "Park a crate beside a wall if you need to walk past it.", "world_intro": false, "tags": ["classic"], "new_tags": [], "changes": []}
	},
{
		"name": "Final Shift",
		"world": 0,
		"par": 47,
		"moves": 61,
		"time": 140,
		"map": ["###########", "#.  ###   #", "#.  ###  .#", "# @$      #", "#  $### $ #", "#   ###   #", "###########"],
		"floors": [
			{"map": ["###########", "#.  ###   #", "#.  ###  .#", "# @$      #", "#  $### $ #", "#   ###   #", "###########"], "par": 47, "sol": "rrrrrurrdlllllllddrulluudrrrrrrdrdruullllllldlu"}
		],
		"intro": {"description": "The final chamber of the dungeon tests everything you have learned. Take your time before the first star gate.", "tip": "Plan the whole route, then push. Three stars need both few moves and a fast time.", "world_intro": false, "tags": ["classic"], "new_tags": [], "changes": []}
	},
{
		"name": "Painted Gate",
		"world": 1,
		"par": 25,
		"moves": 33,
		"time": 100,
		"map": ["  #####  ", "  #   #  ", "###   ###", "#       #", "#       #", "#G    r@#", "###  g###", "  #  R#  ", "  #####  "],
		"floors": [
			{"map": ["  #####  ", "  #   #  ", "###   ###", "#       #", "#       #", "#G    r@#", "###  g###", "  #  R#  ", "  #####  "], "par": 25, "sol": "lllddruurulllluldrdrrurdd"}
		],
		"intro": {"description": "Colored crates, an odd-shaped room. The cross-shaped hall leaves little room, so crates can block each other.", "tip": "Match the colors, but also think about which crate is in whose way.", "world_intro": true, "tags": ["colors"], "new_tags": ["colors"], "changes": []}
	},
{
		"name": "Crystal Garden",
		"world": 1,
		"par": 26,
		"moves": 32,
		"time": 110,
		"map": ["###########", "# r  g  b #", "# @       #", "#   # #   #", "#         #", "# R  G  B #", "#         #", "###########"],
		"floors": [
			{"map": ["###########", "# r  g  b #", "# @       #", "#   # #   #", "#         #", "# R  G  B #", "#         #", "###########"], "par": 26, "sol": "ssssrrruuuussssrrruuuussss"}
		],
		"intro": {"description": "Three crystals are sealed in upper alcoves, and stone blocks divide the paths below. Pull each crystal out and match it to the target beneath it.", "tip": "Toggle Grab (G) and pull each crate down from above. The wall gaps are narrow, so plan your route between alcoves.", "world_intro": false, "tags": ["colors", "grab"], "new_tags": ["grab"], "changes": ["Grab and Pull is needed to free the crystals from the upper alcoves."]}
	},
{
		"name": "Rainbow Steps",
		"world": 1,
		"par": 24,
		"moves": 28,
		"time": 100,
		"map": ["###########", "# r   #   #", "# @   # b #", "#     #   #", "# R g##   #", "#     # B #", "#   G     #", "###########"],
		"floors": [
			{"map": ["###########", "# r   #   #", "# @   # b #", "#     #   #", "# R g##   #", "#     # B #", "#   G     #", "###########"], "par": 24, "sol": "sssruurddrdrrruuuluurddd"}
		],
		"intro": {"description": "Three colors are split into two wings by a stone divider. The red crystal is trapped against the ceiling and must be pulled down.", "tip": "Toggle Grab (G) and pull the red crate down. Then route the green crate through the lower hall before crossing to the blue wing.", "world_intro": false, "tags": ["colors", "grab"], "new_tags": ["grab"], "changes": ["New on this floor: Grab and Pull. Toggle Grab to pull a crate instead of pushing one."]}
	},
{
		"name": "Glowing Palace",
		"world": 1,
		"par": 16,
		"moves": 20,
		"time": 95,
		"map": ["#########", "#   r   #", "#   @   #", "#  ##   #", "#       #", "#   R   #", "# b  B  #", "#       #", "#########"],
		"floors": [
			{"map": ["#########", "#   r   #", "#   @   #", "#  ##   #", "#       #", "#   R   #", "# b  B  #", "#       #", "#########"], "par": 16, "sol": "lurdrssssluwdeee"}
		],
		"intro": {"description": "A central stone barrier splits the palace. The red crystal is trapped against the north wall, and the blue route bends around the divider.", "tip": "Pull the red crate away from the wall, then work around the central barrier to match both colors.", "world_intro": false, "tags": ["colors", "grab"], "new_tags": ["grab"], "changes": ["Grab and Pull is required to free the red crystal."]}
	},
{
		"name": "Tinted Halls",
		"world": 1,
		"par": 26,
		"moves": 32,
		"time": 120,
		"map": ["#########", "# r   b #", "# @     #", "# ## ## #", "#       #", "# R   B #", "#       #", "#########"],
		"floors": [
			{"map": ["#########", "# r   b #", "# @     #", "# ## ## #", "#       #", "# R   B #", "#       #", "#########"], "par": 26, "sol": "rueerdrssssluwuluussssluww"}
		],
		"intro": {"description": "Two tinted corridors are split by a broken stone wall. Both crystals begin against the north wall, and the lower hall is the only way between the wings.", "tip": "Pull both crystals away from the north wall and use the lower hall to get around the stone dividers.", "world_intro": false, "tags": ["colors", "grab"], "new_tags": ["grab"], "changes": ["Grab and Pull is required to free both crystals."]}
	},
{
		"name": "Prism Walk",
		"world": 1,
		"par": 14,
		"moves": 18,
		"time": 90,
		"map": ["##########", "# r      #", "# @  ##  #", "#    ##  #", "#        #", "##  R    #", "# b  B   #", "#        #", "##########"],
		"floors": [
			{"map": ["##########", "# r      #", "# @  ##  #", "#    ##  #", "#        #", "##  R    #", "# b  B   #", "#        #", "##########"], "par": 14, "sol": "sssrueedlsleee"}
		],
		"intro": {"description": "A zigzag path wraps around two stone pillars. The red crystal is trapped against the north wall, while the blue crystal must pass through the narrow lower corridor.", "tip": "Use Grab to pull the red crate clear. Leave room to loop around the pillars before moving the blue crate.", "world_intro": false, "tags": ["colors", "grab"], "new_tags": ["grab"], "changes": ["Grab and Pull is required to free the red crystal."]}
	},
{
		"name": "The Dye Works",
		"world": 1,
		"par": 53,
		"moves": 69,
		"time": 185,
		"map": ["######     ", "#    ##    ", "#     ##   ", "##  R  ##  ", " ##X g @## ", "  ## r   ##", "   ##G    #", "    ##    #", "     ######"],
		"floors": [
			{"map": ["######     ", "#    ##    ", "#     ##   ", "##  R  ##  ", " ##X g @## ", "  ## r   ##", "   ##G    #", "    ##    #", "     ######"], "par": 26, "sol": "lullddrdrulluurddrrulldlul"},
			{"map": ["###########", "# # #B# #G#", "#R   g    #", "#  b      #", "#r        #", "#        @#", "###########"], "par": 27, "sol": "lllllllluurrrurlddruurrrdru"}
		],
		"intro": {"description": "Two floors with irregular walls: a diagonal staircase room, then a castle hall.", "tip": "Solve the first floor to open the stairs.", "world_intro": false, "tags": ["colors"], "new_tags": [], "changes": []}
	},
{
		"name": "Gem Market",
		"world": 1,
		"par": 60,
		"moves": 78,
		"time": 205,
		"map": ["#########", "#R    X #", "##    B##", " ##  r## ", " ##   ## ", "## b@  ##", "# G  g  #", "#########"],
		"floors": [
			{"map": ["#########", "#R    X #", "##    B##", " ##  r## ", " ##   ## ", "## b@  ##", "# G  g  #", "#########"], "par": 38, "sol": "rrdllluuururddlddrruldluuuurullldrrrur"},
			{"map": ["  #####  ", "  #  R#  ", "###  r###", "#@ G    #", "# b  Bgy#", "#      Y#", "###   ###", "  #   #  ", "  #####  "], "par": 22, "sol": "rrrrudrrdllldludllurrr"}
		],
		"intro": {"description": "An hourglass room, then a ring around a stone block.", "tip": "Use the ring to walk around crates.", "world_intro": false, "tags": ["colors"], "new_tags": [], "changes": []}
	},
{
		"name": "Kaleidoscope",
		"world": 1,
		"par": 69,
		"moves": 89,
		"time": 235,
		"map": ["###########", "#Gy   Y   #", "#       r@#", "#### gX####", "   #bR #   ", "   #B  #   ", "   #####   "],
		"floors": [
			{"map": ["###########", "#Gy   Y   #", "#       r@#", "#### gX####", "   #bR #   ", "   #B  #   ", "   #####   "], "par": 46, "sol": "lllulldlllurrrrrdllddruurulllldrrurddurrruldld"},
			{"map": ["  #####  ", "  #   #  ", "###   ###", "# r R   #", "#   Y   #", "#  @ gG #", "###yb ###", "  #B  #  ", "  #####  "], "par": 23, "sol": "rrddlluululurrldrdrdrdl"}
		],
		"intro": {"description": "The Crown Jewel: a T-shaped chamber and a ring fortress, four colors each.", "tip": "Take it floor by floor and keep the corridors open.", "world_intro": false, "tags": ["colors"], "new_tags": [], "changes": []}
	},
{
		"name": "The Crown Jewel",
		"world": 1,
		"par": 54,
		"moves": 54,
		"time": 140,
		"map": ["   ###   ", "  ## ##  ", " ##   ## ", "## g   ##", "#R b   X#", "##Br   ##", " ##G@ ## ", "  ## ##  ", "   ###   "],
		"floors": [
			{"map": ["   ###   ", "  ## ##  ", " ##   ## ", "## g   ##", "#R b   X#", "##Br   ##", " ##G@ ## ", "  ## ##  ", "   ###   "], "par": 35, "sol": "uulruuldldrurdrddlludrrululdulrrrrr"},
			{"map": ["###########", "#   r   b #", "#   @     #", "# ##   ## #", "#   R   B #", "#         #", "#         #", "###########"], "par": 19, "sol": "sssruuuurrrdrsssluw"}
		],
		"intro": {"description": "A diamond room, then the royal vault. In the vault, two crystals are trapped in high alcoves separated by stone walls; pull them down and guide them to their matching targets.", "tip": "Toggle Grab (G) and pull each crystal down from its alcove. The stone divider forces you to take the long route between them.", "world_intro": false, "tags": ["colors", "grab"], "new_tags": ["grab"], "changes": ["New on this floor: Grab and Pull. Toggle Grab to pull a crate instead of pushing one."]}
	},
{
		"name": "Arrow Gate",
		"world": 2,
		"par": 21,
		"moves": 28,
		"time": 85,
		"map": ["#########", "#.   <$@#", "#v##### #", "#v##### #", "#<##### #", "# .   $ #", "#########"],
		"floors": [
			{"map": ["#########", "#.   <$@#", "#v##### #", "#v##### #", "#<##### #", "# .   $ #", "#########"], "par": 21, "sol": "ddddllllrrrruuuulllll"}
		],
		"intro": {"description": "A corridor loops around a block of stone. Arrows turn it into a one-way road, so you may have to walk the long way round to get behind a crate.", "tip": "Follow the loop in your head: you can only go with the arrows.", "world_intro": true, "tags": ["doors"], "new_tags": ["doors"], "changes": []}
	},
{
		"name": "One Way In",
		"world": 2,
		"par": 23,
		"moves": 31,
		"time": 90,
		"map": ["###########", "#    #    #", "#.   #    #", "#$<  <    #", "# $  #    #", "# .  #@   #", "###########"],
		"floors": [
			{"map": ["###########", "#    #    #", "#.   #    #", "#$<  <    #", "# $  #    #", "# .  #@   #", "###########"], "par": 23, "sol": "uullddllluudrdrruuldrdl"}
		],
		"intro": {"description": "Two rooms are joined by arrows. Heroes and crates may only cross in the direction an arrow points, so decide which side of each gate every crate must end up on.", "tip": "Read every arrow before you push a crate toward it.", "world_intro": false, "tags": ["doors"], "new_tags": [], "changes": ["This level has 2 one-way arrows."]}
	},
{
		"name": "The Turnstile",
		"world": 2,
		"par": 28,
		"moves": 37,
		"time": 110,
		"map": ["#############", "#     .######", "#     $<    #", "####   # $  #", "####  @#    #", "####  .>    #", "###### ######", "######     ##", "#############"],
		"floors": [
			{"map": ["#############", "#     .######", "#     $<    #", "####   # $  #", "####  @#    #", "####  .>    #", "###### ######", "######     ##", "#############"], "par": 28, "sol": "uudddrrururulllldlluurdddldr"}
		],
		"intro": {"description": "A zigzag hall with two one-way gates. A crate that goes through a gate cannot come back, so decide the route before the first push.", "tip": "Work out which crate has to pass which gate before you push anything.", "world_intro": false, "tags": ["doors"], "new_tags": [], "changes": ["This level has 2 one-way arrows."]}
	},
{
		"name": "Locked Corridor",
		"world": 2,
		"par": 32,
		"moves": 42,
		"time": 125,
		"map": ["###########", "#    #    #", "#   $<   .#", "#  $ #    #", "#   .>  $.#", "#    #  @ #", "###########"],
		"floors": [
			{"map": ["###########", "#    #    #", "#   $<   .#", "#  $ #    #", "#   .>  $.#", "#    #  @ #", "###########"], "par": 32, "sol": "uulullllulddrlldrrrrrrrulurlllld"}
		],
		"intro": {"description": "Two chambers joined by two gates that point opposite ways: one is the way in, the other the way out.", "tip": "Take each crate through the gate that leads where it needs to go, then walk back through the other.", "world_intro": false, "tags": ["doors"], "new_tags": [], "changes": ["This level has 2 one-way arrows."]}
	},
{
		"name": "Gatekeeper's Hall",
		"world": 2,
		"par": 36,
		"moves": 47,
		"time": 130,
		"map": ["###########", "# $ .  v  #", "# $# v #  #", "# $       #", "# .# v # @#", "#    .>  <#", "###########"],
		"floors": [
			{"map": ["###########", "# $ .  v  #", "# $# v #  #", "# $       #", "# .# v # @#", "#    .>  <#", "###########"], "par": 36, "sol": "ullllddlllulurrruurddlllluurrlddrrrd"}
		],
		"intro": {"description": "A pillar hall full of arrow plates. Every plate is a tiny one-way street: use them to reach crates from the right side.", "tip": "Arrows can trap a crate as easily as guide it. Check the exit first.", "world_intro": false, "tags": ["doors"], "new_tags": [], "changes": ["This level has 5 one-way arrows."]}
	},
{
		"name": "No Going Back",
		"world": 2,
		"par": 36,
		"moves": 47,
		"time": 130,
		"map": ["##########", "#   .    #", "#      $ #", "#######  #", "#######  #", "#        #", "#<       #", "# .#######", "# $#######", "#@  >> > #", "##########"],
		"floors": [
			{"map": ["##########", "#   .    #", "#      $ #", "#######  #", "#######  #", "#        #", "#<       #", "# .#######", "# $#######", "#@  >> > #", "##########"], "par": 36, "sol": "uuruurrrrruuurullldrrddddllllldlddru"}
		],
		"intro": {"description": "A zigzag fortress with arrow gates at every bend. One wrong push and a crate is sealed behind a gate for good.", "tip": "Test each gate: can the crate still reach a target afterwards?", "world_intro": false, "tags": ["doors"], "new_tags": [], "changes": ["This level has 4 one-way arrows."]}
	},
{
		"name": "Twin Doors",
		"world": 2,
		"par": 38,
		"moves": 50,
		"time": 140,
		"map": ["###########", "#     >   #", "#^#$#$#@# #", "# #.# # # #", "# < <     #", "# # # # #^#", "# $ . .   #", "###########"],
		"floors": [
			{"map": ["###########", "#     >   #", "#^#$#$#@# #", "# #.# # # #", "# < <     #", "# # # # #^#", "# $ . .   #", "###########"], "par": 38, "sol": "ddlllllluuurrdurrddddullddrruullllddrr"}
		],
		"intro": {"description": "Narrow aisles with arrows in the passages. Crates can only be pushed through in the arrow's direction, and you cannot squeeze past them.", "tip": "Count how many crates must pass each arrow, and in which order.", "world_intro": false, "tags": ["doors"], "new_tags": [], "changes": ["This level has 5 one-way arrows."]}
	},
{
		"name": "Chain of Gates",
		"world": 2,
		"par": 45,
		"moves": 59,
		"time": 160,
		"map": ["###########", "#..  #    #", "#@$ ^#    #", "# <  >    #", "#$ $ #  ^ #", "#    #.   #", "###########"],
		"floors": [
			{"map": ["###########", "#..  #    #", "#@$ ^#    #", "# <  >    #", "#$ $ #  ^ #", "#    #.   #", "###########"], "par": 45, "sol": "urrddrddllluuurlddrrdruluudruulddrrrurrdluldd"}
		],
		"intro": {"description": "The twin rooms again, now with more arrows and more crates. Both sides need careful routing.", "tip": "Move the crate with the fewest options first.", "world_intro": false, "tags": ["doors"], "new_tags": [], "changes": ["This level has 4 one-way arrows."]}
	},
{
		"name": "The Long Way Round",
		"world": 2,
		"par": 53,
		"moves": 69,
		"time": 185,
		"map": ["##########", "#  <@v^  #", "#    $ . #", "#  ####$.#", "#  #### ^#", "# >     $#", "# <  .   #", "##########"],
		"floors": [
			{"map": ["##########", "#  <@v^  #", "#    $ . #", "#  ####$.#", "#  #### ^#", "# >     $#", "# <  .   #", "##########"], "par": 53, "sol": "dllddldrrdrrrrruluuruulddddrdllurruuluurdllllulldrrrr"}
		],
		"intro": {"description": "A ring road of one-way arrows. You can only circle in one direction, and so can your crates.", "tip": "Use the loop to get behind a crate instead of fighting the arrows.", "world_intro": false, "tags": ["doors"], "new_tags": [], "changes": ["This level has 6 one-way arrows."]}
	},
{
		"name": "The Sealed Vault",
		"world": 2,
		"par": 95,
		"moves": 122,
		"time": 315,
		"map": ["##########", "#        #", "#.  $<@  #", "#X ####.<#", "#< ####$ #", "# $      #", "# <<   . #", "##########"],
		"floors": [
			{"map": ["##########", "#        #", "#.  $<@  #", "#X ####.<#", "#< ####$ #", "# $      #", "# <<   . #", "##########"], "par": 48, "sol": "llllurrrrdrddrddluuddllllllurrrrrdrruuldllllluul"},
			{"map": ["###########", "#.  $   < #", "# #^#^# # #", "# # # # # #", "#.  <     #", "#^# #v#$# #", "#   @  $. #", "###########"], "par": 47, "sol": "rrruulluuulllrrrrrdddrrddlludrruulllllllrddrrrr"}
		],
		"intro": {"description": "The Sealed Vault: arrow gates over two floors. Solve the first floor to open the stairs.", "tip": "Take your time on floor one, the second floor is tighter.", "world_intro": false, "tags": ["doors"], "new_tags": [], "changes": ["This level has 11 one-way arrows."]}
	},
{
		"name": "Count Your Steps",
		"world": 3,
		"par": 19,
		"moves": 24,
		"time": 65,
		"map": ["#########", "#@      #", "#$.#    #", "#  #    #", "#.    $ #", "#       #", "#########"],
		"floors": [
			{"map": ["#########", "#@      #", "#$.#    #", "#  #    #", "#.    $ #", "#       #", "#########"], "par": 19, "sol": "ddrddrrrrrulllldluu", "limit": 29}
		],
		"intro": {"description": "Glowing runes cover the walls. In this trial you can only take a limited number of steps.", "tip": "Every step costs one move, whether you push or not.", "world_intro": true, "tags": ["limit"], "new_tags": ["limit"], "changes": []}
	},
{
		"name": "The Narrow Hour",
		"world": 3,
		"par": 44,
		"moves": 56,
		"time": 140,
		"map": ["######## ", "#      # ", "# +$   ##", "# .   # #", "#    $# #", "# X     #", "#########"],
		"floors": [
			{"map": ["######## ", "#      # ", "# +$   ##", "# .   # #", "#    $# #", "# X     #", "#########"], "par": 25, "sol": "urdrdddruuluurrdlllrdlddl", "limit": 33},
			{"map": ["#########", "# .     #", "#   ##  #", "#       #", "#    $$ #", "# .   @ #", "#########"], "par": 19, "sol": "uuurullllddrrdrdlll", "limit": 27}
		],
		"intro": {"description": "The counter shows your remaining moves. Pushes count too.", "tip": "Watch the remaining-moves counter as you go.", "world_intro": false, "tags": ["limit"], "new_tags": [], "changes": ["Harder: the move limit is tighter than before."]}
	},
{
		"name": "Fifty Heartbeats",
		"world": 3,
		"par": 19,
		"moves": 24,
		"time": 65,
		"map": ["#########", "#       #", "#    $  #", "#       #", "# .   #$#", "#     #+#", "#########"],
		"floors": [
			{"map": ["#########", "#       #", "#    $  #", "#       #", "# .   #$#", "#     #+#", "#########"], "par": 19, "sol": "uuluurddduulllluldd", "limit": 27}
		],
		"intro": {"description": "A generous limit, but wasted steps still add up.", "tip": "Pushing a crate in a straight line is cheaper than shuffling it around.", "world_intro": false, "tags": ["limit"], "new_tags": [], "changes": ["Harder: the move limit is tighter than before."]}
	},
{
		"name": "Tight Schedule",
		"world": 3,
		"par": 36,
		"moves": 46,
		"time": 125,
		"map": ["#########", "#   @ X #", "#   $   #", "#.    $ #", "###  .  #", " #      #", " ########"],
		"floors": [
			{"map": ["#########", "#   @ X #", "#   $   #", "#.    $ #", "###  .  #", " #      #", " ########"], "par": 18, "sol": "drdlllurrrrdrdluuu", "limit": 25},
			{"map": ["#########", "#    .@ #", "# ### $ #", "#      .#", "# $     #", "##      #", " ########"], "par": 18, "sol": "dldlllldrrrdruuudr", "limit": 25}
		],
		"intro": {"description": "Two floors, each with its own move limit.", "tip": "The move limit applies to each floor separately.", "world_intro": false, "tags": ["limit"], "new_tags": [], "changes": ["Harder: the move limit is tighter than before."]}
	},
{
		"name": "The Hourglass",
		"world": 3,
		"par": 61,
		"moves": 78,
		"time": 195,
		"map": [" ########", "##  .   #", "#       #", "#X  ##. #", "# $@$   #", "#       #", "#########"],
		"floors": [
			{"map": [" ########", "##  .   #", "#       #", "#X  ##. #", "# $@$   #", "#       #", "#########"], "par": 25, "sol": "dllurdrurrdrullluulurddll", "limit": 31},
			{"map": ["  #######", "###  X  #", "#  $ ####", "# .     #", "# @$   .#", "#       #", "#########"], "par": 18, "sol": "rrrrulluuldrdluurr", "limit": 24},
			{"map": ["#########", "#   @   #", "#   $   #", "#       #", "## ##   #", " # $ . .#", " ########"], "par": 18, "sol": "dldrllddrrrruuuldd", "limit": 24}
		],
		"intro": {"description": "The limit is tighter now. Look for the shortest route.", "tip": "Plan the walk to the stairs too: it costs moves.", "world_intro": false, "tags": ["limit"], "new_tags": [], "changes": ["Harder: the move limit is tighter than before."]}
	},
{
		"name": "No Wasted Motion",
		"world": 3,
		"par": 45,
		"moves": 57,
		"time": 155,
		"map": ["#########", "#       #", "#X   $  #", "#     . #", "# ## $. #", "# #@$  .#", "#########"],
		"floors": [
			{"map": ["#########", "#       #", "#X   $  #", "#     . #", "# ## $. #", "# #@$  .#", "#########"], "par": 19, "sol": "rrrllurulururdlllll", "limit": 24},
			{"map": ["#########", "#      .#", "#   $  .#", "# $  ## #", "# @.# $ #", "#       #", "#########"], "par": 26, "sol": "lururdrulurrrdrdddllurdruu", "limit": 31}
		],
		"intro": {"description": "There is no room for detours. Think about every push.", "tip": "If you run out of moves, restart the floor and try a shorter plan.", "world_intro": false, "tags": ["limit"], "new_tags": [], "changes": ["Harder: the move limit is tighter than before."]}
	},
{
		"name": "Razor Path",
		"world": 3,
		"par": 22,
		"moves": 28,
		"time": 80,
		"map": ["##########", "#        #", "#.  #   .#", "#   #    #", "#  ##    #", "#$    $###", "#  . $@#  ", "########  "],
		"floors": [
			{"map": ["##########", "#        #", "#.  #   .#", "#   #    #", "#  ##    #", "#$    $###", "#  . $@#  ", "########  "], "par": 22, "sol": "uuulurrddlddllulldluuu", "limit": 27}
		],
		"intro": {"description": "The hourglass is running low. A single extra step can ruin the run.", "tip": "Count the steps between pushes before you start.", "world_intro": false, "tags": ["limit"], "new_tags": [], "changes": ["Harder: the move limit is tighter than before."]}
	},
{
		"name": "Final Count",
		"world": 3,
		"par": 41,
		"moves": 52,
		"time": 150,
		"map": ["########  ", "#    @ ###", "#    $  .#", "# #.# $  #", "# # #    #", "# # $ .  #", "#     X  #", "##########"],
		"floors": [
			{"map": ["########  ", "#    @ ###", "#    $  .#", "# #.# $  #", "# # #    #", "# # $ .  #", "#     X  #", "##########"], "par": 20, "sol": "ldrrrlddldldluuddrrr", "limit": 25},
			{"map": ["##########", "#.       #", "#    . $ #", "# $$     #", "# #@ .   #", "# #    ###", "#        #", "##########"], "par": 21, "sol": "uurulldldrrrurdrrrull", "limit": 26}
		],
		"intro": {"description": "Two tight floors in a row.", "tip": "A faster route usually has fewer turns.", "world_intro": false, "tags": ["limit"], "new_tags": [], "changes": ["Harder: the move limit is tighter than before."]}
	},
{
		"name": "The Exact Route",
		"world": 3,
		"par": 20,
		"moves": 24,
		"time": 75,
		"map": ["##########", "#        #", "#  ..    #", "#        #", "#      ###", "#  $ #$#  ", "#.   $@#  ", "########  "],
		"floors": [
			{"map": ["##########", "#        #", "#  ..    #", "#        #", "#      ###", "#  $ #$#  ", "#.   $@#  ", "########  "], "par": 20, "sol": "uuurullddrddllllruuu", "limit": 24}
		],
		"intro": {"description": "Almost no spare steps. Find the cleanest line.", "tip": "Think in lines: long straight pushes save moves.", "world_intro": false, "tags": ["limit"], "new_tags": [], "changes": ["Harder: the move limit is tighter than before."]}
	},
{
		"name": "Trial's End",
		"world": 3,
		"par": 63,
		"moves": 73,
		"time": 225,
		"map": ["##########", "#  . $   #", "# ###@$.$#", "#    ##  #", "#     # .#", "#     X  #", "#        #", "##########"],
		"floors": [
			{"map": ["##########", "#  . $   #", "# ###@$.$#", "#    ##  #", "#     # .#", "#     X  #", "#        #", "##########"], "par": 14, "sol": "rullrrrrddlddl", "limit": 18},
			{"map": ["######### ", "# .     # ", "#       ##", "#  $  #  #", "#  # .# .#", "# ##$ #X$#", "# #     @#", "##########"], "par": 28, "sol": "udlllluuuurulldldrrurdurrddd", "limit": 32},
			{"map": ["##########", "#   .    #", "#    $  .#", "#      . #", "#      # #", "#   $@ #$#", "#        #", "##########"], "par": 21, "sol": "dluuuururdldrdddrruuu", "limit": 25}
		],
		"intro": {"description": "The end of the trial: several floors, each with a strict limit.", "tip": "Save the longest push for last so the stairs are close.", "world_intro": false, "tags": ["limit"], "new_tags": [], "changes": []}
	},
{
		"name": "Ember Gate",
		"world": 4,
		"par": 28,
		"moves": 37,
		"time": 105,
		"map": ["  #####  ", "  #.LL#  ", "###   ###", "#   L.L #", "#  $L   #", "#   L   #", "### $@###", "  # $ #  ", "  #####  "],
		"floors": [
			{"map": ["  #####  ", "  #.LL#  ", "###   ###", "#   L.L #", "#  $L   #", "#   L   #", "### $@###", "  # $ #  ", "  #####  "], "par": 28, "sol": "dlruuuuulldlddruuuddddrdruuu"}
		],
		"intro": {"description": "Lava cuts through a cross-shaped hall. A crate pushed into lava is destroyed, and you cannot walk on it either. One spare crate is available.", "tip": "If a crate falls into lava, Undo (Z) brings it back.", "world_intro": true, "tags": ["lava"], "new_tags": ["lava"], "changes": []}
	},
{
		"name": "Cinder Bridge",
		"world": 4,
		"par": 38,
		"moves": 50,
		"time": 140,
		"map": ["#########     ", "#LL   LL#     ", "#L   $LL####  ", "#### $@  LL#  ", "   #  $ . .###", "   #####LL $.#", "       #LLLLL#", "       #######"],
		"floors": [
			{"map": ["#########     ", "#LL   LL#     ", "#L   $LL####  ", "#### $@  LL#  ", "   #  $ . .###", "   #####LL $.#", "       #LLLLL#", "       #######"], "par": 38, "sol": "rdrrrdrlullullldrrrrllllluulurrddldrrr"}
		],
		"intro": {"description": "A long zigzag fortress with four crates and lava on every side.", "tip": "Work from the targets backwards.", "world_intro": false, "tags": ["lava"], "new_tags": [], "changes": ["Lava tiles on the first floor: 16."]}
	},
{
		"name": "The Molten Moat",
		"world": 4,
		"par": 40,
		"moves": 52,
		"time": 145,
		"map": ["###########", "#@# # # # #", "#  $     .#", "#  $.LLLLL#", "# LL $ L$L#", "#  .   L  #", "###########"],
		"floors": [
			{"map": ["###########", "#@# # # # #", "#  $     .#", "#  $.LLLLL#", "# LL $ L$L#", "#  .   L  #", "###########"], "par": 40, "sol": "ddddrrrrruldlllluuurrrddrdluuulldrurrrrr"}
		],
		"intro": {"description": "A castle hall with lava pools between the towers.", "tip": "Targets next to lava need a gentle final push.", "world_intro": false, "tags": ["lava"], "new_tags": [], "changes": ["Lava tiles on the first floor: 10."]}
	},
{
		"name": "Smoldering Hall",
		"world": 4,
		"par": 50,
		"moves": 65,
		"time": 175,
		"map": ["##########", "#LLLLLLL #", "# ...LLLL#", "#  ####L@#", "#  ####$ #", "# $$  $  #", "#        #", "##########"],
		"floors": [
			{"map": ["##########", "#LLLLLLL #", "# ...LLLL#", "#  ####L@#", "#  ####$ #", "# $$  $  #", "#        #", "##########"], "par": 50, "sol": "ddlldlllluuulurrlddddrruldluuulurddddrrrrullldluuu"}
		],
		"intro": {"description": "A huge cross filled with lava rivers. The safe paths are one tile wide.", "tip": "Plan the crate's whole route, not just the next push.", "world_intro": false, "tags": ["lava"], "new_tags": [], "changes": ["Lava tiles on the first floor: 12."]}
	},
{
		"name": "Ash Walk",
		"world": 4,
		"par": 63,
		"moves": 82,
		"time": 215,
		"map": ["#########", "#    .  #", "##  LLL##", " ##$$X## ", " ## $ ## ", "##.    ##", "#LLLLL @#", "#########"],
		"floors": [
			{"map": ["#########", "#    .  #", "##  LLL##", " ##$$X## ", " ## $ ## ", "##.    ##", "#LLLLL @#", "#########"], "par": 31, "sol": "lullluuulurrlddddrrululdrdluurr"},
			{"map": ["######    ", "#L@  #    ", "#  $ #    ", "# $LL#####", "#L..L    #", "#L     $ #", "#LL  L   #", "##########"], "par": 32, "sol": "ddddrrrurrrdlllldluluuuurrdluldd"}
		],
		"intro": {"description": "Two floors with lava pools and narrow dry paths.", "tip": "Stand so that your push moves the crate away from the lava.", "world_intro": false, "tags": ["lava"], "new_tags": [], "changes": ["Lava tiles on the first floor: 8."]}
	},
{
		"name": "Magma Maze",
		"world": 4,
		"par": 72,
		"moves": 93,
		"time": 245,
		"map": ["  #####  ", "  #X.L#  ", "###@.L###", "# L$   L#", "#L  $ LL#", "#L $  . #", "###LL$###", "  #LL #  ", "  #####  "],
		"floors": [
			{"map": ["  #####  ", "  #X.L#  ", "###@.L###", "# L$   L#", "#L  $ LL#", "#L $  . #", "###LL$###", "  #LL #  ", "  #####  "], "par": 33, "sol": "rdrddlulldrruuuldrddllurdrrluuluu"},
			{"map": ["###########", "#L# # # #L#", "#LLLLL.$  #", "#L     .. #", "# @$$LLLL #", "#L    $ L #", "###########"], "par": 39, "sol": "urrrrrruldlllllddrulurrrrrllllddrulurrr"}
		],
		"intro": {"description": "An hourglass and a castle, both crowded with lava.", "tip": "There is little room for mistakes: use Undo freely.", "world_intro": false, "tags": ["lava"], "new_tags": [], "changes": ["Lava tiles on the first floor: 12."]}
	},
{
		"name": "Furnace Floor",
		"world": 4,
		"par": 78,
		"moves": 101,
		"time": 260,
		"map": ["######     ", "#   L##    ", "#  LLL##   ", "## .  X##  ", " ##     ## ", "  ## $$  ##", "   ##@.LLL#", "    ## $LL#", "     ######"],
		"floors": [
			{"map": ["######     ", "#   L##    ", "#  LLL##   ", "## .  X##  ", " ##     ## ", "  ## $$  ##", "   ##@.LLL#", "    ## $LL#", "     ######"], "par": 38, "sol": "rurullrddlulurulddrrruldlluurdldrurduu"},
			{"map": ["#########     ", "#L.     #     ", "# $ $$  ####  ", "####L  @$ L#  ", "   # L   .L###", "   #####.LLL #", "       # LLL #", "       #######"], "par": 40, "sol": "drruldlluurdldrullurullldrrrurddrdulldrr"}
		],
		"intro": {"description": "A diagonal bridge hall and a zigzag room. Lava cuts both into sections.", "tip": "Look for the one safe path before you push.", "world_intro": false, "tags": ["lava"], "new_tags": [], "changes": ["Lava tiles on the first floor: 9."]}
	},
{
		"name": "Obsidian Run",
		"world": 4,
		"par": 84,
		"moves": 108,
		"time": 280,
		"map": ["######     ", "#  $L##    ", "#L  @X##   ", "## $ $ ##  ", " ##     ## ", "  ## ..$ ##", "   ##LL.LL#", "    ##LLLL#", "     ######"],
		"floors": [
			{"map": ["######     ", "#  $L##    ", "#L  @X##   ", "## $ $ ##  ", " ##     ## ", "  ## ..$ ##", "   ##LL.LL#", "    ##LLLL#", "     ######"], "par": 37, "sol": "lldrurdldrdrruuldlluurdldrrurdrdululu"},
			{"map": ["############", "# $  L.  $ #", "#L   L$   .#", "#  L L L $L#", "#  L   L  L#", "#  L      L#", "#@LL.    LL#", "############"], "par": 47, "sol": "uuururrdddrrrruuurruldllulddddrdllurrrurulurull"}
		],
		"intro": {"description": "A diamond room and a wide lava field with narrow safe paths.", "tip": "On a one-tile path a crate can only go forward.", "world_intro": false, "tags": ["lava"], "new_tags": [], "changes": ["Lava tiles on the first floor: 10."]}
	},
{
		"name": "Fire Walker",
		"world": 4,
		"par": 99,
		"moves": 127,
		"time": 325,
		"map": ["   ####   ", "  ##L.##  ", " ## L L## ", "##  .$ @##", "#X   $  L#", "# L ##  $#", "#LL####  #", "####  ####"],
		"floors": [
			{"map": ["   ####   ", "  ##L.##  ", " ## L L## ", "##  .$ @##", "#X   $  L#", "# L ##  $#", "#LL####  #", "####  ####"], "par": 27, "sol": "dlluudlldrrurrddlurulldllll"},
			{"map": ["  #####  ", "  #  L#  ", "### LL###", "#@X  LL.#", "#  $ LL$#", "#   $.  #", "###$ .###", "  #LLL#  ", "  #####  "], "par": 33, "sol": "drrddrrurrudlldllurluurddldruuull"},
			{"map": ["##########", "#L  $ LLL#", "#L.$  LL #", "#  #### L#", "# $####.L#", "#    $  L#", "#.L @    #", "##########"], "par": 39, "sol": "urlllluurdldrrdrrurdrulllllulduuruurrdl"}
		],
		"intro": {"description": "Three floors of lava: a chevron, a cross and a ring. The paths get narrower each floor.", "tip": "Do not use your spare crate before you must.", "world_intro": false, "tags": ["lava"], "new_tags": [], "changes": ["Lava tiles on the first floor: 7."]}
	},
{
		"name": "The Heart of Fire",
		"world": 4,
		"par": 130,
		"moves": 167,
		"time": 425,
		"map": ["##########", "#      .L#", "#  $    L#", "#$$####LL#", "#  ####LL#", "#   @ .LL#", "#LLX $.LL#", "##########"],
		"floors": [
			{"map": ["##########", "#      .L#", "#  $    L#", "#$$####LL#", "#  ####LL#", "#   @ .LL#", "#LLX $.LL#", "##########"], "par": 32, "sol": "lluuulurrrrrdllluldddldrrrrldrll"},
			{"map": ["##########", "#   $    #", "#X   $ $ #", "#  ####$ #", "# .####@ #", "#LLLLLL. #", "#LLLLLL. #", "##########"], "par": 42, "sol": "ruuulldlurrrdlddduuuulldrurddduullllulddul"},
			{"map": ["############", "#      .   #", "# $    L.$ #", "#L L L LLL$#", "#LLL .LLLLL#", "#LL     $  #", "#L    @    #", "############"], "par": 56, "sol": "rrrulllldluuuururrrrrdlullldlllulldrrurrrlldddrddllurdru"}
		],
		"intro": {"description": "The Heart of Fire: three floors of lava, the last one the biggest.", "tip": "Stay calm and handle one lava tile at a time.", "world_intro": false, "tags": ["lava"], "new_tags": [], "changes": ["Lava tiles on the first floor: 12."]}
	},
{
		"name": "First Light",
		"world": 5,
		"par": 87,
		"moves": 112,
		"time": 290,
		"map": ["#########", "#  X    #", "#   # $ #", "#   #   #", "#  .##  #", "#  .  $ #", "#     @ #", "#########"],
		"floors": [
			{"map": ["#########", "#  X    #", "#   # $ #", "#   #   #", "#  .##  #", "#  .  $ #", "#     @ #", "#########"], "par": 34, "sol": "rullldlurrruuluurdddrdllldlluuuuur", "dark": 2.5},
			{"map": ["#########", "#.X.    #", "#       #", "#   ##  #", "#       #", "# $  #$##", "# @    # ", "######## "], "par": 27, "sol": "uuudddrrrruuuurullldlldluru", "dark": 2.4},
			{"map": ["#########", "#       #", "#  #.   #", "#  ## . #", "#  ##   #", "# $  $  #", "# @    ##", "######## "], "par": 26, "sol": "lurrdrruuurulddddllurrdruu", "dark": 2.3}
		],
		"intro": {"description": "The dimension is dark, and your lamp lights only the area around you.", "tip": "Walk around the room once to learn its shape.", "world_intro": true, "tags": ["dark"], "new_tags": ["dark"], "changes": []}
	},
{
		"name": "Lantern Walk",
		"world": 5,
		"par": 80,
		"moves": 103,
		"time": 270,
		"map": ["#########", "#      X#", "#   #.  #", "#  ##   #", "# $     #", "#     $@#", "#   .   #", "#########"],
		"floors": [
			{"map": ["#########", "#      X#", "#   #.  #", "#  ##   #", "# $     #", "#     $@#", "#   .   #", "#########"], "par": 20, "sol": "lluldlllurrrdruuruur", "dark": 2.4},
			{"map": ["#########", "#.  @$  #", "# #.    #", "# # #   #", "# # #   #", "### $   #", "  #  X  #", "  #######"], "par": 26, "sol": "drrullllrdrrdddldluuudddrr", "dark": 2.3},
			{"map": ["#########", "#    .  #", "#       #", "#  $@#  #", "#   ##  #", "# $ # . #", "#   #   #", "#########"], "par": 34, "sol": "ullddrudddluuuurrrurddduulllllurrr", "dark": 2.2}
		],
		"intro": {"description": "The light is small. Remember where the crates and targets are.", "tip": "Crates outside your light look faded but are still there.", "world_intro": false, "tags": ["dark"], "new_tags": [], "changes": ["The lamp is smaller than in the last level."]}
	},
{
		"name": "Shadow Steps",
		"world": 5,
		"par": 80,
		"moves": 103,
		"time": 270,
		"map": ["#########", "#     . #", "#    .  #", "#  X #  #", "#   #   #", "# $ # $ #", "#     @ #", "#########"],
		"floors": [
			{"map": ["#########", "#     . #", "#    .  #", "#  X #  #", "#   #   #", "# $ # $ #", "#     @ #", "#########"], "par": 22, "sol": "uuuuddddlllluuulurrrdl", "dark": 2.3},
			{"map": ["#######  ", "#    @###", "# $  $  #", "#  #    #", "# X     #", "#    # .#", "#  .    #", "#########"], "par": 32, "sol": "dulllldrrurdddduurrurddlddlluull", "dark": 2.2},
			{"map": ["######## ", "#      ##", "# $     #", "#  @$   #", "# ###   #", "#  #    #", "#  #  ..#", "#########"], "par": 26, "sol": "rrrlllllurrrrurdddduuurddd", "dark": 2.1}
		],
		"intro": {"description": "Walls appear and vanish as you move. Trust your map of the room.", "tip": "Targets stay visible even in the dark.", "world_intro": false, "tags": ["dark"], "new_tags": [], "changes": ["The lamp is smaller than in the last level."]}
	},
{
		"name": "The Dim Maze",
		"world": 5,
		"par": 78,
		"moves": 101,
		"time": 260,
		"map": ["#########", "#.  X   #", "#    #  #", "# $   $ #", "#  #. @ #", "#  #    #", "#  #   ##", "######## "],
		"floors": [
			{"map": ["#########", "#.  X   #", "#    #  #", "# $   $ #", "#  #. @ #", "#  #    #", "#  #   ##", "######## "], "par": 21, "sol": "ruuldrdllullldluururr", "dark": 2.2},
			{"map": ["#########", "#X     .#", "#    .  #", "#    #  #", "# $$ ####", "#  @ #  #", "#       #", "#########"], "par": 26, "sol": "uuudddluulurrrllurrrrlllll", "dark": 2.1},
			{"map": ["#########", "#       #", "# $  ## #", "#    # $#", "#    # +#", "#       #", "#      .#", "#########"], "par": 31, "sol": "dllluuuurrrdduulllllddddldrrrrr", "dark": 2.0}
		],
		"intro": {"description": "Crates hide in the shadows.", "tip": "Try to remember where the walls are before pushing.", "world_intro": false, "tags": ["dark"], "new_tags": [], "changes": ["The lamp is smaller than in the last level."]}
	},
{
		"name": "Flickering Halls",
		"world": 5,
		"par": 116,
		"moves": 149,
		"time": 380,
		"map": ["#########", "#  @    #", "# #$  . #", "# # $$  #", "# .   . #", "# ### X##", "#      # ", "######## "],
		"floors": [
			{"map": ["#########", "#  @    #", "# #$  . #", "# # $$  #", "# .   . #", "# ### X##", "#      # ", "######## "], "par": 21, "sol": "drrdulldrdlrrulurdddr", "dark": 2.1},
			{"map": ["#######  ", "#.  $@###", "# ###$  #", "#.##    #", "#  .    #", "# $     #", "#  X    #", "#########"], "par": 23, "sol": "lllrrrddrdlldlldluuddrr", "dark": 2.0},
			{"map": ["#########", "#    .X #", "#    #  #", "#    #  #", "# ##  . #", "## $  $@#", " #.  $  #", " ########"], "par": 39, "sol": "dlulldllurdruuuulurddddrrdlllurrrruuuul", "dark": 1.9},
			{"map": ["#########", "#       #", "#.    ###", "#     $@#", "# .  #  #", "#    #$ #", "#. $ #  #", "#########"], "par": 33, "sol": "llldddlluururrrdrddluurullllrulld", "dark": 1.8}
		],
		"intro": {"description": "The darkness is thick. Targets glow faintly to guide you.", "tip": "Move along walls to avoid bumping into unseen crates.", "world_intro": false, "tags": ["dark"], "new_tags": [], "changes": ["The lamp is smaller than in the last level."]}
	},
{
		"name": "Blind Corners",
		"world": 5,
		"par": 99,
		"moves": 127,
		"time": 325,
		"map": ["###########", "#         #", "# # # #$# #", "# # # # # #", "# X     @.#", "# # # # # #", "#.   $    #", "###########"],
		"floors": [
			{"map": ["###########", "#         #", "# # # #$# #", "# # # # # #", "# X     @.#", "# # # # # #", "#.   $    #", "###########"], "par": 30, "sol": "ruuulldduulldddrrrlddlllllruul", "dark": 2.0, "limit": 49},
			{"map": ["##########", "#  .  $  #", "#  .  $  #", "#######  #", "####### X#", "#        #", "#        #", "#  #######", "#  #######", "#      @ #", "##########"], "par": 34, "sol": "llllluuuurrrrruuuulllrrrdlllrrrddr", "dark": 1.9, "limit": 55},
			{"map": ["###########", "#         #", "#  #   #  #", "#       . #", "#  #$  #  #", "#@$. .  $ #", "###########"], "par": 35, "sol": "rrrudlluurrdrrdlluurrrluurrdrdddlll", "dark": 1.8, "limit": 57}
		],
		"intro": {"description": "Narrow aisles in the dark. Your lamp is small, so learn the corridors as you go.", "tip": "Targets glow even in the dark: head for them.", "world_intro": false, "tags": ["dark", "limit"], "new_tags": ["limit"], "changes": ["The lamp is smaller than in the last level.", "New: each floor has a move limit."]}
	},
{
		"name": "Beyond the Glow",
		"world": 5,
		"par": 102,
		"moves": 131,
		"time": 335,
		"map": ["###########", "#X   #.   #", "#    #    #", "#@    $   #", "#  $.#    #", "# $ .#    #", "###########"],
		"floors": [
			{"map": ["###########", "#X   #.   #", "#    #    #", "#@    $   #", "#  $.#    #", "# $ .#    #", "###########"], "par": 28, "sol": "ddrrlururrrurrdldluudlluulll", "dark": 1.9, "limit": 46},
			{"map": ["#############", "# $.#   # X #", "#   #   # . #", "#  $        #", "# $ #   #   #", "#.  #   #  @#", "#############"], "par": 37, "sol": "uulllllllldluluurdlddurrrrrrrrdruluur", "dark": 1.8, "limit": 60},
			{"map": ["###########", "# . $     #", "# $#$  #  #", "#      .  #", "#  #   #  #", "#     @ . #", "###########"], "par": 37, "sol": "uullllluurdldrrrrruulllrdddullddrrrrr", "dark": 1.7, "limit": 60}
		],
		"intro": {"description": "Rooms joined by tight gaps. Crates outside the lamp are only ghosts.", "tip": "Remember where the crates were before you walk away.", "world_intro": false, "tags": ["dark", "limit"], "new_tags": [], "changes": ["The lamp is smaller than in the last level."]}
	},
{
		"name": "Whispering Dark",
		"world": 5,
		"par": 119,
		"moves": 153,
		"time": 390,
		"map": ["##########", "#    @   #", "#    .  $#", "#  ####X #", "#  ####  #", "#.$  $   #", "#       .#", "##########"],
		"floors": [
			{"map": ["##########", "#    @   #", "#    .  $#", "#  ####X #", "#  ####  #", "#.$  $   #", "#       .#", "##########"], "par": 34, "sol": "rrrddddlllldlludrrulluulurrrurrdrd", "dark": 1.8, "limit": 55},
			{"map": ["###########", "#   $   . #", "# # # #@# #", "# # # # #X#", "# $       #", "# #.# # # #", "#     .$  #", "###########"], "par": 43, "sol": "ddllddlllluurluuurrddduuurrrrdddrrddlluurru", "dark": 1.7, "limit": 69},
			{"map": ["  #####  ", "  #   #  ", "###$ @###", "#   #   #", "#  . $. #", "# $ #.  #", "###   ###", "  #   #  ", "  #####  "], "par": 42, "sol": "ullddurrdrddlullullddrlurrrrddlluluururrdd", "dark": 1.6, "limit": 67}
		],
		"intro": {"description": "A ring corridor, a comb of dead ends and a cross: all lit by a tiny flame.", "tip": "Dead ends are traps for crates, check them with your lamp.", "world_intro": false, "tags": ["dark", "limit"], "new_tags": [], "changes": ["The lamp is smaller than in the last level."]}
	},
{
		"name": "Last Candle",
		"world": 5,
		"par": 121,
		"moves": 155,
		"time": 395,
		"map": ["##########", "#       @#", "#        #", "#######  #", "#######. #", "# $      #", "#.  $    #", "#  #######", "#X #######", "#      $.#", "##########"],
		"floors": [
			{"map": ["##########", "#       @#", "#        #", "#######  #", "#######. #", "# $      #", "#.  $    #", "#  #######", "#X #######", "#      $.#", "##########"], "par": 42, "sol": "ddddllllldllurrrrrdrudllllldddrrrrrlllllul", "dark": 1.7, "limit": 67},
			{"map": ["#############", "#   #X@ #   #", "#$  #.  #  $#", "#           #", "#.  #  $#   #", "#   #   #  .#", "#############"], "par": 43, "sol": "ddddrulurrruurrdddullllldlulluullddrrrrruul", "dark": 1.6, "limit": 69},
			{"map": ["###########", "#  .    $ #", "#  #   # .#", "#$   @    #", "#. #   # $#", "#  .  $   #", "###########"], "par": 36, "sol": "rrrurulddddllllrrrrruuluullllddlluld", "dark": 1.5, "limit": 58}
		],
		"intro": {"description": "The flame is nearly out. Zigzags and gates, a few moves to spare.", "tip": "Count your moves: the limit is tight.", "world_intro": false, "tags": ["dark", "limit"], "new_tags": [], "changes": ["The lamp is smaller than in the last level."]}
	},
{
		"name": "The Void's Edge",
		"world": 5,
		"par": 151,
		"moves": 193,
		"time": 490,
		"map": ["##########", "#        #", "# $.  $  #", "# $####  #", "#  ####  #", "#      @ #", "#.  X .  #", "##########"],
		"floors": [
			{"map": ["##########", "#        #", "# $.  $  #", "# $####  #", "#  ####  #", "#      @ #", "#.  X .  #", "##########"], "par": 36, "sol": "uuuulldrurddddrdlullllluluurdddrdlrr", "dark": 1.6, "limit": 58},
			{"map": ["###########", "#   $ .   #", "#.# # # #X#", "#$# # # # #", "#   $     #", "# #.# # # #", "#        @#", "###########"], "par": 40, "sol": "lllllluuuuurrdddlruuulldddlludrrrrrrrruu", "dark": 1.5, "limit": 64},
			{"map": ["###########", "#    #  . #", "#. $@#    #", "#$        #", "#    #   X#", "# $ .# $. #", "###########"], "par": 31, "sol": "ulddldluddrrulurrrrrdldruruuddr", "dark": 1.5, "limit": 51},
			{"map": ["##########", "#     @  #", "#        #", "#$$####. #", "#  ####  #", "#.$.     #", "#.$      #", "##########"], "par": 44, "sol": "dlllllddrulurrrrrurdddrdlllldlluuulurrrrrurd", "dark": 1.5, "limit": 70}
		],
		"intro": {"description": "The Void's Edge: four dark floors with the smallest lamp.", "tip": "Trust the targets, trust your memory.", "world_intro": false, "tags": ["dark", "limit"], "new_tags": [], "changes": ["The lamp is smaller than in the last level."]}
	},
{
		"name": "Two Heroes",
		"world": 6,
		"par": 38,
		"moves": 49,
		"time": 150,
		"map": ["####### ", "#     # ", "#. <@ ##", "#  #$  #", "# X  # #", "#     &#", "########"],
		"floors": [
			{"map": ["####### ", "#     # ", "#. <@ ##", "#  #$  #", "# X  # #", "#     &#", "########"], "par": 10, "sol": "rLLUUllldd"},
			{"map": [" #######", " ##  .&#", "##   < #", "#    # #", "#@$X # #", "#    # #", "########"], "par": 18, "sol": "drulurDLLDDrUULURd"},
			{"map": ["########", "#  >.  #", "# @#   #", "# $    #", "#   #  #", "###   &#", "  ######"], "par": 10, "sol": "lddruulurr"}
		],
		"intro": {"description": "Two heroes stand in the temple, and the first arrow gate seals the passage. Press Tab to switch heroes; each gate can only be crossed in the direction it points.", "tip": "Check the arrow before moving either hero or pushing a crate through it.", "world_intro": true, "tags": ["two", "doors"], "new_tags": ["two", "doors"], "changes": ["One one-way gate on the first floor."]}
	},
{
		"name": "Side by Side",
		"world": 6,
		"par": 54,
		"moves": 70,
		"time": 205,
		"map": ["###########", "##  ###X  #", "#   ### . #", "#   <  $& #", "#.$ ###   #", "#   ### @ #", "###########"],
		"floors": [
			{"map": ["###########", "##  ###X  #", "#   ### . #", "#   <  $& #", "#.$ ###   #", "#   ### @ #", "###########"], "par": 18, "sol": "lULDLurRuUllllldlU"},
			{"map": ["###########", "#### . ####", "#### ^#####", "####.$&####", "#X       @#", "####  $####", "####   ####", "####   ####", "###########"], "par": 18, "sol": "llDLDDRUlluuLLULLL"},
			{"map": ["#############", "# $.  #######", "# $> .#######", "#& #  @.  $ #", "#######     #", "#######     #", "#############"], "par": 18, "sol": "rdrrrrulllUURLDRRR"}
		],
		"intro": {"description": "Two characters, one task. Each hero can push, but they cannot pass through each other or back through the arrow gate.", "tip": "Switching heroes is free. Plan who should cross before the gate closes off the return route.", "world_intro": false, "tags": ["two", "doors"], "new_tags": [], "changes": ["One one-way gate on the first floor."]}
	},
{
		"name": "The Helping Hand",
		"world": 6,
		"par": 56,
		"moves": 72,
		"time": 215,
		"map": ["#########", "#   #&###", "#   >$###", "#   $ ###", "# .@   X#", "# .     #", "#########"],
		"floors": [
			{"map": ["#########", "#   #&###", "#   >$###", "#   $ ###", "# .@   X#", "# .     #", "#########"], "par": 19, "sol": "rrrDDllLLULDDUlrrrr"},
			{"map": ["###########", "##  ### . #", "# @.###   #", "#   $>&   #", "#  $###   #", "#   ###  X#", "###########"], "par": 19, "sol": "dddruurRrDrrDdruuRR"},
			{"map": ["###########", "##   ######", "#   $ #####", "#      ####", "# @   . ###", "# $>& .  ##", "###########"], "par": 18, "sol": "ldrUrrrULUURDDLDRR"}
		],
		"intro": {"description": "One hero can reach places the other cannot, and an arrow gate makes the route one-way.", "tip": "Park one hero out of the way before you push a crate through the gate.", "world_intro": false, "tags": ["two", "doors"], "new_tags": [], "changes": ["One one-way gate on the first floor."]}
	},
{
		"name": "Mirror Rooms",
		"world": 6,
		"par": 57,
		"moves": 73,
		"time": 220,
		"map": ["###########", "#### <@####", "####$# ####", "####  &####", "#       $.#", "####  .####", "####   ####", "####X  ####", "###########"],
		"floors": [
			{"map": ["###########", "#### <@####", "####$# ####", "####  &####", "#       $.#", "####  .####", "####   ####", "####X  ####", "###########"], "par": 19, "sol": "lldDLLLdrrRRdrrDDDL"},
			{"map": ["##########", "#X @ #####", "#&$$ #####", "#  .. #  #", "##### >  #", "##### .$ #", "##########"], "par": 19, "sol": "drdrdrrrdlRRURDULLL"},
			{"map": ["#############", "#.   # #    #", "#    # #    #", "#  $  < &   #", "#  @.###$   #", "#    # #    #", "#############"], "par": 19, "sol": "uurRDDLURULLLLduull"}
		],
		"intro": {"description": "The heroes must take turns pushing around one-way arrow gates.", "tip": "Each hero can stand where the other cannot, but neither can reverse through a gate.", "world_intro": false, "tags": ["two", "doors"], "new_tags": [], "changes": ["One one-way gate on the first floor."]}
	},
{
		"name": "Split Paths",
		"world": 6,
		"par": 80,
		"moves": 103,
		"time": 305,
		"map": ["###########", "#   ###   #", "#$^####   #", "# @$> . &.#", "#   ### $ #", "#.  ###X  #", "###########"],
		"floors": [
			{"map": ["###########", "#   ###   #", "#$^####   #", "# @$> . &.#", "#   ### $ #", "#.  ###X  #", "###########"], "par": 20, "sol": "uuldddurrrrLDRDRUDLL"},
			{"map": ["###########", "####X  ####", "#### . ####", "####   ####", "#    $@ & #", "####$.v####", "#### < ####", "#### # ####", "###########"], "par": 20, "sol": "ulldlLLDDLLURUUruuDu"},
			{"map": ["###########", "#####  ####", "#### .$####", "####  &####", "#X <   <@ #", "#### $.####", "####   ####", "####   ####", "###########"], "par": 20, "sol": "llddluLUulllURDDDLUl"},
			{"map": ["#########", "#   . ###", "# $  $###", "#     ###", "# ^#. & #", "#.@< $  #", "#########"], "par": 20, "sol": "uulurrurrddluLRDLLLL"}
		],
		"intro": {"description": "Some crates need help from both heroes, and the arrow gates divide the paths between them.", "tip": "Use one hero as a helper while the other pushes; decide who should cross each gate first.", "world_intro": false, "tags": ["two", "doors"], "new_tags": [], "changes": ["Two one-way gates on the first floor."]}
	},
{
		"name": "Pass the Crate",
		"world": 6,
		"par": 63,
		"moves": 81,
		"time": 240,
		"map": ["#############", "#    # # >  #", "#  $ #X# v$ #", "#. @ &     ##", "#    # #  . #", "#    # #    #", "#############"],
		"floors": [
			{"map": ["#############", "#    # # >  #", "#  $ #X# v$ #", "#. @ &     ##", "#    # #  . #", "#    # #    #", "#############"], "par": 21, "sol": "rulluldRRRUURRDDLLLLU"},
			{"map": ["###########", "####  .####", "#### #^####", "####   ####", "#  &  $@  #", "####   ####", "####$. ####", "####  X####", "###########"], "par": 21, "sol": "lddldluururRURuuDDRDD"},
			{"map": ["###########", "##  ###  .#", "#@  ###  $#", "#v    &   #", "#. $###   #", "# > ###   #", "###########"], "par": 21, "sol": "dddrruLLLULDlRRRRRRRU"}
		],
		"intro": {"description": "Move one hero out of the way to let the other through. Arrow gates add a second layer of route planning.", "tip": "Heroes block each other, and gates block reverse travel. Plan both positions before pushing.", "world_intro": false, "tags": ["two", "doors"], "new_tags": [], "changes": ["Two one-way gates on the first floor."]}
	},
{
		"name": "Twin Keys",
		"world": 6,
		"par": 65,
		"moves": 84,
		"time": 250,
		"map": ["###########", "#####  ####", "####   ####", "####   ####", "#.. $$&< @#", "####v  ####", "####   ####", "####  X####", "###########"],
		"floors": [
			{"map": ["###########", "#####  ####", "####   ####", "####   ####", "#.. $$&< @#", "####v  ####", "####   ####", "####  X####", "###########"], "par": 21, "sol": "llUlLDLLLRRDDRUlllDDR"},
			{"map": ["###########", "####  .####", "####$& ####", "####v#^####", "#     @.  #", "####  $####", "####   ####", "####  X####", "###########"], "par": 22, "sol": "lllULDDrddrruuuuDRRDDD"},
			{"map": ["###########", "#  .###   #", "# @^###   #", "##v&  $   #", "# $ ###   #", "#  .###   #", "###########"], "par": 22, "sol": "ddldrurRRRRURRDLLLLLuu"}
		],
		"intro": {"description": "Walls and one-way gates separate the twins. Use the crates wisely.", "tip": "A crate may need to be passed through a gate from one side to the other.", "world_intro": false, "tags": ["two", "doors"], "new_tags": [], "changes": ["Two one-way gates on the first floor."]}
	},
{
		"name": "The Handoff",
		"world": 6,
		"par": 69,
		"moves": 89,
		"time": 260,
		"map": ["###########", "####@ X####", "####  .####", "####  #####", "#   $& > .#", "#### $v####", "####   ####", "####   ####", "###########"],
		"floors": [
			{"map": ["###########", "####@ X####", "####  .####", "####  #####", "#   $& > .#", "#### $v####", "####   ####", "####   ####", "###########"], "par": 23, "sol": "dRDDLUUUDDLULduruRRRRRr"},
			{"map": ["###########", "#####.X####", "#### $ ####", "####$^.####", "#         #", "####.  ####", "####$ ^####", "####@ &####", "###########"], "par": 23, "sol": "uruuuulUUULLLdurrRRDRUu"},
			{"map": ["#############", "#    # #  $.#", "#    # #    #", "#  @>      &#", "#  $##v#    #", "#    #.#    #", "#############"], "par": 23, "sol": "lddrulurrrruLLLLddRUURR"}
		],
		"intro": {"description": "Coordinate your moves: two heroes, plenty of crates, and gates that only work one way.", "tip": "Switch whenever the other hero is closer, but make sure the right hero crosses each gate.", "world_intro": false, "tags": ["two", "doors"], "new_tags": [], "changes": ["Two one-way gates on the first floor."]}
	},
{
		"name": "Perfect Pair",
		"world": 6,
		"par": 75,
		"moves": 96,
		"time": 285,
		"map": ["###########", "#   ###X  #", "#  $###.  #", "#    &>   #", "# .^###$v##", "#  @###   #", "###########"],
		"floors": [
			{"map": ["###########", "#   ###X  #", "#  $###.  #", "#    &>   #", "# .^###$v##", "#  @###   #", "###########"], "par": 25, "sol": "uuluurdlLLdRRRRRDDLUURUUL"},
			{"map": ["###########", "####   ####", "####   ####", "####$^.####", "#X       &#", "####.>@####", "####$# ####", "#### < ####", "###########"], "par": 25, "sol": "ddlluLLLLLLurrRRuUULDDLLL"},
			{"map": ["###########", "##  ###  @#", "#.. ###   #", "# $ < < & #", "#   ###$  #", "#   ### < #", "###########"], "par": 25, "sol": "ddddllLLuruLlLlLlLlDlUDLU"}
		],
		"intro": {"description": "The pair must cooperate perfectly across three one-way gates.", "tip": "Think about both characters and the return route before pushing.", "world_intro": false, "tags": ["two", "doors"], "new_tags": [], "changes": ["Three one-way gates on the first floor."]}
	},
{
		"name": "Temple of Two",
		"world": 6,
		"par": 137,
		"moves": 172,
		"time": 500,
		"map": ["###########", "####.& ####", "#### v#####", "####   ####", "# X@.     #", "####  $####", "####$  ####", "#### < ####", "###########"],
		"floors": [
			{"map": ["###########", "####.& ####", "#### v#####", "####   ####", "# X@.     #", "####  $####", "####$  ####", "#### < ####", "###########"], "par": 26, "sol": "rdrdrDDDRRuddlluuuuuddlLLl"},
			{"map": ["###########", "#### . ####", "####   ####", "####$ $####", "#         #", "####  >####", "####&.#####", "####X@ ####", "###########"], "par": 27, "sol": "uuuuulddlUrRUUrrrURDlLDDLDD"},
			{"map": ["###########", "#####. ####", "####   ####", "#### . ####", "#    @  &X#", "####$  ####", "####  $####", "####   ####", "###########"], "par": 28, "sol": "dddruudllLLDLUUUDDLLurRurrrr"},
			{"map": ["###########", "# < #### X#", "# $ ###@  #", "#  .$   &.#", "#   ###   #", "#   ###   #", "###########"], "par": 28, "sol": "dlllluulldLLLLLUUrldrrrrrrrD"},
			{"map": ["###########", "#  &$. >  #", "#      $  #", "#####~#####", "#    .    #", "# @$>>.   #", "###########"], "par": 22, "sol": "rrrDRRURRRDLLULDDULLUR"}
		],
		"intro": {"description": "The temple's final test combines two heroes, one-way gates, and a footbridge that collapses the moment you leave it.", "tip": "Remember: Tab switches heroes. Plan who crosses each gate and the footbridge before stepping off either.", "world_intro": false, "tags": ["two", "doors", "crumble"], "new_tags": ["crumble"], "changes": ["Two one-way gates on the first floor.", "The final floor has three one-way gates and a footbridge that crumbles after you leave it."]}
	},
{
		"name": "The Falling Path",
		"world": 7,
		"par": 12,
		"moves": 15,
		"time": 45,
		"map": ["########", "#  ~~ ~#", "#  ~ . #", "#  $$  #", "#   @  #", "#  . ###", "######  "],
		"floors": [
			{"map": ["########", "#  ~~ ~#", "#  ~ . #", "#  $$  #", "#   @  #", "#  . ###", "######  "], "par": 12, "sol": "luruuldddrru"}
		],
		"intro": {"description": "The ancient floor is no longer stable here either, and this time it runs for floor after floor. Some tiles will disappear after you step on them, so every step has a price.", "tip": "Plan your route before pushing: a cracked tile disappears as soon as you step off it.", "world_intro": true, "tags": ["crumble"], "new_tags": [], "changes": []}
	},
{
		"name": "Loose Stones",
		"world": 7,
		"par": 14,
		"moves": 18,
		"time": 50,
		"map": ["  ######", "###    #", "#.  $~ #", "#    $ #", "#~ ~ @.#", "#~    ~#", "########"],
		"floors": [
			{"map": ["  ######", "###    #", "#.  $~ #", "#    $ #", "#~ ~ @.#", "#~    ~#", "########"], "par": 14, "sol": "lurulllrurrrdd"}
		],
		"intro": {"description": "Wind howls through a broken hall. Cracked tiles are scattered between the stones, so choose where you walk.", "tip": "Walk on cracked tiles last when you can, and save solid floor for coming back.", "world_intro": false, "tags": ["crumble"], "new_tags": [], "changes": ["Harder: more cracked tiles than before (5, up from 4)."]}
	},
{
		"name": "Cracked Courtyard",
		"world": 7,
		"par": 16,
		"moves": 20,
		"time": 50,
		"map": ["########", "#~  ~  #", "#   ~$ #", "# .@$~ #", "#  . ~ #", "#    ###", "######  "],
		"floors": [
			{"map": ["########", "#~  ~  #", "#   ~$ #", "# .@$~ #", "#  . ~ #", "#    ###", "######  "], "par": 16, "sol": "uurrddlurrddllul"}
		],
		"intro": {"description": "A ruined courtyard lies ahead. Every cracked tile you leave behind is gone, so avoid cutting off your own path.", "tip": "Look for tiles you will need twice and avoid cracking those.", "world_intro": false, "tags": ["crumble"], "new_tags": [], "changes": []}
	},
{
		"name": "Sandstone Stairs",
		"world": 7,
		"par": 15,
		"moves": 19,
		"time": 50,
		"map": ["########", "#   . ~#", "#@$ ~.~#", "# $ ~  #", "###    #", "  # ~  #", "  ######"],
		"floors": [
			{"map": ["########", "#   . ~#", "#@$ ~.~#", "# $ ~  #", "###    #", "  # ~  #", "  ######"], "par": 15, "sol": "drulurrdldrrdru"}
		],
		"intro": {"description": "Two crates rest on a floor full of cracks. Decide which one to move first.", "tip": "Push the crate that needs the cracked path first, while the path still exists.", "world_intro": false, "tags": ["crumble"], "new_tags": [], "changes": []}
	},
{
		"name": "Sinking Hall",
		"world": 7,
		"par": 16,
		"moves": 20,
		"time": 50,
		"map": [" #######", " #~ ~  #", "##    .#", "#~~~$@ #", "# $    #", "#   .~ #", "########"],
		"floors": [
			{"map": [" #######", " #~ ~  #", "##    .#", "#~~~$@ #", "# $    #", "#   .~ #", "########"], "par": 16, "sol": "dlulurrlllddldrr"}
		],
		"intro": {"description": "The old staircase is half collapsed. You may need to cross the same area twice, so count your tiles.", "tip": "If you are unsure, trace your route with your finger before moving.", "world_intro": false, "tags": ["crumble"], "new_tags": [], "changes": ["Harder: more cracked tiles than before (6, up from 5)."]}
	},
{
		"name": "Dust and Echoes",
		"world": 7,
		"par": 18,
		"moves": 23,
		"time": 55,
		"map": ["######## ", "#~   ~ # ", "#~   $ ##", "#  ~~~  #", "# @$~   #", "# .  ~ .#", "#########"],
		"floors": [
			{"map": ["######## ", "#~   ~ # ", "#~   $ ##", "#  ~~~  #", "# @$~   #", "# .  ~ .#", "#########"], "par": 18, "sol": "rrrrurdululllulddd"}
		],
		"intro": {"description": "A long hall of crumbling slabs. Crates can rest on cracked tiles, but you can only walk over them once.", "tip": "A crate resting on a cracked tile does not break it. Only your steps do.", "world_intro": false, "tags": ["crumble"], "new_tags": [], "changes": ["Harder: more cracked tiles than before (8, up from 6)."]}
	},
{
		"name": "Broken Colonnade",
		"world": 7,
		"par": 16,
		"moves": 20,
		"time": 50,
		"map": ["  #######", "  #   ~ #", "###~  .~#", "#   +~~ #", "#  $$   #", "# ~ ~   #", "#~ ~  ~~#", "#########"],
		"floors": [
			{"map": ["  #######", "  #   ~ #", "###~  .~#", "#   +~~ #", "#  $$   #", "# ~ ~   #", "#~ ~  ~~#", "#########"], "par": 16, "sol": "ldrlldrdruurdruu"}
		],
		"intro": {"description": "Dust fills the air as the ground trembles. More tiles than before are unstable here.", "tip": "Use Undo (Z) freely: it also restores crumbled tiles.", "world_intro": false, "tags": ["crumble"], "new_tags": [], "changes": ["Harder: more cracked tiles than before (11, up from 8)."]}
	},
{
		"name": "Mossy Bridge",
		"world": 7,
		"par": 15,
		"moves": 19,
		"time": 60,
		"map": ["#######  ", "#~    #  ", "# .$$ ###", "# @~   ~#", "#.$.  ~ #", "# ~ ~~ ~#", "#  ~~~  #", "#########"],
		"floors": [
			{"map": ["#######  ", "#~    #  ", "# .$$ ###", "# @~   ~#", "#.$.  ~ #", "# ~ ~~ ~#", "#  ~~~  #", "#########"], "par": 15, "sol": "rdluuurrdlrdrdl"}
		],
		"intro": {"description": "Three crates and many cracks. Plan the route before you move anything.", "tip": "Try to finish on solid floor so you never have to walk back over cracks.", "world_intro": false, "tags": ["crumble"], "new_tags": [], "changes": []}
	},
{
		"name": "Last Footing",
		"world": 7,
		"par": 31,
		"moves": 40,
		"time": 110,
		"map": ["#########", "#~ X~  .#", "#@$~ $ ~#", "#~ ~ ~. #", "# ~ ~~  #", "#~ ~   ~#", "#~~ ~   #", "#########"],
		"floors": [
			{"map": ["#########", "#~ X~  .#", "#@$~ $ ~#", "#~ ~ ~. #", "# ~ ~~  #", "#~ ~   ~#", "#~~ ~   #", "#########"], "par": 19, "sol": "urdldrrrrulurrdlllu"},
			{"map": ["#########", "#.~~~~~ #", "#~$ ~ ~@#", "#~ ~$~ ~#", "# ~~ ~~ #", "#~  .~  #", "#########"], "par": 12, "sol": "lllddululdlu"}
		],
		"intro": {"description": "The old bridge is barely holding, and now it continues onto a second, even more fractured span.", "tip": "Find the tile you must cross twice and make sure it is solid floor.", "world_intro": false, "tags": ["crumble"], "new_tags": [], "changes": ["Now two floors, and the second is even more cracked than the first."]}
	},
{
		"name": "The Collapse",
		"world": 7,
		"par": 31,
		"moves": 39,
		"time": 115,
		"map": ["########  ", "# ~~~~ #  ", "# ~~ ~X###", "#~ .@ ~~ #", "#   $~ ~ #", "#   ~ $ .#", "#  ~~~~  #", "##########"],
		"floors": [
			{"map": ["########  ", "# ~~~~ #  ", "# ~~ ~X###", "#~ .@ ~~ #", "#   $~ ~ #", "#   ~ $ .#", "#  ~~~~  #", "##########"], "par": 17, "sol": "drdrrllldluuruurr"},
			{"map": ["#########", "# ~~~~~ #", "#~$~ ~$ #", "#~ ~@~ ~#", "#~.~ ~.~#", "#  ~~~  #", "#########"], "par": 14, "sol": "uullddurrrurdd"}
		],
		"intro": {"description": "The final test of the ruins now runs two floors deep. Much of the floor is unstable, so plan your whole route first.", "tip": "One wrong move can trap you. Think two pushes ahead.", "world_intro": false, "tags": ["crumble"], "new_tags": [], "changes": ["Now two floors deep for the ruins' final test, each floor more unstable than the last."]}
	},
{
		"name": "First Portal",
		"world": 8,
		"par": 78,
		"moves": 99,
		"time": 255,
		"map": ["#########", "#  .   1#", "# 1     #", "# X # $ #", "# $ # @ #", "#   # . #", "#########"],
		"floors": [
			{"map": ["#########", "#  .   1#", "# 1     #", "# X # $ #", "# $ # @ #", "#   # . #", "#########"], "par": 21, "sol": "luurdduuurlddrdruuudl"},
			{"map": ["#########", "#     @X#", "# 1  $$ #", "# ##    #", "#1 .    #", "#.      #", "#########"], "par": 28, "sol": "dulddurddllrrrdlllllulurrrrr"},
			{"map": ["#######  ", "#     ###", "#$ #  @ #", "#  #  $ #", "#1 #. 1 #", "#.      #", "#########"], "par": 29, "sol": "dululllddlduruulddrddrrrrrull"}
		],
		"intro": {"description": "Magical portals link distant places. Step into one and come out of its twin.", "tip": "Walk onto a portal to appear at its twin.", "world_intro": true, "tags": ["portal"], "new_tags": ["portal"], "changes": []}
	},
{
		"name": "Through the Gap",
		"world": 8,
		"par": 112,
		"moves": 141,
		"time": 355,
		"map": ["#########", "#.X     #", "#1 ## $ #", "#       #", "#  1  $@#", "# .     #", "#########"],
		"floors": [
			{"map": ["#########", "#.X     #", "#1 ## $ #", "#       #", "#  1  $@#", "# .     #", "#########"], "par": 26, "sol": "lluuurdddrdllllrrulullluru"},
			{"map": ["#########", "#.      #", "#1 #$   #", "#X      #", "# 1   $ #", "# .   @ #", "#########"], "par": 22, "sol": "uuurulllllrrdddrdlluld"},
			{"map": ["#########", "#       #", "# $     #", "# 1 .## #", "# . 1 $@#", "#    X ##", "######## "], "par": 24, "sol": "llrruuulllllldrurdldrldr"},
			{"map": ["#########", "#       #", "#@$  1$ #", "#     ###", "#.  .   #", "#     1 #", "#########"], "par": 40, "sol": "rrurrrrdlullddrdrrdlulldrullluuurrrdduul"}
		],
		"intro": {"description": "A pair of portals. Step into one and you appear at the other.", "tip": "A portal only works if its twin tile is free.", "world_intro": false, "tags": ["portal"], "new_tags": [], "changes": []}
	},
{
		"name": "Linked Worlds",
		"world": 8,
		"par": 82,
		"moves": 103,
		"time": 265,
		"map": ["#########", "#    1  #", "#   $@$ #", "#1     2#", "#2.  .###", "#      X#", "#########"],
		"floors": [
			{"map": ["#########", "#    1  #", "#   $@$ #", "#1     2#", "#2.  .###", "#      X#", "#########"], "par": 22, "sol": "llulddlrduldluldlddrrr"},
			{"map": ["######## ", "# 2$@.1##", "# ##   .#", "#   1   #", "# $    2#", "#     X #", "#########"], "par": 24, "sol": "rrllldrrrdruudrrrrdrrddd"},
			{"map": ["#########", "#     1 #", "# $ 2   #", "#   2   #", "#@$ ### #", "##  1.. #", " ########"], "par": 36, "sol": "urulurrrrdllddrrldulluuulurrrrdllddr"}
		],
		"intro": {"description": "Crates can use portals too. Push one in and watch it appear at the twin.", "tip": "Pushing a crate into a portal sends it to the twin portal.", "world_intro": false, "tags": ["portal"], "new_tags": [], "changes": ["Harder: more portal pairs than before (2, up from 1)."]}
	},
{
		"name": "Upside Down",
		"world": 8,
		"par": 111,
		"moves": 141,
		"time": 355,
		"map": [" ########", " # X    #", "## II$  #", "#  ###. #", "# . I $@#", "#   I   #", "#########"],
		"floors": [
			{"map": [" ########", " # X    #", "## II$  #", "#  ###. #", "# . I $@#", "#   I   #", "#########"], "par": 21, "sol": "lllldlluururrrurdulll"},
			{"map": ["#########", "#       #", "#   I$  #", "# XII#$ #", "#.  I#@ #", "# .   ###", "#######  "], "par": 37, "sol": "ruullluldddrdluuurrrrddlurulllllulddr"},
			{"map": ["#########", "#  . .  #", "#  #I   #", "#  #II  #", "#  I$ $ #", "#     @X#", "#########"], "par": 25, "sol": "uuudddlluuuruldrrrulddddr"},
			{"map": ["#########", "#       #", "# . I   #", "# #@$II #", "#.# I $ #", "#       #", "#########"], "par": 28, "sol": "ddrrruurulllllrddrurullulldd"}
		],
		"intro": {"description": "Strange purple tiles reverse your controls while you stand on them.", "tip": "A warning appears whenever your controls become inverted.", "world_intro": false, "tags": ["invert"], "new_tags": ["invert"], "changes": []}
	},
{
		"name": "Mirror Moves",
		"world": 8,
		"par": 82,
		"moves": 104,
		"time": 265,
		"map": ["######## ", "#X  I  # ", "# # I$ ##", "#@$II#I #", "#  I.   #", "#      .#", "#########"],
		"floors": [
			{"map": ["######## ", "#X  I  # ", "# # I$ ##", "#@$II#I #", "#  I.   #", "#      .#", "#########"], "par": 24, "sol": "rrurdururdddldruuuulllll"},
			{"map": ["#########", "#   X.  #", "# $III  #", "# #I#I$ #", "# #I# @ #", "# # # . #", "#########"], "par": 25, "sol": "luullulldrrrrurrdlddululu"},
			{"map": ["#########", "#.  I   #", "# ###I@ #", "# .I#I$ #", "# $I#I  #", "#   #   #", "#########"], "par": 33, "sol": "ulllllddddruluuurrrrdddruurulllll"}
		],
		"intro": {"description": "Inverted tiles fill the room. Up becomes down and left becomes right.", "tip": "Step off the inverted tiles to get normal controls back.", "world_intro": false, "tags": ["invert"], "new_tags": [], "changes": ["Harder: more inverted tiles than before (6, up from 4)."]}
	},
{
		"name": "Backwards Walk",
		"world": 8,
		"par": 138,
		"moves": 174,
		"time": 445,
		"map": ["#########", "# $ I  .#", "# #@$IX.#", "# IIII# #", "#  III$ #", "##  .   #", " ########"],
		"floors": [
			{"map": ["#########", "# $ I  .#", "# #@$IX.#", "# IIII# #", "#  III$ #", "##  .   #", " ########"], "par": 27, "sol": "urdddrrdruudllulllluurrrrrd"},
			{"map": ["#########", "#   I . #", "# II.I  #", "# I###$$#", "#X$II#I.#", "# @ I   #", "#########"], "par": 26, "sol": "rrrruuurdlddlllluulurrlddl"},
			{"map": ["#########", "# X I   #", "# @$II$ #", "#.$I.I###", "# I###  #", "#  III .#", "#########"], "par": 39, "sol": "dururdurrrdlldlluurdldldldrrrrrlllluuuu"},
			{"map": ["#########", "#  .@$  #", "# I.### #", "#I.IIIII#", "#  I#$$ #", "#  I#   #", "#########"], "par": 46, "sol": "lddrrrrddlurullllulldrdrurrrddlurulllrrrruulll"}
		],
		"intro": {"description": "The distortion grows stronger. Stay calm and think in reverse.", "tip": "While inverted, press the opposite direction.", "world_intro": false, "tags": ["invert"], "new_tags": [], "changes": ["Harder: more inverted tiles than before (9, up from 6)."]}
	},
{
		"name": "Warped Space",
		"world": 8,
		"par": 83,
		"moves": 106,
		"time": 265,
		"map": ["##########", "# X 1    #", "#      $ #", "# . #I   #", "#   II   #", "#@$  I####", "# 1 .    #", "##########"],
		"floors": [
			{"map": ["##########", "# X 1    #", "#      $ #", "# . #I   #", "#   II   #", "#@$  I####", "# 1 .    #", "##########"], "par": 25, "sol": "rdrrrddrdllllldludddurlll"},
			{"map": [" #########", " # .     #", "##     $1#", "#   XI ###", "#  @$II  #", "# #  I  1#", "#   .    #", "##########"], "par": 25, "sol": "drrrrrluldddrdlluldluuudr"},
			{"map": ["##########", "#1       #", "# #  $@  #", "# #   #  #", "# # III  #", "# $1 I  .#", "#       .#", "##########"], "par": 33, "sol": "ulddddllduldluuuudddrrrrrrllldrrr"}
		],
		"intro": {"description": "Portals and inverted tiles share the same room.", "tip": "Decide which way you really want to move before stepping in.", "world_intro": false, "tags": ["portal", "invert"], "new_tags": [], "changes": []}
	},
{
		"name": "Twisted Gateways",
		"world": 8,
		"par": 117,
		"moves": 148,
		"time": 365,
		"map": ["##########", "# .    X #", "#   2I $@#", "# ##I#I  #", "#  I1#I$1#", "#    #I  #", "#  .2    #", "##########"],
		"floors": [
			{"map": ["##########", "# .    X #", "#   2I $@#", "# ##I#I  #", "#  I1#I$1#", "#    #I  #", "#  .2    #", "##########"], "par": 30, "sol": "lllrddrddllludddduuduurullrrrr"},
			{"map": ["##########", "#      @ #", "# ###I $ #", "#   #I1  #", "#  $III  #", "#    I.X #", "#  21. 2 #", "##########"], "par": 23, "sol": "ddrdlulullurrddlddlddrd"},
			{"map": ["##########", "#.      1#", "# #.     #", "# # #II  #", "# # @$I  #", "# 12III$ #", "#   X2   #", "##########"], "par": 33, "sol": "druuurullllrddddrruuurullllrdddld"},
			{"map": ["##########", "#        #", "# $##.   #", "#  ##2I 1#", "#  I#II$@#", "# 2. I ###", "#    I1#  ", "########  "], "par": 31, "sol": "luuullllldddrdrruurrdluluddrdll"}
		],
		"intro": {"description": "Portals can send you into the middle of an inverted zone.", "tip": "Inversion only affects movement, never the menu buttons.", "world_intro": false, "tags": ["portal", "invert"], "new_tags": [], "changes": ["Harder: more portal pairs than before (2, up from 1).", "Harder: more inverted tiles than before (6, up from 4)."]}
	},
{
		"name": "Reality Break",
		"world": 8,
		"par": 109,
		"moves": 138,
		"time": 345,
		"map": ["##########", "# .    $ #", "#2   I X.#", "#$ 1III  #", "#  I$#I#I#", "# ##@#I  #", "#.   I 12#", "##########"],
		"floors": [
			{"map": ["##########", "# .    $ #", "#2   I X.#", "#$ 1III  #", "#  I$#I#I#", "# ##@#I  #", "#.   I 12#", "##########"], "par": 37, "sol": "uluuruuuulllllddrddduuulrrrrlddrruulu"},
			{"map": ["##########", "#. 1   X.#", "#1$ $$I  #", "#  ##@#  #", "#. ####II#", "#  III#I #", "#22 II   #", "##########"], "par": 39, "sol": "ululdruruurlddudrrrulldlldlurrrrrrdrulu"},
			{"map": ["##########", "#.   I   #", "#  ##$I1 #", "# #I$@$  #", "# #II##I #", "#  2I2I .#", "#   1I .##", "######### "], "par": 33, "sol": "udruruddddlluurrrruudrdduuullllll"}
		],
		"intro": {"description": "The dimension is breaking apart, and every trick returns at once.", "tip": "Take it one step at a time.", "world_intro": false, "tags": ["portal", "invert"], "new_tags": [], "changes": ["Harder: more inverted tiles than before (9, up from 6)."]}
	},
{
		"name": "Crumbling Clock",
		"world": 8,
		"par": 109,
		"moves": 130,
		"time": 350,
		"map": ["#########", "# @ ~.  #", "# $  ~$ #", "# X ### #", "# ~~    #", "#. ~ ~  #", "#########"],
		"floors": [
			{"map": ["#########", "# @ ~.  #", "# $  ~$ #", "# X ### #", "# ~~    #", "#. ~ ~  #", "#########"], "par": 40, "sol": "ldrlddrruulldddrrrurrruulllllurrllldddur", "limit": 47},
			{"map": ["#########", "#    .  #", "#   ~.~ #", "#~~  #~ #", "#@$ ~$ ##", "#   X  # ", "######## "], "par": 32, "sol": "rdruuuddrrdruurululldllurrlddddr", "limit": 38},
			{"map": ["#########", "#~  ~X  #", "#   .~  #", "# .@~ ~ #", "#  $$#  #", "## ~~#  #", " #~~ # ~#", " ########"], "par": 18, "sol": "ldddrruuldlurruruu", "limit": 22},
			{"map": ["#########", "#      ~#", "# ~ .~ ~#", "#  ~  $ #", "# # . ~ #", "# ~  ~$##", "# ~  ~@# ", "######## "], "par": 19, "sol": "uluuurrdlldlurrrdll", "limit": 23}
		],
		"intro": {"description": "Here everything you learned comes together. Crumbling tiles meet strict move limits.", "tip": "Plan for both the crumbling tiles and the move limit.", "world_intro": true, "tags": ["crumble", "limit"], "new_tags": [], "changes": ["Harder: the move limit is tighter than before."]}
	},
{
		"name": "Timed Collapse",
		"world": 9,
		"par": 87,
		"moves": 106,
		"time": 305,
		"map": ["#######  ", "#X  ~ ###", "# ## ~$@#", "# . ~~~ #", "#    .$~#", "#~      #", "#########"],
		"floors": [
			{"map": ["#######  ", "#X  ~ ###", "# ## ~$@#", "# . ~~~ #", "#    .$~#", "#~      #", "#########"], "par": 27, "sol": "llulddrdldrrruldlluldluluuu", "limit": 33},
			{"map": ["#######  ", "#~  ~ ###", "#@$~ #  #", "#   ~#~.#", "#X~~ # $#", "#     . #", "#########"], "par": 30, "sol": "rurdddrdrrrudllluullddrrrllllu", "limit": 36},
			{"map": ["#######  ", "#     #  ", "#~   ~###", "#  ~ ~@.#", "# #.~~$ #", "# #~$ ~ #", "#  ~ X~~#", "#########"], "par": 18, "sol": "lllddrrrdruulllddr", "limit": 22},
			{"map": ["  #######", "### ~~  #", "#@$ ~~~~#", "#$  ~ ~.#", "#  ~ ~ ~#", "#.  #   #", "#     ~ #", "#########"], "par": 12, "sol": "dduurrrrrurd", "limit": 15}
		],
		"intro": {"description": "Cracked tiles and a tight move limit across several floors.", "tip": "A cracked tile can never be used twice, so route carefully.", "world_intro": false, "tags": ["crumble", "limit"], "new_tags": [], "changes": ["Harder: more cracked tiles than before (7, up from 6)."]}
	},
{
		"name": "Last Seconds",
		"world": 9,
		"par": 91,
		"moves": 105,
		"time": 315,
		"map": ["#######  ", "#~~   #  ", "# ~# $###", "#  #~  .#", "#  #~ $+#", "#~ X~  ~#", "#########"],
		"floors": [
			{"map": ["#######  ", "#~~   #  ", "# ~# $###", "#  #~  .#", "#  #~ $+#", "#~ X~  ~#", "#########"], "par": 31, "sol": "dlululuurddrddllurruluulllddddr", "limit": 35},
			{"map": ["#########", "# ~ ~  .#", "#  X    #", "#@$~~ .~#", "#~   #$~#", "#~   # ~#", "#########"], "par": 27, "sol": "druulurrrrddrrddluuluurdlll", "limit": 31},
			{"map": [" ########", " # ~  ~~#", "## ~  .~#", "#~ ~#   #", "#~~~~$  #", "# X.  $@#", "#  ~ ~~ #", "#########"], "par": 15, "sol": "dluuuldrdllulld", "limit": 18},
			{"map": ["#########", "# ~    ~#", "#~   ~$~#", "#  ###@~#", "#  ~.~$ #", "###~    #", "  # ~ . #", "  #######"], "par": 18, "sol": "dduuruuldddrdlldlu", "limit": 21}
		],
		"intro": {"description": "The last collapse. Every tile counts, and so does every move.", "tip": "Count your remaining moves before every push.", "world_intro": false, "tags": ["crumble", "limit"], "new_tags": [], "changes": ["Harder: more cracked tiles than before (8, up from 7).", "Harder: the move limit is tighter than before."]}
	},
{
		"name": "Portal Paradox",
		"world": 9,
		"par": 135,
		"moves": 169,
		"time": 400,
		"map": ["#########", "#       #", "#  II1$ #", "#1 I$#  #", "#.  @I X#", "#.      #", "#########"],
		"floors": [
			{"map": ["#########", "#       #", "#  II1$ #", "#1 I$#  #", "#.  @I X#", "#.      #", "#########"], "par": 28, "sol": "rrurululldddrdllluuuldudrddr"},
			{"map": ["  #######", "###  .  #", "#  11   #", "# I.III #", "# $ $# X#", "# @  #  #", "#########"], "par": 28, "sol": "ulurddrruluruduurldrrdllrrdr"},
			{"map": ["#########", "#      .#", "# #     #", "# # X   #", "# #III  #", "#1  I  $#", "#   .1$@#", "#########"], "par": 44, "sol": "lulldlllurruuuullddduuurrddddrrrdlrruuuudlll"},
			{"map": ["#########", "# . .   #", "#   I   #", "#  III  #", "# 1### 1#", "###@$ $ #", "  #     #", "  #######"], "par": 35, "sol": "rdrruuuurullllddldddlllurdruuuurull"}
		],
		"intro": {"description": "Portals and inverted controls twist the world around you.", "tip": "Keep track of which tiles invert your controls.", "world_intro": false, "tags": ["portal", "invert"], "new_tags": [], "changes": []}
	},
{
		"name": "Inverted Gates",
		"world": 9,
		"par": 106,
		"moves": 134,
		"time": 345,
		"map": ["#########", "#.  I $ #", "#  III  #", "# I$@1. #", "#  #I   #", "###1  X #", "  #######"],
		"floors": [
			{"map": ["#########", "#.  I $ #", "#  III  #", "# I$@1. #", "#  #I   #", "###1  X #", "  #######"], "par": 26, "sol": "urrrulllllddrurddrdluurddr"},
			{"map": ["#########", "# X I 1 #", "#. .II  #", "# ###I$@#", "#  I1$  #", "#   I   #", "#########"], "par": 26, "sol": "dlurulllllrurrrdruurullull"},
			{"map": ["#########", "#..     #", "#  @$  X#", "#  II   #", "# II##  #", "#  I1I$ #", "#1      #", "#########"], "par": 34, "sol": "urrdllddddrrruurullllluddluurrrrrr"},
			{"map": ["#########", "#       #", "#  1$   #", "#   ### #", "# I$II .#", "#. @II  #", "##  I1  #", " ########"], "par": 20, "sol": "drrddrdlldrrrrrrurdd"}
		],
		"intro": {"description": "Portals drop you straight into inverted zones.", "tip": "A portal can drop you inside an inverted zone.", "world_intro": false, "tags": ["portal", "invert"], "new_tags": [], "changes": ["Harder: more inverted tiles than before (6, up from 4)."]}
	},
{
		"name": "The Chaser",
		"world": 9,
		"par": 150,
		"moves": 190,
		"time": 465,
		"map": ["#########", "#       #", "#@$  LL$#", "#    X  #", "###   ..#", "  #   E #", "  #######"],
		"floors": [
			{"map": ["#########", "#       #", "#@$  LL$#", "#    X  #", "###   ..#", "  #   E #", "  #######"], "par": 23, "sol": "rrurddudldrrluuurrrddll"},
			{"map": ["#########", "#X L   E#", "#  L    #", "#   $ ###", "### @   #", "  #. .$ #", "  #######"], "par": 30, "sol": "duruuldlduddrrurrdlullulduluul"},
			{"map": ["#########", "# E   . #", "#       #", "# $ # X #", "#   # $ #", "#   #.@ #", "#  L L  #", "#########"], "par": 34, "sol": "dududuruldluuuludlddlulurrrurdddur"},
			{"map": ["#########", "#       #", "#@$  X  #", "#L      #", "# L   ###", "#     . #", "#.    $E#", "#########"], "par": 30, "sol": "udrurdddurddrrrdudlllllurrruuu"},
			{"map": ["#########", "#      E#", "# L.    #", "#       #", "#     $ #", "#$#   L #", "#+#   ###", "#######  "], "par": 33, "sol": "uuudurruullddddurrdruurrrdllldluu"}
		],
		"intro": {"description": "A new danger appears: the chaser follows you and moves after your moves.", "tip": "The chaser moves after every second move of yours. Keep your distance.", "world_intro": false, "tags": ["lava", "chaser"], "new_tags": ["chaser"], "changes": []}
	},
{
		"name": "Burning Pursuit",
		"world": 9,
		"par": 98,
		"moves": 124,
		"time": 330,
		"map": ["#########", "#   L  L#", "#E$  # .#", "#  L  $ #", "#   . @ #", "#  X    #", "#########"],
		"floors": [
			{"map": ["#########", "#   L  L#", "#E$  # .#", "#  L  $ #", "#   . @ #", "#  X    #", "#########"], "par": 22, "sol": "dulurdrulllululddldrrd"},
			{"map": ["#########", "#   L   #", "#E .    #", "#X #  L #", "#L$  $. #", "#    @ ##", "######## "], "par": 26, "sol": "llluudrrrduduuulludulldrdl"},
			{"map": ["#########", "#       #", "#  .X   #", "#   $@  #", "# #  .  #", "#E$  L  #", "#L  L   #", "#########"], "par": 30, "sol": "uulldduullddddrdruuurdrruuldul"},
			{"map": ["#########", "#.    $ #", "# L#    #", "#   . @ #", "#     $ #", "#     L #", "#LE     #", "#########"], "par": 20, "sol": "udrdlldluruurrulllll"}
		],
		"intro": {"description": "The chaser hunts you through a field of lava.", "tip": "Crates block the chaser, and so does lava.", "world_intro": false, "tags": ["lava", "chaser"], "new_tags": [], "changes": ["Harder: more lava tiles than before (3, up from 2)."]}
	},
{
		"name": "Two Colors, Two Heroes",
		"world": 9,
		"par": 83,
		"moves": 107,
		"time": 335,
		"map": ["#########", "#&      #", "#   # r #", "#   #R@X#", "#   # g #", "#  G    #", "#########"],
		"floors": [
			{"map": ["#########", "#&      #", "#   # r #", "#   #R@X#", "#   # g #", "#  G    #", "#########"], "par": 18, "sol": "drRRRRRDDlrdlludlR"},
			{"map": ["#########", "# &   X #", "#GR     #", "#     ###", "#g    r@#", "#     ###", "#######  "], "par": 17, "sol": "lllldluuddluuRRRR"},
			{"map": ["#########", "#   G   #", "#   r@  #", "#R ## g #", "#       #", "#X    ###", "#&    #  ", "#######  "], "par": 17, "sol": "ddruurulldllluldU"},
			{"map": ["#########", "# R   r@#", "#   ##  #", "#      G#", "#       #", "#&X  g  #", "#     ###", "#######  "], "par": 18, "sol": "lllldddddrruulurrR"},
			{"map": ["#########", "#      &#", "#  G    #", "# g    R#", "# @ r   #", "# #     #", "#       #", "#########"], "par": 13, "sol": "ulurddrrrrdru"}
		],
		"intro": {"description": "Two heroes and colored crates, working together.", "tip": "Switch heroes to keep both safe from trouble.", "world_intro": false, "tags": ["colors", "two"], "new_tags": [], "changes": []}
	},
{
		"name": "Rainbow Pair",
		"world": 9,
		"par": 75,
		"moves": 96,
		"time": 320,
		"map": ["#########", "#&      #", "# X  R# #", "#  g@ # #", "#G  r ###", "#     #  ", "#######  "],
		"floors": [
			{"map": ["#########", "#&      #", "# X  R# #", "#  g@ # #", "#G  r ###", "#     #  ", "#######  "], "par": 13, "sol": "ldrdruulllDDu"},
			{"map": ["######## ", "#   X  ##", "#   g@r #", "#  G#R  #", "#   #   #", "#&      #", "#########"], "par": 17, "sol": "urdrdlullUUUURRDu"},
			{"map": ["#########", "#      &#", "#       #", "# r    X#", "# @ R G #", "#   # g #", "#   #   #", "#########"], "par": 15, "sol": "lurrurdrdddruDD"},
			{"map": ["#########", "#       #", "#      @#", "# ###gXr#", "#       #", "###    R#", "  #&G   #", "  #######"], "par": 16, "sol": "dduulldddrdluuur"},
			{"map": ["  #######", "  #   @ #", "###   g #", "#    G  #", "# r##   #", "#    R  #", "#&      #", "#########"], "par": 14, "sol": "drdlUUURDLDRRR"}
		],
		"intro": {"description": "Color matching with both heroes, floor after floor.", "tip": "Match colors first, then bring a hero to the stairs.", "world_intro": false, "tags": ["colors", "two"], "new_tags": [], "changes": []}
	},
{
		"name": "The Last Gate",
		"world": 9,
		"par": 111,
		"moves": 141,
		"time": 390,
		"map": ["#########", "#       #", "# #+  $ #", "# #$ ~> #", "#v   .X #", "# ~~ E ~#", "#########"],
		"floors": [
			{"map": ["#########", "#       #", "# #+  $ #", "# #$ ~> #", "#v   .X #", "# ~~ E ~#", "#########"], "par": 23, "sol": "urrrrdudlulddldluddrrru"},
			{"map": ["#########", "#  ~. > #", "#~ $@ $ #", "#.   ####", "###  >XE#", "  #    ~#", "  #######"], "par": 26, "sol": "dlururrrdllllluldurrdddrrr"},
			{"map": ["#########", "#<~~    #", "#~v$@#  #", "#~ . #  #", "#  ~ #  #", "#~$~X  ##", "#~E .  # ", "######## "], "par": 21, "sol": "ududuldrldlddldrruurd"},
			{"map": ["#########", "#  @  ~ #", "#  $X ###", "#~~  .  #", "# ^ $vE #", "# . ~~###", "#   ~~#  ", "#######  "], "par": 20, "sol": "dudldrrdlddrrulluruu"},
			{"map": ["#########", "#. E    #", "#    ##~#", "# ~ ~~  #", "#~$ v$@~#", "#    ~  #", "#~^.    #", "#########"], "par": 21, "sol": "ududulddrdllululdluuu"}
		],
		"intro": {"description": "One-way doors, crumbling tiles and the chaser, all in one level.", "tip": "Doors and cracked tiles are both one-way. Plan carefully.", "world_intro": false, "tags": ["crumble", "doors", "chaser"], "new_tags": [], "changes": []}
	},
{
		"name": "GRIDLOCK",
		"world": 9,
		"par": 104,
		"moves": 132,
		"time": 330,
		"map": ["  #######", "###   . #", "#  $@   #", "#1###   #", "#  X    #", "#1    E&#", "#########"],
		"floors": [
			{"map": ["  #######", "###   . #", "#  $@   #", "#1###   #", "#  X    #", "#1    E&#", "#########"], "par": 25, "sol": "UULLuDdDrLrLdLLURRRRuDDLL"},
			{"map": ["#########", "#& E    #", "# 1 1 ###", "#.      #", "#     $@#", "#     X #", "#########"], "par": 15, "sol": "luDRDDDRUllDllR"},
			{"map": ["#######  ", "# @   #  ", "# $   ###", "#1 X    #", "# 1##  &#", "#  .   E#", "#########"], "par": 17, "sol": "lULLULLLdDrDdLDRr"},
			{"map": ["#########", "#     E&#", "#     . #", "# 1 X ###", "# $ 1   #", "# @     #", "#########"], "par": 28, "sol": "uDrUrDdUrDuUuDdUlDuUrDrUrDdl"},
			{"map": ["#########", "#     @ #", "# ### $ #", "#     1 #", "#&     1#", "#. E   ##", "######## "], "par": 19, "sol": "rdlUUURRRRDDDRDLLLL"}
		],
		"intro": {"description": "The final level. Two heroes, portals and the chaser, across five floors.", "tip": "You have everything you need. Good luck.", "world_intro": false, "tags": ["two", "portal", "chaser"], "new_tags": [], "changes": []}
	}
]

static func world_of(index: int) -> int:
	return int(DATA[index]["world"])

static func world_first(world: int) -> int:
	return int(WORLDS[world]["first"]) - 1

static func world_last(world: int) -> int:
	return int(WORLDS[world]["last"]) - 1

static func floor_count(index: int) -> int:
	return DATA[index]["floors"].size()
