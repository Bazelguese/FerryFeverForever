extends Control
## Il giro di gioco: mappa → scontro o luogo → mappa. Gli eventi veri, da
## risolvere col secondo mazzo, sono ancora segnaposto.

const MapData := preload("res://scripts/map_data.gd")
const MapScreen := preload("res://scripts/map_screen.gd")
const Config := preload("res://scripts/config.gd")
const Roster := preload("res://scripts/roster.gd")
const SelectMenu := preload("res://scripts/select_menu.gd")
const Workshop := preload("res://scripts/workshop.gd")
const WebBridge := preload("res://scripts/web_bridge.gd")
const WorkshopData := preload("res://scripts/workshop_data.gd")
const Sound := preload("res://scripts/sound.gd")
const Run := preload("res://scripts/run.gd")
const SiteSets := preload("res://scripts/site_sets.gd")
const SiteScreen := preload("res://scripts/site_screen.gd")
const COMBAT_SCENE := preload("res://main.tscn")

var data: MapData
var map: MapScreen
var combat: Control
var fade: ColorRect
var player_hp := 0
var player_max_hp := 0
var pending_node := -1
## Quello che la squadra si porta dietro nella discesa.
var run := Run.new()
var site: SiteScreen
## La squadra scelta a inizio discesa.
var character := Roster.DEFAULT_CHARACTER
var vehicle := Roster.DEFAULT_VEHICLE
var menu: SelectMenu
## L'officina, quando è aperta. Da lì si può provare uno scontro: alla fine si
## torna in officina invece che sulla mappa.
var workshop: Workshop
var testing := false
## Acceso solo quando il gioco gira dentro la pagina web dell'officina.
var web_bridge: WebBridge


func _ready() -> void:
	map = MapScreen.new()
	map.data = MapData.new()
	add_child(map)
	map.node_chosen.connect(_on_node_chosen)
	fade = ColorRect.new()
	fade.color = Color("08060c")
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.modulate.a = 0.0
	add_child(fade)
	# La squadra si sceglie prima di ogni discesa.
	menu = SelectMenu.new()
	menu.choose_fight = false
	menu.show_workshop = true
	menu.confirmed.connect(_on_team_confirmed)
	menu.workshop_requested.connect(_open_workshop)
	add_child(menu)
	move_child(menu, fade.get_index())
	data = MapData.new()
	data.generate(randi())
	map.set_data(data)
	new_run()
	if WebBridge.wanted():
		web_bridge = WebBridge.new()
		web_bridge.game = self
		add_child(web_bridge)


## Ogni discesa comincia dalla scelta della squadra.
func new_run() -> void:
	map.busy = true
	menu.character = character
	menu.vehicle = vehicle
	menu.rebuild()
	menu.visible = true
	Sound.ambience("menu")


func _on_team_confirmed(character_id: String, vehicle_id: String, _face: String) -> void:
	character = character_id
	vehicle = vehicle_id
	menu.visible = false
	run = Run.new()
	run.start(character, vehicle)
	player_max_hp = run.max_hp()
	data = MapData.new()
	data.generate(randi())
	player_hp = player_max_hp
	map.set_data(data)
	map.busy = false
	_sync_map()
	Sound.ambience("map")


func _open_workshop() -> void:
	character = menu.character
	vehicle = menu.vehicle
	# L'officina è uno strumento di lavoro: lì dentro non suona nulla.
	Sound.ambience("")
	await _fade_to(1.0)
	Sound.enabled = false
	menu.visible = false
	workshop = Workshop.new()
	workshop.character = character
	workshop.vehicle = vehicle
	add_child(workshop)
	move_child(workshop, fade.get_index())
	workshop.closed.connect(_close_workshop)
	workshop.test_requested.connect(_test_set)
	await _fade_to(0.0)


func _close_workshop() -> void:
	await _fade_to(1.0)
	workshop.queue_free()
	workshop = null
	# Le vetrine del menu rifanno i modelli, con i ritocchi appena fatti.
	menu.refresh_models()
	menu.visible = true
	Sound.enabled = true
	Sound.ambience("menu")
	await _fade_to(0.0)


## Per la pagina web: l'officina si apre subito, senza menu e senza pannello.
func open_workshop_for_web() -> Workshop:
	Sound.ambience("")
	Sound.enabled = false
	menu.visible = false
	workshop = Workshop.new()
	workshop.character = character
	workshop.vehicle = vehicle
	workshop.web_mode = true
	add_child(workshop)
	move_child(workshop, fade.get_index())
	return workshop


## Per la pagina web: uno scontro di prova con i modelli come sono adesso.
func test_fight(scenario: String) -> void:
	if testing or workshop == null:
		return
	testing = true
	character = workshop.character
	vehicle = workshop.vehicle
	run = Run.new()
	run.start(character, vehicle)
	player_max_hp = Roster.max_hp(character, vehicle)
	player_hp = player_max_hp
	workshop.visible = false
	Sound.enabled = true
	_start_combat(scenario)


## Per la pagina web: interrompe lo scontro di prova e torna in officina.
func stop_test() -> void:
	if testing and combat != null and not _stopping:
		_stopping = true
		await _on_combat_finished(false, 0)
		_stopping = false


var _stopping := false


## Prova di uno scontro dall'officina, con la scenografia appena salvata.
func _test_set(set_name: String) -> void:
	testing = true
	character = workshop.character
	vehicle = workshop.vehicle
	run = Run.new()
	run.start(character, vehicle)
	player_max_hp = Roster.max_hp(character, vehicle)
	player_hp = player_max_hp
	workshop.visible = false
	# Lo scontro di prova invece si sente, come quelli veri.
	Sound.enabled = true
	var base := str(WorkshopData.load_set(set_name)["base"])
	if SiteSets.is_site(base):
		_open_site(base, set_name)
	else:
		_start_combat(base, set_name)


func _sync_map() -> void:
	map.player_hp = player_hp
	map.player_max_hp = player_max_hp
	map.carried = run.summary()


func _on_node_chosen(id: int) -> void:
	pending_node = id
	match str(data.nodes[id]["type"]):
		"rail":
			_start_combat("rail", WorkshopData.pick_set("rail", id), Config.pick_encounter("rail", id))
		"foot":
			_start_combat("foot", WorkshopData.pick_set("foot", id), Config.pick_encounter("foot", id))
		"boss":
			_start_combat("foot", WorkshopData.pick_set("boss", id), Config.BOSS_ENCOUNTER)
		"event":
			map.show_notice("EVENTO", "Segnaposto: qui ci sarà un evento esterno,\\nda risolvere col secondo mazzo.", "PROSEGUI", func() -> void: map.busy = false)
		"rest", "forge", "relic", "garage":
			_open_site(str(data.nodes[id]["type"]), WorkshopData.pick_set(str(data.nodes[id]["type"]), id))


## Entra in un luogo: infermeria, banco da lavoro, deposito o rimessa.
## "scene_set": la scenografia dell'officina da usare, "" per quella di partenza.
func _open_site(type: String, scene_set: String = "") -> void:
	await _fade_to(1.0)
	map.visible = false
	run.hp = player_hp
	site = SiteScreen.new()
	site.run = run
	site.site = type
	site.scene_set = scene_set
	add_child(site)
	move_child(site, fade.get_index())
	site.finished.connect(_close_site)
	Sound.ambience("menu")
	await _fade_to(0.0)


func _close_site() -> void:
	await _fade_to(1.0)
	site.queue_free()
	site = null
	# Dopo una prova dall'officina si torna in officina.
	if testing:
		testing = false
		workshop.visible = true
		Sound.enabled = false
		Sound.ambience("")
		await _fade_to(0.0)
		return
	player_hp = run.hp
	player_max_hp = run.max_hp()
	_sync_map()
	map.visible = true
	Sound.ambience("map")
	await _fade_to(0.0)
	map.busy = false


## "scene_set": la scenografia dell'officina da usare, "" per la scena di partenza.
## "encounter": lo scontro (Config.ENCOUNTERS), "" per quello di partenza.
func _start_combat(scenario: String, scene_set: String = "", encounter: String = "") -> void:
	await _fade_to(1.0)
	map.visible = false
	combat = COMBAT_SCENE.instantiate()
	combat.set("embedded", true)
	combat.set("scenario", scenario)
	combat.set("character", character)
	combat.set("vehicle", vehicle)
	combat.set("start_hp", player_hp)
	combat.set("run_deck", run.deck)
	combat.set("bonus_speed", run.bonus_speed)
	combat.set("bonus_max_hp", run.bonus_max_hp)
	combat.set("bonus_impact", run.bonus_impact)
	combat.set("scene_set", scene_set)
	combat.set("encounter", encounter)
	add_child(combat)
	move_child(combat, fade.get_index())
	combat.connect("combat_finished", _on_combat_finished)
	await _fade_to(0.0)


func _on_combat_finished(victory: bool, hp: int) -> void:
	await _fade_to(1.0)
	if combat == null:
		return  # già chiuso: una prova interrotta mentre finiva da sola
	combat.queue_free()
	combat = null
	# La mappa torna visibile anche dopo una prova dall'officina: lì resta
	# coperta dall'officina, ma serve quando poi si comincia una discesa.
	map.visible = true
	Sound.ambience("map")
	if testing:
		testing = false
		workshop.visible = true
		Sound.enabled = false
		Sound.ambience("")
		await _fade_to(0.0)
		return
	if not victory:
		player_hp = 0
		_sync_map()
		await _fade_to(0.0)
		map.show_notice("LA DISCESA FINISCE QUI", "Il carrello si ferma. Un altro lavoratore\\nprenderà il tuo posto.", "RICOMINCIA", new_run)
		return
	run.after_victory(hp)
	player_hp = run.hp
	_sync_map()
	await _fade_to(0.0)
	map.busy = false
	if str(data.nodes[pending_node]["type"]) == "boss":
		map.show_notice("FONDO RAGGIUNTO", "Segnaposto: qui si passerà allo strato successivo.", "NUOVA DISCESA", new_run)


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", alpha, 0.35)
	await tween.finished
