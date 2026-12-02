extends RefCounted
## Visual identity of each world: textures, tile set, particles, music and sound pitch.

const TILE := 64

const TILE_NAMES: Array[String] = [
    "floor", "wall", "target", "crumble", "hole", "door_up", "door_right", "door_down", "door_left",
    "lava", "portal_1", "portal_2", "portal_3", "invert", "exit_closed", "exit_open",
    "target_r", "target_g", "target_b", "target_y"
]

const TILE_FOR_SYMBOL := {
    "~": "crumble", "^": "door_up", ">": "door_right", "v": "door_down", "<": "door_left",
    "L": "lava", "1": "portal_1", "2": "portal_2", "3": "portal_3", "I": "invert"
}

const MUSIC_PITCH := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
## Reordered to follow the rearranged world order (world index -> pitch).
const SFX_PITCH := [1.0, 1.3, 0.75, 1.0, 0.7, 0.9, 1.1, 0.85, 1.2, 0.8]

static var _cache := {}


static func load_tex(path: String) -> Texture2D:
    if _cache.has(path):
        return _cache[path]
    var tex: Texture2D = null
    if ResourceLoader.exists(path):
        tex = load(path) as Texture2D
    _cache[path] = tex
    return tex


## Texture of a named tile for a world (worlds have their own floor, wall, crate, target).
static func tile_texture(world: int, name: String) -> Texture2D:
    match name:
        "floor", "wall", "target":
            return load_tex("res://assets/worlds/w%d_%s.png" % [world, name])
        "crate", "crate_done":
            return load_tex("res://assets/worlds/w%d_%s.png" % [world, name])
        "bg":
            return load_tex("res://assets/worlds/w%d_bg.png" % world)
        "player":
            return load_tex("res://assets/player.png")
        _:
            return load_tex("res://assets/mech/%s.png" % name)


## Builds the TileSet for a world. Returns {"tileset": TileSet, "ids": {tile name: source id}}.
static func build_tileset(world: int) -> Dictionary:
    var tileset := TileSet.new()
    tileset.tile_size = Vector2i(TILE, TILE)
    var ids := {}
    for tile_name in TILE_NAMES:
        var texture := tile_texture(world, tile_name)
        if texture == null:
            continue
        var source := TileSetAtlasSource.new()
        source.texture = texture
        source.texture_region_size = Vector2i(TILE, TILE)
        source.create_tile(Vector2i.ZERO)
        ids[tile_name] = tileset.add_source(source)
    return {"tileset": tileset, "ids": ids}


static func music_path(world: int) -> String:
    if world <= 0:
        return "res://audio/delosound-roblox-minecraft-fortnite-video-game-music-447254.mp3"
    return "res://audio/world_%d.wav" % world


## Atmosphere particles for a world. `size` is the play area in pixels.
static func make_fx(world: int, size: Vector2) -> CPUParticles2D:
    var fx := CPUParticles2D.new()
    fx.name = "WorldFX"
    fx.z_index = 20
    fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
    fx.emission_rect_extents = size / 2.0
    fx.position = size / 2.0
    fx.local_coords = true
    fx.direction = Vector2(0, -1)
    fx.spread = 25.0
    fx.gravity = Vector2.ZERO
    fx.amount = 26
    fx.lifetime = 6.0
    fx.initial_velocity_min = 6.0
    fx.initial_velocity_max = 22.0
    fx.scale_amount_min = 2.0
    fx.scale_amount_max = 4.0
    var color := Color("ffd9a0")
    # Cases follow the rearranged world order: dungeon, kingdom, sealed passage,
    # trial, lava, dark, twin, ruins (moved here, floors added), portal, ultimate.
    match world:
        0: # dungeon: drifting dust lit by torches
            color = Color(1.0, 0.8, 0.55, 0.5)
        1: # kingdom: sparkles
            color = Color(1.0, 0.7, 0.95, 0.8)
            fx.amount = 36
            fx.scale_amount_max = 5.0
        2: # sealed passage: sparks off the iron doors
            color = Color(1.0, 0.85, 0.35, 0.7)
            fx.amount = 14
            fx.initial_velocity_max = 40.0
        3: # trial: teal motes
            color = Color(0.4, 1.0, 0.9, 0.6)
        4: # lava: rising embers
            color = Color(1.0, 0.5, 0.15, 0.85)
            fx.amount = 40
            fx.initial_velocity_min = 20.0
            fx.initial_velocity_max = 60.0
            fx.lifetime = 4.0
        5: # dark: violet drifts
            color = Color(0.7, 0.5, 1.0, 0.5)
            fx.amount = 20
        6: # twin: golden light
            color = Color(1.0, 0.85, 0.4, 0.6)
        7: # ruins: falling sand (now a late-game, multi-floor world)
            color = Color(0.9, 0.78, 0.5, 0.55)
            fx.direction = Vector2(0.3, 1)
            fx.gravity = Vector2(0, 14)
        8: # portal: cyan energy
            color = Color(0.4, 0.95, 1.0, 0.7)
            fx.amount = 40
            fx.spread = 180.0
        9: # ultimate: red and gold sparks
            color = Color(1.0, 0.4, 0.3, 0.8)
            fx.amount = 44
            fx.initial_velocity_max = 50.0
    var ramp := Gradient.new()
    ramp.colors = PackedColorArray([Color(color, 0.0), color, Color(color, 0.0)])
    ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
    fx.color_ramp = ramp
    return fx
