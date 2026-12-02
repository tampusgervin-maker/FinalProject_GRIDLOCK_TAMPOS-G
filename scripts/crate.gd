extends Node2D
## A single crate. The game gives it the textures of the current world.

const TEX_NORMAL: Texture2D = preload("res://assets/crate.png")
const TEX_DONE: Texture2D = preload("res://assets/crate_done.png")

var tex_normal: Texture2D = TEX_NORMAL
var tex_done: Texture2D = TEX_DONE
var on_target := false

@onready var sprite: Sprite2D = $Sprite


func setup(normal: Texture2D, done: Texture2D) -> void:
    if normal != null:
        tex_normal = normal
    if done != null:
        tex_done = done
    set_on_target(on_target)


func set_on_target(value: bool) -> void:
    on_target = value
    sprite.texture = tex_done if value else tex_normal
