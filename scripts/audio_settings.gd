extends Node
## Autoload "AudioSettings": master / music / effects volume and mute.
## Values are saved in their own file, so starting a New Game never resets them.
## Music and effects play on their own buses ("Music", "SFX") that feed the Master bus.

signal changed

const SETTINGS_PATH := "user://gridlock_settings.cfg"
const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"

## Linear volumes from 0.0 (silent) to 1.0 (full).
var master_volume := 1.0
var music_volume := 0.5
var sfx_volume := 0.8
var muted := false


func _ready() -> void:
	_ensure_bus(MUSIC_BUS)
	_ensure_bus(SFX_BUS)
	load_settings()
	apply()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.get_bus_count() - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_changed()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_changed()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_changed()


func set_muted(value: bool) -> void:
	muted = value
	_changed()


func _changed() -> void:
	apply()
	save_settings()
	changed.emit()


func apply() -> void:
	_apply_bus("Master", master_volume)
	_apply_bus(MUSIC_BUS, music_volume)
	_apply_bus(SFX_BUS, sfx_volume)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), muted)


func _apply_bus(bus_name: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	var db := -80.0 if linear <= 0.001 else linear_to_db(linear)
	AudioServer.set_bus_volume_db(index, db)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "muted", muted)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = clampf(float(cfg.get_value("audio", "master", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	muted = bool(cfg.get_value("audio", "muted", muted))
