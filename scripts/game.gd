extends Control
## Il giro di gioco: mappa → scontro → mappa. Eventi e soste sono segnaposto.

const MapData := preload("res://scripts/map_data.gd")
const MapScreen := preload("res://scripts/map_screen.gd")
const Config := preload("res://scripts/config.gd")
const Roster := preload("res://scripts/roster.gd")
const SelectMenu := preload("res://scripts/select_menu.gd")
const COMBAT_SCENE := preload("res://main.tscn")

var data: MapData
var map: MapScreen
var combat: Control
var fade: ColorRect
var player_hp := 0
var player_max_hp := 0
var pending_node := -1
## La squadra scelta a inizio discesa.
var character := Roster.DEFAULT_CHARACTER
var vehicle := Roster.DEFAULT_VEHICLE
var menu: SelectMenu


func _ready() -> void:
	map = MapScreen.new()
	map.data = MapData.new()
	add_child(map)
	map.node_chosen.connect(_on_node_chosen)
	fade = ColorRect.new()
	fade.color = Color("0b0e2a")
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.modulate.a = 0.0
	add_child(fade)
	# La squadra si sceglie prima di ogni discesa.
	menu = SelectMenu.new()
	menu.choose_fight = false
	menu.confirmed.connect(_on_team_confirmed)
	add_child(menu)
	move_child(menu, fade.get_index())
	data = MapData.new()
	data.generate(randi())
	map.set_data(data)
	new_run()


## Ogni discesa comincia dalla scelta della squadra.
func new_run() -> void:
	map.busy = true
	menu.character = character
	menu.vehicle = vehicle
	menu.rebuild()
	menu.visible = true


func _on_team_confirmed(character_id: String, vehicle_id: String, _face: String) -> void:
	character = character_id
	vehicle = vehicle_id
	menu.visible = false
	player_max_hp = Roster.max_hp(character, vehicle)
	data = MapData.new()
	data.generate(randi())
	player_hp = player_max_hp
	map.set_data(data)
	map.busy = false
	_sync_map()


func _sync_map() -> void:
	map.player_hp = player_hp
	map.player_max_hp = player_max_hp


func _on_node_chosen(id: int) -> void:
	pending_node = id
	match str(data.nodes[id]["type"]):
		"rail":
			_start_combat("rail")
		"foot", "boss":
			_start_combat("foot")
		"event":
			map.show_notice("EVENTO", "Segnaposto: qui ci sarà un evento esterno,\\nda risolvere col secondo mazzo.", "PROSEGUI", func() -> void: map.busy = false)
		"rest":
			map.show_notice("SOSTA", "Segnaposto: qui ci si fermerà\\na riprendere fiato.", "RIPARTI", func() -> void: map.busy = false)


func _start_combat(scenario: String) -> void:
	await _fade_to(1.0)
	map.visible = false
	combat = COMBAT_SCENE.instantiate()
	combat.set("embedded", true)
	combat.set("scenario", scenario)
	combat.set("character", character)
	combat.set("vehicle", vehicle)
	combat.set("start_hp", player_hp)
	add_child(combat)
	move_child(combat, fade.get_index())
	combat.connect("combat_finished", _on_combat_finished)
	await _fade_to(0.0)


func _on_combat_finished(victory: bool, hp: int) -> void:
	await _fade_to(1.0)
	combat.queue_free()
	combat = null
	map.visible = true
	if not victory:
		player_hp = 0
		_sync_map()
		await _fade_to(0.0)
		map.show_notice("LA DISCESA FINISCE QUI", "Il carrello si ferma. Un altro lavoratore\\nprenderà il tuo posto.", "RICOMINCIA", new_run)
		return
	player_hp = hp
	_sync_map()
	await _fade_to(0.0)
	map.busy = false
	if str(data.nodes[pending_node]["type"]) == "boss":
		map.show_notice("FONDO RAGGIUNTO", "Segnaposto: qui si passerà allo strato successivo.", "NUOVA DISCESA", new_run)


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", alpha, 0.35)
	await tween.finished
