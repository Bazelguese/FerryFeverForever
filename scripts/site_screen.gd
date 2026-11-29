extends Control
## Un luogo della mappa: infermeria (cura), banco da lavoro (potenziare una
## carta), deposito (reliquia), rimessa (potenziare il mezzo). Dietro c'è la
## scena 3D con personaggio e mezzo, a destra le scelte. Griglia a 480x270.
##
## La scena è una scenografia dell'officina (site_sets.gd): quella assegnata
## al nodo, oppure quella di partenza del luogo.

const Run := preload("res://scripts/run.gd")
const Roster := preload("res://scripts/roster.gd")
const CardDB := preload("res://scripts/card_db.gd")
const CardView := preload("res://scripts/card_view.gd")
const InfoBox := preload("res://scripts/info_box.gd")
const PlateButton := preload("res://scripts/plate_button.gd")
const LineButton := preload("res://scripts/line_button.gd")
const Stage3D := preload("res://scripts/stage3d.gd")
const SiteSets := preload("res://scripts/site_sets.gd")
const WorkshopData := preload("res://scripts/workshop_data.gd")
const MapData := preload("res://scripts/map_data.gd")
const POST := preload("res://shaders/pixel_post.gdshader")
const Palette := preload("res://scripts/palette.gd")
const UI := preload("res://scripts/ui.gd")
const Sound := preload("res://scripts/sound.gd")

## Si lascia il luogo e si torna alla mappa.
signal finished

const BAR_H := 24.0
const PANEL := Rect2(316, 24, 164, 246)
const PICKER := Rect2(4, 36, 472, 198)

## Cosa si legge entrando in ciascun luogo.
const INTRO := {
	"rest": "Una brandina, un flebo, qualcuno che sa ricucire. Ci si ferma a riprendere fiato.",
	"forge": "Un banco, una morsa e gli attrezzi giusti. Una carta del mazzo può uscirne migliore.",
	"relic": "Scaffali di roba dimenticata dalla compagnia. Qualcosa vale la pena di portarselo via.",
	"garage": "Il mezzo sale sul paranco. C'è tempo e materiale per una sola modifica.",
}

var run: Run
var site := "rest"
## La scenografia dell'officina da usare; "" per quella di partenza del luogo.
var scene_set := ""
## Vero dopo aver fatto la scelta: resta solo da ripartire.
var done := false
var result := ""
var picking := false
## Vero da quando si è premuto per ripartire: il personaggio sta tornando al mezzo.
var _leaving := false
var face := "rail"

var _viewport: SubViewport
var stage: Stage3D
var _screen: Sprite2D
var _flash: ColorRect
var _dynamic: Control
var _picker_layer: Control
var _info: InfoBox
## Righe sotto ogni pulsante: [testo, y, colore].
var _notes: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_viewport = SubViewport.new()
	_viewport.size = Stage3D.RENDER_SIZE
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	stage = Stage3D.new()
	stage.process_priority = -10
	_viewport.add_child(stage)
	_screen = Sprite2D.new()
	_screen.texture = _viewport.get_texture()
	_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_screen.centered = false
	_screen.position = -Stage3D.MARGIN
	var post := ShaderMaterial.new()
	post.shader = POST
	Palette.apply(post)
	_screen.material = post
	_screen.show_behind_parent = true
	add_child(_screen)
	var data: Dictionary = WorkshopData.load_set(scene_set) if scene_set != "" else {}
	if str(data.get("base", "")) != site:
		data = SiteSets.default_set(site)
	stage.set_team(run.character, run.vehicle)
	stage.set_scenario(site)
	stage.apply_set(data)
	# Con una sola inquadratura la scena sta ferma; con più d'una fa il suo giro.
	stage.still = (data.get("shots", []) as Array).size() < 2
	stage.view_shift = Vector2(-PANEL.size.x / 2.0, BAR_H / 2.0)
	stage.restart_tour()
	# Arriva a piedi dal mezzo, appena la scena compare.
	stage.play_walk_in(0.35)
	# Il lampo quando si sceglie qualcosa.
	_flash = ColorRect.new()
	_flash.color = Color(UI.BONE, 0.0)
	_flash.size = Vector2(PANEL.position.x, UI.SCREEN.y)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_dynamic = _layer()
	_picker_layer = _layer()
	_picker_layer.draw.connect(_draw_picker)
	_info = InfoBox.new()
	_info.visible = false
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.z_index = 20
	add_child(_info)
	rebuild()


func _process(_delta: float) -> void:
	_screen.position = -Stage3D.MARGIN + stage.pixel_offset
	(_screen.material as ShaderMaterial).set_shader_parameter("cell", stage.snap_cell)


func _layer() -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func rebuild() -> void:
	for layer: Control in [_dynamic, _picker_layer]:
		for child in layer.get_children():
			child.queue_free()
	_info.visible = false
	_notes.clear()
	var y := PANEL.position.y + 62.0
	if not done:
		match site:
			"rest":
				var amount := run.heal_amount()
				var heal := _choice("FATTI CURARE", y, _heal)
				heal.disabled = amount <= 0
				_note("Recuperi %d vita." % amount if amount > 0 else "Sei già in piena salute.", y)
			"forge":
				var pick := _choice("SCEGLI UNA CARTA", y, _open_picker.bind(true))
				pick.disabled = run.upgradable().is_empty()
				_note("Migliorano entrambe le facce." if not pick.disabled else "Non c'è più niente da potenziare.", y)
			"relic":
				var id := run.offered_relic()
				_choice("PRENDI", y, _take_relic.bind(id))
				_note("%s: %s" % [Run.RELICS[id]["name"], Run.RELICS[id]["text"]], y)
			"garage":
				for kind: String in Run.VEHICLE_UPGRADE_ORDER:
					var upgrade: Dictionary = Run.VEHICLE_UPGRADES[kind]
					_choice(str(upgrade["name"]).to_upper(), y, _upgrade_vehicle.bind(kind))
					var now := run.vehicle_stat(kind)
					_note("%s: %d > %d" % [upgrade["label"], now, now + int(upgrade["amount"])], y)
					y += 42.0
	var leave := _button("RIPARTI", Rect2(PANEL.end.x - 80.0, PANEL.end.y - 28.0, 74, 22), _dynamic)
	leave.sound = "confirm"
	leave.pressed.connect(_leave)
	if picking:
		_build_picker()
	queue_redraw()
	_picker_layer.queue_redraw()


## Un pulsante di scelta nel pannello di destra.
func _choice(text: String, y: float, action: Callable) -> PlateButton:
	var button := _button(text, Rect2(PANEL.position.x + 6.0, y, PANEL.size.x - 12.0, 19), _dynamic)
	button.pressed.connect(action)
	return button


func _note(text: String, y: float, color: Color = UI.DIM) -> void:
	_notes.append([text, y + 22.0, color])


func _button(text: String, rect: Rect2, layer: Control) -> PlateButton:
	var button: PlateButton = LineButton.create(text)
	button.position = rect.position
	button.size = rect.size
	layer.add_child(button)
	return button


## Si riparte: il personaggio torna al mezzo, poi si lascia il luogo.
func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	for child in _dynamic.get_children():
		if child is PlateButton:
			(child as PlateButton).disabled = true
	var wait := stage.play_walk_out()
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
	finished.emit()


# --- Le scelte ---------------------------------------------------------------

func _finish(text: String) -> void:
	done = true
	result = text
	picking = false
	_flash.color.a = 0.5
	create_tween().tween_property(_flash, "color:a", 0.0, 0.5)
	Sound.play("notice")
	stage.play_cheer()
	rebuild()


func _heal() -> void:
	_finish("Recuperi %d vita." % run.heal())


func _take_relic(id: String) -> void:
	run.add_relic(id)
	_finish("Hai preso: %s." % Run.RELICS[id]["name"])


func _upgrade_vehicle(kind: String) -> void:
	var upgrade: Dictionary = Run.VEHICLE_UPGRADES[kind]
	run.upgrade_vehicle(kind)
	_finish("%s: %s ora vale %d." % [upgrade["name"], str(upgrade["label"]).to_lower(), run.vehicle_stat(kind)])


func _open_picker(open: bool) -> void:
	picking = open
	rebuild()


func _pick_face(id: String) -> void:
	face = id
	rebuild()


func _on_card_chosen(view: Control) -> void:
	var id: String = (view as CardView).card_id
	var before := CardDB.face_name(id, face)
	var after := run.upgrade_card(id)
	if after == "":
		return
	_finish("%s diventa %s." % [before, CardDB.face_name(after, face)])


## Sotto il puntatore si legge la carta com'è dopo il potenziamento.
func _on_card_hover(view: Control, inside: bool) -> void:
	if not inside:
		_info.visible = false
		return
	var card := view as CardView
	_info.show_card(CardDB.upgraded_id(card.card_id), face, Rect2(card.position, CardView.SIZE))


func _build_picker() -> void:
	# Blocca i pulsanti che stanno sotto.
	var shade := ColorRect.new()
	shade.color = Color(UI.BLACK, 0.8)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picker_layer.add_child(shade)
	shade.show_behind_parent = true
	var ids := run.upgradable()
	var room := PICKER.size.x - 12.0
	var step := floorf(minf(CardView.SIZE.x + 2.0, (room - CardView.SIZE.x) / maxf(1.0, ids.size() - 1.0)))
	var left := roundf(PICKER.position.x + (PICKER.size.x - (ids.size() - 1) * step - CardView.SIZE.x) / 2.0)
	var top := PICKER.position.y + 62.0
	for i in ids.size():
		var view := CardView.new()
		_picker_layer.add_child(view)
		view.setup(ids[i], face)
		view.rest_position = Vector2(left + i * step, top)
		view.position = view.rest_position
		view.chosen.connect(_on_card_chosen)
		view.hover_changed.connect(_on_card_hover)
	for i in 2:
		var id: String = ["rail", "foot"][i]
		var button := _button(str(CardDB.SCENARIO_LABELS[id]).to_upper(), Rect2(PICKER.position.x + 250.0 + i * 66.0, PICKER.position.y + 5.0, 62, 19),
			_picker_layer)
		button.muted = id != face
		button.pressed.connect(_pick_face.bind(id))
	var close := _button("ANNULLA", Rect2(PICKER.end.x - 62, PICKER.end.y - 24, 56, 19), _picker_layer)
	close.sound = "close"
	close.pressed.connect(_open_picker.bind(false))


# --- Disegno -----------------------------------------------------------------

func _draw() -> void:
	var small := UI.small()
	# La scena sta dietro: sopra, la fascia in alto e il pannello delle scelte.
	draw_rect(Rect2(0, 0, UI.SCREEN.x, BAR_H), UI.BLACK)
	draw_rect(Rect2(0, 23, UI.SCREEN.x, 1), UI.FAINT)
	var type: Dictionary = MapData.TYPES[site]
	UI.pixel_icon(self, type["icon"], Vector2(8, 7), 1.0, {"x": type["color"], "o": Color(type["color"]).lightened(0.3)})
	UI.mono_text(self, 22, 15, str(type["name"]), UI.BONE, UI.MONO, false)
	var hp := "VITA %d/%d" % [run.hp, run.max_hp()]
	UI.mono_text(self, UI.SCREEN.x - 8.0 - UI.mono_width(hp), 15, hp, UI.BONE, UI.MONO, false)
	draw_rect(PANEL, UI.BLACK)
	draw_rect(Rect2(PANEL.position.x, PANEL.position.y, 1, PANEL.size.y), UI.FAINT)
	var x := PANEL.position.x + 6.0
	var w := PANEL.size.x - 12.0
	var y := _paragraph(str(INTRO[site]), x, PANEL.position.y + 5.0, w, UI.BONE)
	draw_rect(Rect2(x, PANEL.position.y + 54.0, w, 1), UI.FAINT)
	if done:
		_paragraph(result, x, PANEL.position.y + 62.0, w, UI.AMBER)
	for entry: Array in _notes:
		_paragraph(str(entry[0]), x, float(entry[1]), w, entry[2])
	# In basso: quello che la squadra ha con sé.
	var carried := run.summary()
	if carried == "":
		carried = "NIENTE DI RACCOLTO, PER ORA."
	var tag := Rect2(4, 257, UI.width(small, carried, UI.SMALL) + 8.0, 10)
	draw_rect(tag, Color(UI.BLACK, 0.8))
	UI.text(self, small, tag, carried, UI.SMALL, UI.DIM)


func _draw_picker() -> void:
	if not picking:
		return
	var small := UI.small()
	UI.frame_box(_picker_layer, PICKER, UI.DIM, UI.BLACK)
	UI.mono_text(_picker_layer, PICKER.position.x + 8.0, PICKER.position.y + 18.0, "Quale carta potenzi?", UI.BONE, UI.MONO, false)
	UI.text(_picker_layer, small, Rect2(PICKER.position + Vector2(160, 5), Vector2(86, 18)), "FACCIA MOSTRATA", UI.SMALL, UI.DIM,
		HORIZONTAL_ALIGNMENT_RIGHT)
	UI.text(_picker_layer, small, Rect2(PICKER.position.x + 8.0, PICKER.end.y - 22.0, 380, 9),
		"PASSA SOPRA UNA CARTA PER LEGGERE COM'È DOPO IL POTENZIAMENTO. CLICCA PER SCEGLIERLA.", UI.SMALL, UI.BONE,
		HORIZONTAL_ALIGNMENT_LEFT)
	UI.text(_picker_layer, small, Rect2(PICKER.position.x + 8.0, PICKER.end.y - 13.0, 380, 9),
		"SE NE HAI PIÙ COPIE, NE MIGLIORA UNA SOLA. I NUMERI SONO SEGNAPOSTO.", UI.SMALL, UI.DIM, HORIZONTAL_ALIGNMENT_LEFT)


## Testo su più righe; restituisce la y dopo l'ultima.
func _paragraph(text: String, x: float, y: float, w: float, color: Color) -> float:
	var small := UI.small()
	for line in UI.wrap(small, text.to_upper(), UI.SMALL, w):
		UI.text(self, small, Rect2(x, y, w, 9), line, UI.SMALL, color, HORIZONTAL_ALIGNMENT_LEFT)
		y += 8.0
	return y
