extends Control
## Un luogo della mappa: infermeria (cura), banco da lavoro (potenziare una
## carta), deposito (reliquia), rimessa (potenziare il mezzo). A sinistra la
## scena 3D con personaggio e mezzo, a destra le scelte. Griglia a 480x270.

const Run := preload("res://scripts/run.gd")
const Roster := preload("res://scripts/roster.gd")
const CardDB := preload("res://scripts/card_db.gd")
const CardView := preload("res://scripts/card_view.gd")
const InfoBox := preload("res://scripts/info_box.gd")
const PlateButton := preload("res://scripts/plate_button.gd")
const LineButton := preload("res://scripts/line_button.gd")
const Site3D := preload("res://scripts/site3d.gd")
const MapData := preload("res://scripts/map_data.gd")
const POST := preload("res://shaders/pixel_post.gdshader")
const Palette := preload("res://scripts/palette.gd")
const UI := preload("res://scripts/ui.gd")
const Sound := preload("res://scripts/sound.gd")

## Si lascia il luogo e si torna alla mappa.
signal finished

const WINDOW := Rect2(6, 26, 300, 214)
const PANEL := Rect2(310, 26, 164, 214)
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
## Vero dopo aver fatto la scelta: resta solo da ripartire.
var done := false
var result := ""
var picking := false
var face := "rail"

var _viewport: SubViewport
var _scene: Site3D
var _dynamic: Control
var _picker_layer: Control
var _info: InfoBox
## Righe sotto ogni pulsante: [testo, y, colore].
var _notes: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var inner := WINDOW.grow(-1.0)
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(inner.size)
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	_scene = Site3D.new()
	_scene.site = site
	_scene.character = run.character
	_scene.vehicle = run.vehicle
	_scene.pixel_height = inner.size.y
	_viewport.add_child(_scene)
	var screen := TextureRect.new()
	screen.texture = _viewport.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.position = inner.position
	screen.size = inner.size
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var post := ShaderMaterial.new()
	post.shader = POST
	Palette.apply(post)
	screen.material = post
	add_child(screen)
	_dynamic = _layer()
	_picker_layer = _layer()
	_picker_layer.draw.connect(_draw_picker)
	_info = InfoBox.new()
	_info.visible = false
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.z_index = 20
	add_child(_info)
	rebuild()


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
	var leave := _button("RIPARTI", Rect2(400, 244, 74, 22), _dynamic)
	leave.sound = "confirm"
	leave.pressed.connect(func() -> void: finished.emit())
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


# --- Le scelte ---------------------------------------------------------------

func _finish(text: String) -> void:
	done = true
	result = text
	picking = false
	_scene.cheer()
	Sound.play("notice")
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
	draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), UI.BLACK)
	draw_rect(Rect2(0, 23, UI.SCREEN.x, 1), UI.FAINT)
	var type: Dictionary = MapData.TYPES[site]
	UI.pixel_icon(self, type["icon"], Vector2(8, 7), 1.0, {"x": type["color"], "o": Color(type["color"]).lightened(0.3)})
	UI.mono_text(self, 22, 15, str(type["name"]), UI.BONE, UI.MONO, false)
	var hp := "VITA %d/%d" % [run.hp, run.max_hp()]
	UI.mono_text(self, UI.SCREEN.x - 8.0 - UI.mono_width(hp), 15, hp, UI.BONE, UI.MONO, false)
	draw_rect(WINDOW, UI.DIM)
	UI.frame_box(self, PANEL, UI.FAINT, UI.BLACK)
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
	UI.text(self, small, Rect2(8, 250, 380, 9), carried if carried != "" else "NIENTE DI RACCOLTO, PER ORA.", UI.SMALL, UI.DIM,
		HORIZONTAL_ALIGNMENT_LEFT)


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
