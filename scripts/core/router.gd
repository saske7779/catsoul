extends Node
## Router — transiciones de escena con fundido a negro (autoload).

const SPLASH_PATH := "res://scenes/splash.tscn"
const MENU_PATH := "res://scenes/main_menu.tscn"
const WORLD_PATH := "res://scenes/world.tscn"
const DUNGEON_PATH := "res://scenes/dungeon.tscn"
const HOUSE_PATH := "res://scenes/house.tscn"
const SHOP_PATH := "res://scenes/shop.tscn"
const INVENTORY_PATH := "res://scenes/inventory.tscn"
const SETTINGS_PATH := "res://scenes/settings.tscn"
const CREDITS_PATH := "res://scenes/credits.tscn"
const RESULTS_PATH := "res://scenes/results.tscn"

const FADE_COLOR := Color(0.055, 0.04, 0.095, 1.0)

var payload: Dictionary = {}
var _layer: CanvasLayer
var _fade: ColorRect
var _busy: bool = false


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "FadeLayer"
	_layer.layer = 128
	add_child(_layer)
	_fade = ColorRect.new()
	_fade.name = "Fade"
	_fade.color = FADE_COLOR
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.modulate.a = 0.0


func is_busy() -> bool:
	return _busy


func fade_in(duration: float = 0.45) -> void:
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	_fade.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE


func change_scene(path: String, new_payload: Dictionary = {}) -> void:
	if _busy:
		return
	_busy = true
	payload = new_payload
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	if _fade.modulate.a < 0.99:
		var tw := create_tween()
		tw.tween_property(_fade, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)
		await tw.finished
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Router: no se pudo cambiar a %s (error %d)" % [path, err])
	await get_tree().process_frame
	await get_tree().process_frame
	await _fade_cover_out()


func change_scene_packed(packed: PackedScene, new_payload: Dictionary = {}) -> void:
	if _busy or packed == null:
		return
	_busy = true
	payload = new_payload
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	if _fade.modulate.a < 0.99:
		var tw := create_tween()
		tw.tween_property(_fade, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)
		await tw.finished
	var err := get_tree().change_scene_to_packed(packed)
	if err != OK:
		push_error("Router: no se pudo cambiar de escena empaquetada (error %d)" % err)
	await get_tree().process_frame
	await get_tree().process_frame
	await _fade_cover_out()


func _fade_cover_out() -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, 0.38).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
