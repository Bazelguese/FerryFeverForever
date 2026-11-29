extends Control
## L'officina: si regolano i modelli e si compongono le scenografie degli
## scontri, guardando la scena vera del gioco. Griglia a 480x270.
##
## Due banchi:
## - MODELLI: insieme (scala, posto), pezzi, colori, pose. Dati in
##   dati/modelli/<id>.json, applicati da model_tweaks.gd.
## - SCENOGRAFIE: oggetti di scena, attori, telecamera, luce. Dati in
##   dati/scenografie/<nome>.json, applicati da stage3d.gd (apply_set).
##
## Nella scena: sinistro seleziona e trascina, destro gira, rotella scala.

const Stage3D := preload("res://scripts/stage3d.gd")
const Kit := preload("res://scripts/kit.gd")
const Data := preload("res://scripts/workshop_data.gd")
const Tweaks := preload("res://scripts/model_tweaks.gd")
const SetProps := preload("res://scripts/set_props.gd")
const SiteSets := preload("res://scripts/site_sets.gd")
const Widgets := preload("res://scripts/workshop_widgets.gd")
const Roster := preload("res://scripts/roster.gd")
const Config := preload("res://scripts/config.gd")
const PlateButton := preload("res://scripts/plate_button.gd")
const POST := preload("res://shaders/pixel_post.gdshader")
const UI := preload("res://scripts/ui.gd")
const HudView := preload("res://scripts/hud_view.gd")
const Palette := preload("res://scripts/palette.gd")

signal closed
## Per la pagina web (web_bridge.gd): un ritocco fatto nella scena, e un pezzo
## scelto con un clic (col posto del suo colore nella tavolozza del modello).
signal model_touched
signal part_picked(index: int, color_index: int)
## Chiede a chi gestisce il gioco di provare uno scontro con questa scenografia.
signal test_requested(set_name: String)

const BAR_H := 15.0
const PANEL := Rect2(336, 15, 144, 255)
const PX := 340.0
const PW := 136.0
const ROW := 9.0
const BTN := 11.0

## I colori dei mattoni (kit.gd), da scegliere con un clic.
const PALETTE := [Kit.NAVY, Kit.IRON, Kit.RUBBER, Kit.STEEL_DARK, Kit.STEEL, Kit.SHIELD, Kit.TEAL, Kit.CLOTH_DARK, Kit.CLOTH,
	Kit.CONCRETE, Kit.ROCK, Kit.ROCK_LIGHT, Kit.FLOOR, Kit.FLESH_DARK, Kit.FLESH, Kit.MAW, Kit.CORAL, Kit.RUST_DARK, Kit.RUST,
	Kit.WOOD_DARK, Kit.WOOD, Kit.LEATHER, Kit.GOLD, Kit.YELLOW, Kit.LAMP, Kit.SKIN, Kit.BONE, Kit.CREAM, Color.WHITE, Color.BLACK]

const PALETTE_NAMES := ["NOTTE", "FERRO", "GOMMA", "ACCIAIO SCURO", "ACCIAIO", "AZZURRO", "VERDE ACQUA", "STOFFA SCURA",
	"STOFFA", "CEMENTO", "ROCCIA", "ROCCIA CHIARA", "PAVIMENTO", "VIOLA SCURO", "VIOLA", "ROSSO", "CORALLO", "RUGGINE SCURA",
	"RUGGINE", "LEGNO SCURO", "LEGNO", "CUOIO", "ORO", "GIALLO", "LAMPADA", "PELLE", "OSSO", "CREMA", "BIANCO", "NERO"]

## Come si inquadra ogni modello: [scenario, altezza del punto guardato, altezza inquadrata].
const FRAMING := {
	"junkiddo": ["foot", 0.9, 3.2], "junking": ["foot", 1.3, 4.4],
	"atsniffer42b": ["rail", 1.1, 5.6], "turbodiesel69": ["rail", 1.1, 5.6],
	"trivella": ["rail", 1.6, 7.2], "esattore": ["rail", 1.6, 7.0], "predone": ["rail", 1.2, 4.6],
	"granchio": ["rail", 1.2, 5.0], "sfera": ["rail", 1.4, 5.0], "ragno": ["rail", 1.8, 8.0],
	"mostro": ["foot", 2.2, 7.6], "custode": ["foot", 1.8, 6.4], "larva": ["foot", 0.5, 3.0],
}
## Numeri dell'animazione regolabili, per tipo di modello: [chiave, nome, minimo, massimo, partenza].
const ANIMS := {
	"character": [["step", "PASSO", 0.0, 1.0, 0.25], ["bounce", "SALTELLO", 0.0, 4.0, 1.0]],
	"vehicle": [["bob", "SOBBALZO", 0.0, 4.0, 1.0], ["sway", "ROLLIO", 0.0, 4.0, 1.0]],
	"trivella": [["bob", "SOBBALZO", 0.0, 4.0, 1.0], ["spin", "PUNTA", 0.0, 4.0, 1.0], ["lunge", "AFFONDO", 0.0, 6.0, 3.0]],
	"mostro": [["breath", "RESPIRO", 0.0, 4.0, 1.0], ["tendrils", "TENTACOLI", 0.0, 4.0, 1.0], ["lunge", "AFFONDO", 0.0, 6.0, 2.6],
		["swipe", "ARTIGLIATA", 0.0, 3.0, 1.3]],
	"esattore": [["bob", "SOBBALZO", 0.0, 4.0, 1.0], ["lunge", "AFFONDO", 0.0, 6.0, 3.0]],
	"granchio": [["bob", "SOBBALZO", 0.0, 4.0, 1.0], ["lunge", "AFFONDO", 0.0, 6.0, 3.0]],
	"sfera": [["bob", "SOBBALZO", 0.0, 4.0, 1.0], ["lunge", "AFFONDO", 0.0, 6.0, 3.0]],
	"ragno": [["bob", "SOBBALZO", 0.0, 4.0, 1.0], ["lunge", "AFFONDO", 0.0, 6.0, 3.0]],
	"predone": [["bob", "SOBBALZO", 0.0, 4.0, 1.0], ["lunge", "AFFONDO", 0.0, 6.0, 3.0]],
	"custode": [["lunge", "AFFONDO", 0.0, 6.0, 2.6], ["swipe", "MAGLIO", 0.0, 3.0, 1.0]],
	"larva": [["lunge", "AFFONDO", 0.0, 6.0, 2.6], ["swipe", "MORSO", 0.0, 3.0, 1.0]],
}
const SEGMENTS := ["Rettilineo", "Curva", "Galleria", "Ponte"]

## La squadra scelta nel menu: decide chi sta in scena accanto al modello.
var character := Roster.DEFAULT_CHARACTER
var vehicle := Roster.DEFAULT_VEHICLE

var mode := "models"
## Dentro una pagina web i comandi stanno nella pagina: qui resta solo la scena.
var web_mode := false
var stage: Stage3D
var _viewport: SubViewport
var _screen: Sprite2D
var _grab: Control
var _overlay: Control
var _bar: Control
var _bar_back: Control
var _save_button: PlateButton
var _panel: Control
var _confirm: Control
var _hint := ""
var _status := ""
var _status_time := 0.0
var _panel_hidden := false
var _sliders: Array = []
var _cy := 0.0

# Banco dei modelli.
var model_id := "junkiddo"
var model_tab := "insieme"
## Pezzo scelto: prima quelli del modello, poi quelli aggiunti. -1: nessuno.
var part_sel := -1
var color_sel := -1
var _dirty_models := {}

# Banco delle scenografie.
var set_name := ""
var set_tab := "oggetti"
var prop_sel := -1
var actor_sel := ""
var add_type := 0
## L'inquadratura scelta nella scheda CAMERA.
var shot_sel := 0
## Mostra sopra la scena gli ingombri dell'interfaccia dello scontro.
var _frame_on := false
var _dirty_set := false

# Trascinamento nella scena.
var _drag := ""
var _drag_offset := Vector3.ZERO

# Annulla e ripeti. Ogni passo è una copia di un "documento" (i ritocchi di un
# modello o una scenografia) com'era prima di un gesto: {"doc", "data"}.
# Un trascinamento intero, o una raffica di scatti di rotella, è un passo solo.
const UNDO_LIMIT := 100
var _undo: Array = []
var _redo: Array = []
## Com'era ogni documento all'ultimo passo chiuso.
var _snaps := {}
## Documenti toccati dal gesto in corso, e da quanto non vengono toccati.
var _touched := {}
var _quiet := 0.0
var _undo_button: PlateButton
var _redo_button: PlateButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	Tweaks.always_prepare = true
	if Data.MODEL_IDS.has(character):
		model_id = character

	_viewport = SubViewport.new()
	_viewport.size = Stage3D.RENDER_SIZE
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	stage = Stage3D.new()
	stage.process_priority = -10
	stage.still = true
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
	add_child(_screen)

	_grab = Control.new()
	_grab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grab.gui_input.connect(_on_scene_input)
	add_child(_grab)
	_overlay = _layer()
	_overlay.draw.connect(_draw_overlay)
	_panel = _layer()
	_bar = _layer()
	_confirm = _layer()
	_confirm.visible = false
	visibility_changed.connect(func() -> void:
		_viewport.render_target_update_mode = (SubViewport.UPDATE_ALWAYS if is_visible_in_tree()
			else SubViewport.UPDATE_DISABLED))
	stage.set_team(character, vehicle)
	if web_mode:
		_panel_hidden = true
		_panel.visible = false
		_bar.visible = false
	_enter_mode("models")


## Per la pagina web: mette in scena il modello scelto.
func show_model() -> void:
	_drag = ""
	_show_model()
	_rebuild()


## Per la pagina web: rimette la vista com'era appena scelto il modello.
func reset_view() -> void:
	var frame: Array = FRAMING[model_id]
	stage.edit_focus = (_shown()["root"] as Node3D).global_position + Vector3(0, float(frame[1]), 0)
	stage.edit_size = float(frame[2])
	stage.edit_yaw = Stage3D.CAM_YAW
	stage.edit_pitch = 0.42


## Dopo che i ritocchi sono cambiati da fuori: il pezzo scelto esiste ancora?
func clamp_selection() -> void:
	if part_sel >= _parts().size() + _added().size():
		part_sel = -1


## Il posto, nella tavolozza del modello, del colore di partenza di un pezzo.
func _palette_index(index: int) -> int:
	if index < 0 or index >= _parts().size():
		return -1
	var base: Variant = Tweaks.base_color(_parts()[index])
	var palette := Tweaks.palette(_shown())
	for i in palette.size():
		if base != null and (palette[i]["color"] as Color).is_equal_approx(base):
			return i
	return -1


func _exit_tree() -> void:
	Tweaks.always_prepare = false


func _layer() -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func _process(delta: float) -> void:
	_screen.position = -Stage3D.MARGIN + stage.pixel_offset
	(_screen.material as ShaderMaterial).set_shader_parameter("cell", stage.snap_cell)
	stage.view_shift = Vector2.ZERO if _panel_hidden else Vector2(-PANEL.size.x / 2.0, BAR_H / 2.0)
	for slider: Widgets.NumberRow in _sliders:
		if not slider.dragging and slider.getter.is_valid():
			slider.value = float(slider.getter.call())
	if _status_time > 0.0:
		_status_time -= delta
		if _status_time <= 0.0:
			_status = ""
			_bar_back.queue_redraw()
	if mode == "models":
		stage.scroll += stage.speed_visual * delta * 4.0
	_quiet += delta
	if not _touched.is_empty() and _quiet > 0.35 and Input.get_mouse_button_mask() == 0:
		_close_step()
	_overlay.queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.pressed or event.echo:
		return
	if web_mode:
		return  # annulla, ripeti e il resto li gestisce la pagina
	if event.ctrl_pressed or event.meta_pressed:
		if event.keycode == KEY_Z and not event.shift_pressed:
			undo()
		elif event.keycode == KEY_Y or (event.keycode == KEY_Z and event.shift_pressed):
			redo()
		else:
			return
		accept_event()
		return
	match event.keycode:
		KEY_TAB:
			_toggle_panel()
		KEY_ESCAPE:
			_ask_exit()
		KEY_DELETE:
			if mode == "sets" and prop_sel >= 0:
				_delete_prop()
			elif mode == "models" and _is_added(part_sel):
				_delete_part()
		_:
			return
	accept_event()


func _say(text: String) -> void:
	_status = text
	_status_time = 3.0
	if _bar_back != null:
		_bar_back.queue_redraw()


# === Annulla e ripeti ========================================================

func _doc(key: String) -> Dictionary:
	var name := key.get_slice(":", 1)
	return Data.model(name) if key.begins_with("model:") else Data.load_set(name)


## Ricorda com'è un documento adesso, se non lo si conosce già.
func _remember(key: String) -> void:
	if not _snaps.has(key):
		_snaps[key] = _doc(key).duplicate(true)


## Dimentica la storia di un documento (eliminato, rinominato, riletto dal file).
func _forget(key: String) -> void:
	_snaps.erase(key)
	_touched.erase(key)
	_undo = _undo.filter(func(step: Dictionary) -> bool: return step["doc"] != key)
	_redo = _redo.filter(func(step: Dictionary) -> bool: return step["doc"] != key)
	_sync_undo_buttons()


## Un documento è appena cambiato: il passo si chiude quando il gesto finisce.
func _touch_doc(key: String) -> void:
	_remember(key)
	_touched[key] = true
	_quiet = 0.0


## Chiude il gesto in corso: ciò che è cambiato diventa un passo da annullare.
func _close_step() -> void:
	for key: String in _touched:
		var now := _doc(key)
		var before: Dictionary = _snaps.get(key, {})
		if JSON.stringify(now) != JSON.stringify(before):
			_undo.append({"doc": key, "data": before})
			if _undo.size() > UNDO_LIMIT:
				_undo.pop_front()
			_redo.clear()
			_snaps[key] = now.duplicate(true)
	_touched.clear()
	_sync_undo_buttons()


func _sync_undo_buttons() -> void:
	if is_instance_valid(_undo_button):
		_undo_button.disabled = _undo.is_empty() and _touched.is_empty()
	if is_instance_valid(_redo_button):
		_redo_button.disabled = _redo.is_empty()


func undo() -> void:
	_close_step()
	_step_back(_undo, _redo, true)


func redo() -> void:
	_close_step()
	_step_back(_redo, _undo, false)


## Riporta un documento a uno stato messo da parte, e mette da parte quello
## attuale sull'altra pila. Se serve, cambia banco per mostrare cosa è cambiato.
func _step_back(from: Array, to: Array, undoing: bool) -> void:
	if _confirm.visible:
		return
	if from.is_empty():
		_say("NIENTE DA " + ("ANNULLARE" if undoing else "RIPETERE"))
		return
	var step: Dictionary = from.pop_back()
	var key := str(step["doc"])
	var doc := _doc(key)
	to.append({"doc": key, "data": doc.duplicate(true)})
	doc.clear()
	doc.merge((step["data"] as Dictionary).duplicate(true))
	_snaps[key] = doc.duplicate(true)
	var name := key.get_slice(":", 1)
	_drag = ""
	if key.begins_with("model:"):
		_dirty_models[name] = true
		if mode != "models" or model_id != name:
			mode = "models"
			model_id = name
			stage.edit_view = true
			_show_model()
		else:
			stage.refresh_models()
		if part_sel >= _parts().size() + _added().size():
			part_sel = -1
	else:
		_dirty_set = true
		if mode != "sets" or set_name != name:
			_leave_set()
			mode = "sets"
			set_name = name
			stage.edit_view = false
			_show_set()
		else:
			stage.set_scenario(str(doc["base"]))
			stage.apply_set(doc)
		if prop_sel >= _props().size():
			prop_sel = -1
		shot_sel = clampi(shot_sel, 0, _shots().size() - 1)
		stage.shot_index = shot_sel
		stage.apply_set(doc, false)
	_say("ANNULLATO" if undoing else "RIPETUTO")
	_rebuild()


# === Banchi ==================================================================

func _enter_mode(value: String) -> void:
	mode = value
	_drag = ""
	stage.speed_visual = 0.0
	if mode == "models":
		stage.edit_view = true
		_show_model()
	else:
		stage.edit_view = false
		if set_name == "" and not Data.set_names().is_empty():
			set_name = Data.set_names()[0]
		_show_set()
	_rebuild()


## Mette in scena il modello scelto e lo inquadra.
func _show_model() -> void:
	var frame: Array = FRAMING[model_id]
	if Roster.CHARACTERS.has(model_id):
		character = model_id
	elif Roster.VEHICLES.has(model_id):
		vehicle = model_id
	stage.set_team(character, vehicle)
	stage.set_scenario(str(frame[0]))
	# Un nemico si vede da solo, al posto di quello di partenza.
	var rail := str(frame[0]) == "rail"
	stage.set_enemies([model_id if Data.ENEMY_MODEL_IDS.has(model_id) else ("trivella" if rail else "mostro")])
	stage.segment = "Rettilineo"
	# Senza arredo: il modello si vede pulito, con la sola luce del sole.
	stage.shot_index = 0
	stage.tour_preview = false
	stage.apply_set({"base": str(frame[0]), "decor": false, "props": []})
	stage.refresh_models()
	var root: Node3D = _shown()["root"]
	stage.edit_focus = root.global_position + Vector3(0, float(frame[1]), 0)
	stage.edit_size = float(frame[2])
	stage.edit_yaw = Stage3D.CAM_YAW
	stage.edit_pitch = 0.42
	part_sel = -1
	color_sel = -1
	_remember("model:" + model_id)


func _show_set() -> void:
	prop_sel = -1
	actor_sel = ""
	shot_sel = 0
	stage.shot_index = 0
	stage.tour_preview = false
	stage.tour_paused = false
	if set_name != "":
		_remember("set:" + set_name)
	if set_name == "":
		stage.set_scenario("rail")
		stage.apply_set({})
		return
	var data := _sd()
	stage.set_scenario(str(data["base"]))
	stage.set_enemies(["trivella" if str(data["base"]) == "rail" else "mostro"])
	stage.segment = "Rettilineo"
	stage.apply_set(data)


func _toggle_panel() -> void:
	_panel_hidden = not _panel_hidden
	_panel.visible = not _panel_hidden
	_rebuild_bar()


# === Disegno della cornice ===================================================

func _rebuild() -> void:
	_rebuild_bar()
	for child in _panel.get_children():
		_panel.remove_child(child)
		child.queue_free()
	_sliders = []
	_cy = PANEL.position.y + 4.0
	var back := Control.new()
	back.position = PANEL.position
	back.size = PANEL.size
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	back.draw.connect(func() -> void:
		back.draw_rect(Rect2(Vector2.ZERO, PANEL.size), UI.PANEL)
		back.draw_rect(Rect2(0, 0, 1, PANEL.size.y), UI.GOLD))
	_panel.add_child(back)
	if mode == "models":
		_build_models_panel()
	else:
		_build_sets_panel()


func _rebuild_bar() -> void:
	for child in _bar.get_children():
		_bar.remove_child(child)
		child.queue_free()
	var back := Control.new()
	back.size = Vector2(UI.SCREEN.x, BAR_H)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	back.draw.connect(func() -> void:
		back.draw_rect(Rect2(0, 0, UI.SCREEN.x, BAR_H - 1), UI.PANEL)
		back.draw_rect(Rect2(0, BAR_H - 1, UI.SCREEN.x, 1), UI.GOLD)
		UI.text(back, UI.medium(), Rect2(5, -1, 60, BAR_H), "OFFICINA", UI.MEDIUM, UI.YELLOW, HORIZONTAL_ALIGNMENT_LEFT)
		var text := _status if _status != "" else _hint
		UI.text(back, UI.small(), Rect2(194, 0, 110, BAR_H - 1), text, UI.SMALL, UI.TEAL if _status != "" else UI.STEEL,
			HORIZONTAL_ALIGNMENT_LEFT))
	_bar.add_child(back)
	_bar_back = back
	var models := _button(_bar, "MODELLI", Rect2(66, 2, 52, BTN), _enter_mode.bind("models"))
	models.muted = mode != "models"
	var sets := _button(_bar, "SCENOGRAFIE", Rect2(120, 2, 70, BTN), _enter_mode.bind("sets"))
	sets.muted = mode != "sets"
	_undo_button = _button(_bar, "ANNULLA", Rect2(306, 2, 40, BTN), undo)
	_redo_button = _button(_bar, "RIPETI", Rect2(348, 2, 34, BTN), redo)
	_sync_undo_buttons()
	_button(_bar, "PANNELLO" if _panel_hidden else "VISTA PIENA", Rect2(386, 2, 56, BTN), _toggle_panel)
	_button(_bar, "ESCI", Rect2(446, 2, 30, BTN), _ask_exit)
	_hint = "CTRL+Z ANNULLA  CTRL+Y RIPETI"


func _button(layer: Control, text: String, rect: Rect2, action: Callable) -> PlateButton:
	var b: PlateButton = PlateButton.make(text, UI.SMALL)
	b.position = rect.position
	b.size = rect.size
	b.pressed.connect(action)
	layer.add_child(b)
	return b


# --- Mattoni del pannello ------------------------------------------------------

func _gap(amount: float = 3.0) -> void:
	_cy += amount


func _title(text: String, color: Color = UI.YELLOW) -> void:
	var label := Control.new()
	label.position = Vector2(PX, _cy)
	label.size = Vector2(PW, 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.draw.connect(func() -> void:
		UI.text(label, UI.small(), Rect2(Vector2.ZERO, label.size), text, UI.SMALL, color, HORIZONTAL_ALIGNMENT_LEFT))
	_panel.add_child(label)
	_cy += 8.0


## Più righe di testo andate a capo da sole.
func _note(text: String) -> void:
	for line in UI.wrap(UI.small(), text, UI.SMALL, PW):
		_title(line, UI.STEEL)


## Una riga di pulsanti larghi uguali: [[testo, azione, spento?], ...].
func _buttons(entries: Array) -> Array:
	var made: Array = []
	var w := floorf((PW - (entries.size() - 1) * 2.0) / entries.size())
	for i in entries.size():
		var e: Array = entries[i]
		var b := _button(_panel, str(e[0]), Rect2(PX + i * (w + 2.0), _cy, w, BTN), e[1])
		b.muted = e.size() > 2 and bool(e[2])
		made.append(b)
	_cy += BTN + 2.0
	return made


## Freccia sinistra, nome, freccia destra.
func _chooser(text: String, step: Callable) -> void:
	_button(_panel, "<", Rect2(PX, _cy, 12, BTN), step.bind(-1))
	_button(_panel, ">", Rect2(PX + PW - 12, _cy, 12, BTN), step.bind(1))
	var plate := Control.new()
	plate.position = Vector2(PX + 14, _cy)
	plate.size = Vector2(PW - 28, BTN)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.draw.connect(func() -> void:
		UI.plate(plate, Rect2(Vector2.ZERO, plate.size), UI.CREAM, UI.GOLD, 1.0, false)
		UI.text(plate, UI.small(), Rect2(0, 0, plate.size.x, plate.size.y - 1), text.to_upper(), UI.SMALL, UI.DARK_RED))
	_panel.add_child(plate)
	_cy += BTN + 2.0


func _slider(label: String, lo: float, hi: float, step: float, start: float, getter: Callable, setter: Callable,
		decimals: int = 2) -> void:
	var s := Widgets.NumberRow.new()
	s.label = label
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.default_value = start
	s.decimals = decimals
	s.getter = getter
	s.value = float(getter.call())
	s.position = Vector2(PX, _cy)
	s.size = Vector2(PW, ROW - 1.0)
	s.changed.connect(setter)
	_panel.add_child(s)
	_sliders.append(s)
	_cy += ROW


func _swatches(colors: Array, selected: int, action: Callable, columns: int = 15) -> Widgets.Swatches:
	var grid := Widgets.Swatches.new()
	grid.columns = columns
	grid.colors = colors
	grid.selected = selected
	grid.position = Vector2(PX, _cy)
	grid.size = Vector2(PW, Widgets.Swatches.height_for(colors.size(), columns, grid.cell))
	grid.picked.connect(action)
	_panel.add_child(grid)
	_cy += grid.size.y + 2.0
	return grid


## Tavolozza più tre cursori per un colore qualsiasi.
func _color_chooser(getter: Callable, setter: Callable, with_rgb: bool) -> void:
	var current: Color = getter.call()
	var found := -1
	for i in PALETTE.size():
		if (PALETTE[i] as Color).is_equal_approx(current):
			found = i
	_swatches(PALETTE, found, func(i: int) -> void:
		setter.call(PALETTE[i])
		_rebuild())
	if with_rgb:
		for c in 3:
			_slider(["ROSSO", "VERDE", "BLU"][c], 0, 255, 1, roundf((getter.call() as Color)[c] * 255.0),
				func() -> float: return roundf((getter.call() as Color)[c] * 255.0),
				func(v: float) -> void:
					var color: Color = getter.call()
					color[c] = v / 255.0
					setter.call(color), 0)


func _vec_sliders(labels: Array, lo: float, hi: float, step: float, start: Vector3, getter: Callable, setter: Callable,
		degrees: bool = false) -> void:
	for axis in 3:
		var k := rad_to_deg(1.0) if degrees else 1.0
		_slider(str(labels[axis]), lo, hi, step, start[axis] * k,
			func() -> float: return (getter.call() as Vector3)[axis] * k,
			func(v: float) -> void:
				var value: Vector3 = getter.call()
				value[axis] = v / k
				setter.call(value), 0 if degrees else 2)


# === Banco dei modelli =======================================================

func _md() -> Dictionary:
	return Data.model(model_id)


func _shown() -> Dictionary:
	return stage.model_shown(model_id)


func _kind() -> String:
	if Roster.CHARACTERS.has(model_id):
		return "character"
	return "vehicle" if Roster.VEHICLES.has(model_id) else model_id


func _touch_model() -> void:
	_dirty_models[model_id] = true
	_mark_dirty()
	_touch_doc("model:" + model_id)
	stage.refresh_models()
	model_touched.emit()


## Il pulsante SALVA cambia colore quando c'è qualcosa da salvare.
func _mark_dirty() -> void:
	if is_instance_valid(_save_button):
		_save_button.fill_color = UI.CORAL


func _step_model(direction: int) -> void:
	var ids: Array = Data.MODEL_IDS
	model_id = ids[posmod(ids.find(model_id) + direction, ids.size())]
	_show_model()
	_rebuild()


func _set_model_tab(tab: String) -> void:
	model_tab = tab
	_rebuild()


func _build_models_panel() -> void:
	_chooser(str(Data.MODEL_NAMES[model_id]), _step_model)
	var tabs: Array = []
	for tab: Array in [["insieme", "INSIEME"], ["pezzi", "PEZZI"], ["colori", "COLORI"], ["pose", "POSE"]]:
		tabs.append([tab[1], _set_model_tab.bind(tab[0]), model_tab != tab[0]])
	_buttons(tabs)
	_gap()
	match model_tab:
		"insieme":
			_build_whole_tab()
		"pezzi":
			_build_parts_tab()
		"colori":
			_build_colors_tab()
		"pose":
			_build_pose_tab()
	_cy = PANEL.end.y - BTN - 4.0
	_save_button = _buttons([["SALVA", _save_models], ["RICARICA", _revert_model]])[0]
	if not _dirty_models.is_empty():
		_mark_dirty()


func _save_models() -> void:
	var ok := true
	for id: String in _dirty_models:
		ok = Data.save_model(id) and ok
	if ok:
		_dirty_models.clear()
		_say("SALVATO")
	else:
		_say("NON RIESCO A SALVARE")
	_rebuild()


## Butta via le modifiche non salvate al modello mostrato.
func _revert_model() -> void:
	Data.reload_model(model_id)
	_dirty_models.erase(model_id)
	part_sel = -1
	color_sel = -1
	stage.refresh_models()
	_forget("model:" + model_id)
	_remember("model:" + model_id)
	_say("RILETTO DAL FILE")
	_rebuild()


# --- Insieme -------------------------------------------------------------------

func _build_whole_tab() -> void:
	var data := _md()
	_title("TUTTO IL MODELLO")
	_slider("SCALA", 0.3, 2.5, 0.01, 1.0, func() -> float: return float(data.get("scale", 1.0)),
		func(v: float) -> void:
			_put(data, "scale", v, 1.0)
			_touch_model())
	_vec_sliders(["SPOSTA X", "SPOSTA Y", "SPOSTA Z"], -3.0, 3.0, 0.01, Vector3.ZERO,
		func() -> Vector3: return Data.vec(data.get("offset"), Vector3.ZERO),
		func(v: Vector3) -> void:
			_put_vec(data, "offset", v, Vector3.ZERO)
			_touch_model())
	_slider("GIRA", -180, 180, 1, 0, func() -> float: return rad_to_deg(float(data.get("yaw", 0.0))),
		func(v: float) -> void:
			_put(data, "yaw", deg_to_rad(v), 0.0)
			_touch_model(), 0)
	if _shown().has("seat"):
		_gap()
		_title("SEDILE DEL PERSONAGGIO")
		_vec_sliders(["SEDILE X", "SEDILE Y", "SEDILE Z"], -1.5, 1.5, 0.01, Vector3.ZERO,
			func() -> Vector3: return Data.vec(data.get("seat"), Vector3.ZERO),
			func(v: Vector3) -> void:
				_put_vec(data, "seat", v, Vector3.ZERO)
				_touch_model())
	_gap()
	_buttons([["AZZERA", func() -> void:
		for key: String in ["scale", "offset", "yaw", "seat"]:
			data.erase(key)
		_touch_model()
		_rebuild()]])
	_gap()
	_note("I ritocchi valgono ovunque appaia il modello: scontri e menu. Tasto destro su un cursore: torna al valore di partenza.")


## Scrive un numero nei dati, o lo toglie se è tornato al valore di partenza.
func _put(dict: Dictionary, key: String, value: float, start: float) -> void:
	if is_equal_approx(value, start):
		dict.erase(key)
	else:
		dict[key] = snappedf(value, 0.0001)


func _put_vec(dict: Dictionary, key: String, value: Vector3, start: Vector3) -> void:
	if value.is_equal_approx(start):
		dict.erase(key)
	else:
		dict[key] = Data.arr(value)


# --- Pezzi ---------------------------------------------------------------------

func _parts() -> Array:
	return _shown().get("parts", [])


func _added() -> Array:
	return _md().get("added", [])


func _is_added(index: int) -> bool:
	return index >= _parts().size() and index < _parts().size() + _added().size()


## Il nodo in scena del pezzo scelto.
func _part_node(index: int) -> MeshInstance3D:
	var parts := _parts()
	if index < 0:
		return null
	if index < parts.size():
		return parts[index]["node"]
	var nodes: Array = _shown().get("added_nodes", [])
	var j := index - parts.size()
	return nodes[j] if j < nodes.size() else null


## Dove stanno i dati di un pezzo: il suo ritocco, o la sua scheda se è aggiunto.
func _part_dict(index: int, create: bool) -> Dictionary:
	var parts := _parts()
	if index >= parts.size():
		return _added()[index - parts.size()]
	var data := _md()
	var path := str(parts[index]["path"])
	if not data.has("parts"):
		if not create:
			return {}
		data["parts"] = {}
	if not data["parts"].has(path):
		if not create:
			return {}
		data["parts"][path] = {}
	return data["parts"][path]


func _part_start(index: int, key: String) -> Vector3:
	var parts := _parts()
	if index < parts.size():
		return parts[index][key]
	return Vector3.ONE * 0.3 if key == "scale" else Vector3.ZERO


func _part_get(index: int, key: String) -> Vector3:
	return Data.vec(_part_dict(index, false).get(key), _part_start(index, key))


func _part_set(index: int, key: String, value: Vector3) -> void:
	var dict := _part_dict(index, true)
	if _is_added(index):
		dict[key] = Data.arr(value)
	else:
		_put_vec(dict, key, value, _part_start(index, key))
		_prune_part(index)
	_touch_model()


## Un pezzo senza più ritocchi non lascia tracce nel file.
func _prune_part(index: int) -> void:
	var data := _md()
	var path := str(_parts()[index]["path"])
	if data.has("parts") and data["parts"].has(path) and (data["parts"][path] as Dictionary).is_empty():
		data["parts"].erase(path)
	if data.has("parts") and (data["parts"] as Dictionary).is_empty():
		data.erase("parts")


## Le righe dell'elenco dei pezzi: [nomi, colori]. Un asterisco segna i pezzi
## ritoccati.
func _part_rows() -> Array:
	var names: Array = []
	var colors: Array = []
	var data := _md()
	var touched: Dictionary = data.get("parts", {})
	var parts := _parts()
	for i in parts.size() + _added().size():
		var color := _part_color(i)
		colors.append(color)
		if i < parts.size():
			var mark := "*" if touched.has(parts[i]["path"]) else ""
			names.append("%03d %s %s%s" % [i + 1, str(parts[i]["label"]).to_upper(), _color_name(color), mark])
		else:
			var spec: Dictionary = _added()[i - parts.size()]
			names.append("+ %s %s" % [str(Tweaks.SHAPES.get(spec.get("shape", "box"), "Pezzo")).to_upper(), _color_name(color)])
	return [names, colors]


func _color_name(color: Color) -> String:
	for i in PALETTE.size():
		if (PALETTE[i] as Color).is_equal_approx(color):
			return str(PALETTE_NAMES[i])
	return ""


func _select_part(index: int) -> void:
	part_sel = index
	_rebuild()


func _build_parts_tab() -> void:
	var list := Widgets.PickList.new()
	list.position = Vector2(PX, _cy)
	list.size = Vector2(PW, 6 * Widgets.PickList.ROW + 2.0)
	var rows := _part_rows()
	list.items = rows[0]
	list.colors = rows[1]
	list.selected = part_sel
	if part_sel >= 0:
		list.reveal(part_sel)
	list.picked.connect(_select_part)
	_panel.add_child(list)
	_cy += list.size.y + 2.0
	_buttons([["+SCATOLA", _add_part.bind("box")], ["+CILINDRO", _add_part.bind("cyl")], ["+SFERA", _add_part.bind("ball")]])
	if part_sel < 0 or part_sel >= _parts().size() + _added().size():
		part_sel = -1
		_gap()
		_note("Clicca un pezzo nella scena o nell'elenco e trascinalo. Maiusc + rotella: lo ingrandisce. I pezzi nuovi si attaccano al gruppo del pezzo scelto, così si muovono con lui.")
		return
	var index := part_sel
	_vec_sliders(["X", "Y", "Z"], -3.0, 3.0, 0.005, _part_start(index, "pos"),
		func() -> Vector3: return _part_get(index, "pos"), func(v: Vector3) -> void: _part_set(index, "pos", v))
	_vec_sliders(["GIRA X", "GIRA Y", "GIRA Z"], -180, 180, 1, _part_start(index, "rot"),
		func() -> Vector3: return _part_get(index, "rot"), func(v: Vector3) -> void: _part_set(index, "rot", v), true)
	_vec_sliders(["LARGO", "ALTO", "PROFONDO"], 0.02, 4.0, 0.01, _part_start(index, "scale"),
		func() -> Vector3: return _part_get(index, "scale"), func(v: Vector3) -> void: _part_set(index, "scale", v))
	var colorable := _is_added(index) or Tweaks.base_color(_parts()[index]) != null
	if colorable:
		_color_chooser(func() -> Color: return _part_color(index), func(c: Color) -> void: _set_part_color(index, c), false)
	var hidden := bool(_part_dict(index, false).get("hidden", false))
	_buttons([["MOSTRA" if hidden else "NASCONDI", _toggle_part_hidden],
		["ELIMINA", _delete_part] if _is_added(index) else ["AZZERA", _reset_part]])


func _part_color(index: int) -> Color:
	var dict := _part_dict(index, false)
	if dict.has("color"):
		return Color(str(dict["color"]))
	if _is_added(index):
		return Kit.YELLOW
	var found: Variant = Tweaks.base_color(_parts()[index])
	if found == null:
		return Color(0, 0, 0, 0)  # un alone: non ha un colore da cambiare
	var base: Color = found
	var remap: Dictionary = _md().get("colors", {})
	return Color(str(remap[Data.hex(base)])) if remap.has(Data.hex(base)) else base


func _set_part_color(index: int, color: Color) -> void:
	_part_dict(index, true)["color"] = Data.hex(color)
	_touch_model()


func _toggle_part_hidden() -> void:
	var dict := _part_dict(part_sel, true)
	if bool(dict.get("hidden", false)):
		dict.erase("hidden")
	else:
		dict["hidden"] = true
	if not _is_added(part_sel):
		_prune_part(part_sel)
	_touch_model()
	_rebuild()


func _reset_part() -> void:
	_part_dict(part_sel, true).clear()
	_prune_part(part_sel)
	_touch_model()
	_rebuild()


func _delete_part() -> void:
	_added().remove_at(part_sel - _parts().size())
	if _added().is_empty():
		_md().erase("added")
	part_sel = -1
	_touch_model()
	_rebuild()


## Aggiunge un pezzo semplice accanto a quello scelto (o al centro del modello).
func _add_part(shape: String) -> void:
	var data := _md()
	var spec := {"shape": shape, "parent": "", "pos": [0.0, 1.0, 0.0], "rot": [0.0, 0.0, 0.0], "scale": [0.3, 0.3, 0.3],
		"color": Data.hex(Kit.YELLOW), "grime": 0.3, "emissive": 0.0}
	if part_sel >= 0:
		var dict := _part_dict(part_sel, false)
		if _is_added(part_sel):
			spec["parent"] = str(dict.get("parent", ""))
		else:
			spec["parent"] = str(_parts()[part_sel]["path"]).get_base_dir()
		spec["pos"] = Data.arr(_part_get(part_sel, "pos") + Vector3(0, 0.3, 0))
	if not data.has("added"):
		data["added"] = []
	data["added"].append(spec)
	_touch_model()
	part_sel = _parts().size() + _added().size() - 1
	_rebuild()


# --- Colori --------------------------------------------------------------------

func _build_colors_tab() -> void:
	var data := _md()
	var remap: Dictionary = data.get("colors", {})
	var palette := Tweaks.palette(_shown())
	var colors: Array = []
	for entry: Dictionary in palette:
		var key := Data.hex(entry["color"])
		colors.append(Color(str(remap[key])) if remap.has(key) else entry["color"])
	_title("COLORI DEL MODELLO")
	_swatches(colors, color_sel, func(i: int) -> void:
		color_sel = i
		_rebuild(), 12)
	if color_sel < 0 or color_sel >= palette.size():
		color_sel = -1
		_gap()
		_note("Clicca un colore qui sopra, o un pezzo nella scena: lo cambi in tutto il modello in una volta.")
		return
	var base: Color = palette[color_sel]["color"]
	var key := Data.hex(base)
	_title("USATO DA %d PEZZI. CAMBIALO IN:" % int(palette[color_sel]["count"]), UI.CREAM)
	_color_chooser(
		func() -> Color: return Color(str(remap[key])) if (data.get("colors", {}) as Dictionary).has(key) else base,
		func(c: Color) -> void:
			if not data.has("colors"):
				data["colors"] = {}
			if c.is_equal_approx(base):
				data["colors"].erase(key)
			else:
				data["colors"][key] = Data.hex(c)
			remap = data["colors"]
			_touch_model(), true)
	_buttons([["AZZERA COLORE", func() -> void:
		if data.has("colors"):
			data["colors"].erase(key)
		_touch_model()
		_rebuild()], ["AZZERA TUTTI", func() -> void:
		data.erase("colors")
		_touch_model()
		_rebuild()]])


# --- Pose ----------------------------------------------------------------------

func _build_pose_tab() -> void:
	var data := _md()
	_title("MOVIMENTO")
	for row: Array in ANIMS[_kind()]:
		var key := str(row[0])
		_slider(str(row[1]), float(row[2]), float(row[3]), 0.01, float(row[4]),
			func() -> float: return Data.anim(model_id, key, float(row[4])),
			func(v: float) -> void:
				if not data.has("anim"):
					data["anim"] = {}
				_put(data["anim"], key, v, float(row[4]))
				if (data["anim"] as Dictionary).is_empty():
					data.erase("anim")
				_touch_model())
	_gap()
	var test: Array = ["PROVA IL COLPO", stage.play_swing]
	if Data.ENEMY_MODEL_IDS.has(model_id):
		test = ["PROVA L'ATTACCO", stage.play_lunge]
	elif Roster.VEHICLES.has(model_id):
		test = ["PROVA IN CORSA", func() -> void: stage.speed_visual = 0.0 if stage.speed_visual > 0.0 else 6.0]
	_buttons([test, ["AZZERA", func() -> void:
		data.erase("anim")
		_touch_model()
		_rebuild()]])


func _sd() -> Dictionary:
	return Data.load_set(set_name)


func _props() -> Array:
	return _sd()["props"] if set_name != "" else []


## Dopo una modifica: "rebuild" se sono cambiati gli oggetti e non solo i loro
## posti.
func _touch_set(rebuild: bool = false) -> void:
	_dirty_set = true
	_mark_dirty()
	_touch_doc("set:" + set_name)
	stage.apply_set(_sd(), rebuild)


func _step_set(direction: int) -> void:
	var names := Data.set_names()
	if names.is_empty():
		return
	if not _leave_set():
		return
	set_name = names[posmod(names.find(set_name) + direction, names.size())]
	_show_set()
	_rebuild()


## Prima di cambiare scenografia quella aperta si salva da sola.
func _leave_set() -> bool:
	if _dirty_set and set_name != "":
		_save_set()
	return true


func _new_set(base: String) -> void:
	_leave_set()
	if SiteSets.is_site(base):
		# Un luogo nasce già arredato, con tutti i suoi pezzi al loro posto.
		set_name = Data.free_name(str(SiteSets.FILE_NAMES[base]))
		Data.save_set(set_name, SiteSets.default_set(base))
	else:
		set_name = Data.free_name("binari" if base == "rail" else "sala")
		Data.save_set(set_name, Data.empty_set(base))
	add_type = 0
	_show_set()
	_say("NUOVA: " + set_name.to_upper())
	_rebuild()


func _copy_set() -> void:
	_leave_set()
	var copy: Dictionary = _sd().duplicate(true)
	copy["uso"] = []
	set_name = Data.free_name(set_name)
	Data.save_set(set_name, copy)
	_show_set()
	_say("COPIA: " + set_name.to_upper())
	_rebuild()


func _delete_set() -> void:
	_forget("set:" + set_name)
	Data.delete_set(set_name)
	_dirty_set = false
	set_name = "" if Data.set_names().is_empty() else Data.set_names()[0]
	_show_set()
	_say("SCENOGRAFIA ELIMINATA")
	_rebuild()


func _save_set() -> void:
	if set_name == "":
		return
	if Data.save_set(set_name, _sd()):
		_dirty_set = false
		_say("SALVATO")
	else:
		_say("NON RIESCO A SALVARE")
	_rebuild()


func _rename_set(text: String) -> void:
	var wanted := Data.clean_name(text)
	if wanted == "" or wanted == set_name:
		_rebuild()
		return
	if Data.set_names().has(wanted):
		_say("NOME GIA' USATO")
		_rebuild()
		return
	_forget("set:" + set_name)
	Data.rename_set(set_name, wanted)
	set_name = wanted
	_remember("set:" + set_name)
	_dirty_set = false
	_say("RINOMINATA")
	_rebuild()


func _set_set_tab(tab: String) -> void:
	_stop_tour()
	set_tab = tab
	_rebuild()


func _build_sets_panel() -> void:
	if set_name == "":
		_title("NESSUNA SCENOGRAFIA")
		_gap()
		_note("Una scenografia parte da una delle due scene del gioco e ci aggiunge oggetti, luci e inquadratura.")
		_gap()
		_buttons([["NUOVA SUI BINARI", _new_set.bind("rail")]])
		_buttons([["NUOVA A PIEDI", _new_set.bind("foot")]])
		_gap()
		_note("Oppure da uno dei luoghi della mappa, già arredato.")
		_site_buttons()
		return
	var data := _sd()
	var base := str(data["base"])
	_chooser(set_name, _step_set)
	_buttons([["NUOVA", _new_set.bind(base)], ["COPIA", _copy_set], ["ELIMINA", _delete_set]])
	_name_field()
	if SiteSets.is_site(base):
		_title("LUOGO: " + str(SiteSets.NAMES[base]), UI.CREAM)
	else:
		_buttons([["SUI BINARI", _set_base.bind("rail"), base != "rail"], ["A PIEDI", _set_base.bind("foot"), base != "foot"]])
	_site_buttons()
	_title("LA USANO I NODI:", UI.CREAM)
	var uses: Array = []
	for use: String in Data.USES[base]:
		uses.append([Data.USE_NAMES[use], _toggle_use.bind(use), not (data["uso"] as Array).has(use)])
	_buttons(uses)
	var tabs: Array = []
	for tab: Array in [["oggetti", "OGGETTI"], ["attori", "ATTORI"], ["camera", "CAMERA"], ["luce", "LUCE"]]:
		tabs.append([tab[1], _set_set_tab.bind(tab[0]), set_tab != tab[0]])
	_buttons(tabs)
	_gap(2.0)
	match set_tab:
		"oggetti":
			_build_props_tab()
		"attori":
			_build_actors_tab()
		"camera":
			_build_camera_tab()
		"luce":
			_build_light_tab()
	_cy = PANEL.end.y - BTN - 4.0
	_save_button = _buttons([["SALVA", _save_set], ["PROVA LUOGO" if SiteSets.is_site(base) else "PROVA SCONTRO", _test_set]])[0]
	if _dirty_set:
		_mark_dirty()


## Una scenografia nuova per ciascun luogo della mappa.
func _site_buttons() -> void:
	var entries: Array = []
	for site: String in SiteSets.SITES:
		entries.append(["+" + str(SiteSets.NAMES[site]).left(6), _new_set.bind(site)])
	_buttons(entries)


func _name_field() -> void:
	var edit := Widgets.TextField.new()
	edit.text = set_name
	edit.position = Vector2(PX, _cy)
	edit.size = Vector2(PW, BTN)
	edit.submitted.connect(_rename_set)
	_panel.add_child(edit)
	_cy += BTN + 2.0


func _set_base(base: String) -> void:
	var data := _sd()
	if str(data["base"]) == base:
		return
	data["base"] = base
	data["uso"] = []
	data.erase("actors")
	_show_set()
	_touch_set(true)
	_rebuild()


func _toggle_use(use: String) -> void:
	var uses: Array = _sd()["uso"]
	if uses.has(use):
		uses.erase(use)
	else:
		uses.append(use)
	_touch_set()
	_rebuild()


func _test_set() -> void:
	_save_set()
	test_requested.emit(set_name)


# --- Oggetti -------------------------------------------------------------------

func _build_props_tab() -> void:
	var order := SetProps.order_for(str(_sd()["base"]))
	add_type = clampi(add_type, 0, order.size() - 1)
	var type := str(order[add_type])
	_button(_panel, "<", Rect2(PX, _cy, 12, BTN), _step_add_type.bind(-1))
	_button(_panel, ">", Rect2(PX + 78, _cy, 12, BTN), _step_add_type.bind(1))
	var plate := Control.new()
	plate.position = Vector2(PX + 14, _cy)
	plate.size = Vector2(62, BTN)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.draw.connect(func() -> void:
		UI.plate(plate, Rect2(Vector2.ZERO, plate.size), UI.CREAM, UI.GOLD, 1.0, false)
		UI.text(plate, UI.small(), Rect2(0, 0, plate.size.x, plate.size.y - 1), SetProps.type_name(type).to_upper().left(15),
			UI.SMALL, UI.DARK_RED))
	_panel.add_child(plate)
	_button(_panel, "AGGIUNGI", Rect2(PX + 92, _cy, PW - 92, BTN), _add_prop)
	_cy += BTN + 2.0

	var props := _props()
	var list := Widgets.PickList.new()
	list.position = Vector2(PX, _cy)
	list.size = Vector2(PW, 4 * Widgets.PickList.ROW + 2.0)
	var names: Array = []
	for i in props.size():
		names.append("%02d %s" % [i + 1, SetProps.display_name(props[i]).to_upper()])
	list.items = names
	list.selected = prop_sel
	if prop_sel >= 0:
		list.reveal(prop_sel)
	list.picked.connect(func(i: int) -> void:
		prop_sel = i
		actor_sel = ""
		_rebuild())
	_panel.add_child(list)
	_cy += list.size.y + 2.0
	if prop_sel < 0 or prop_sel >= props.size():
		prop_sel = -1
		_note("Scegli un tipo e premi AGGIUNGI, poi trascina l'oggetto nella scena. Maiusc mentre trascini: su e giù.")
		if str(_sd()["base"]) == "rail":
			_note("Sui binari gli oggetti scorrono col terreno e si ripetono ogni %d metri." % int(Stage3D.SET_PERIOD))
		return
	var spec: Dictionary = props[prop_sel]
	var type_sel := str(spec["type"])
	_vec_sliders(["X", "Y", "Z"], -14.0, 14.0, 0.05, Vector3.ZERO,
		func() -> Vector3: return Data.vec(spec.get("pos"), Vector3.ZERO),
		func(v: Vector3) -> void:
			spec["pos"] = Data.arr(v)
			_touch_set())
	if type_sel == "luce":
		_slider("ENERGIA", 0.0, 12.0, 0.1, 5.0, func() -> float: return float(spec.get("energy", 5.0)),
			func(v: float) -> void:
				spec["energy"] = v
				_touch_set(true), 1)
		_slider("RAGGIO", 1.0, 20.0, 0.1, 8.0, func() -> float: return float(spec.get("range", 8.0)),
			func(v: float) -> void:
				spec["range"] = v
				_touch_set(true), 1)
	else:
		if type_sel == "alone":
			_slider("FORZA", 0.0, 1.0, 0.01, 0.3, func() -> float: return float(spec.get("strength", 0.3)),
				func(v: float) -> void:
					spec["strength"] = v
					_touch_set(true))
		else:
			_slider("GIRA", -180, 180, 1, 0, func() -> float: return rad_to_deg(float(spec.get("yaw", 0.0))),
				func(v: float) -> void:
					spec["yaw"] = snappedf(deg_to_rad(v), 0.001)
					_touch_set(), 0)
		_vec_sliders(["LARGO", "ALTO", "PROFONDO"], 0.1, 12.0, 0.05, Vector3.ONE,
			func() -> Vector3: return Data.vec(spec.get("scale"), Vector3.ONE),
			func(v: Vector3) -> void:
				spec["scale"] = Data.arr(v)
				_touch_set())
	if SetProps.has_color(type_sel):
		_color_chooser(func() -> Color: return Color(str(spec.get("color", SetProps.type_color(type_sel)))),
			func(c: Color) -> void:
				spec["color"] = Data.hex(c)
				_touch_set(true), false)
	_buttons([["COPIA", _copy_prop], ["ELIMINA", _delete_prop]])


func _step_add_type(direction: int) -> void:
	add_type = posmod(add_type + direction, SetProps.order_for(str(_sd()["base"])).size())
	_rebuild()


func _add_prop() -> void:
	# Al centro di ciò che si vede, un po' verso chi guarda.
	var at := stage.cam_target + Vector3(0, 0, 1.5 + randf_range(-0.4, 0.4))
	_props().append(SetProps.new_spec(str(SetProps.order_for(str(_sd()["base"]))[add_type]), at))
	prop_sel = _props().size() - 1
	actor_sel = ""
	_touch_set(true)
	_rebuild()


func _copy_prop() -> void:
	var copy: Dictionary = (_props()[prop_sel] as Dictionary).duplicate(true)
	copy["pos"] = Data.arr(Data.vec(copy["pos"], Vector3.ZERO) + Vector3(0.8, 0, 0.4))
	_props().append(copy)
	prop_sel = _props().size() - 1
	_touch_set(true)
	_rebuild()


func _delete_prop() -> void:
	_props().remove_at(prop_sel)
	prop_sel = -1
	_touch_set(true)
	_rebuild()


# --- Attori --------------------------------------------------------------------

func _actor_pos(key: String) -> Vector3:
	match key:
		"player":
			return Vector3(stage.cart_x, 0, 0) if stage.scenario == "rail" else stage.foot_player
		"enemy":
			return Vector3(stage.enemy_x, 0, 0) if stage.scenario == "rail" else stage.foot_enemy
	return stage.parked_pos


func _set_actor_pos(key: String, value: Vector3) -> void:
	var data := _sd()
	if not data.has("actors"):
		data["actors"] = {}
	if stage.scenario == "rail":
		value = Vector3(value.x, 0, 0)
	data["actors"][key] = Data.arr(value)
	_touch_set()


func _build_actors_tab() -> void:
	var rail := str(_sd()["base"]) == "rail"
	for actor: Array in [["player", "GIOCATORE"], ["enemy", "NEMICO"], ["parked", "MEZZO FERMO"]]:
		var key := str(actor[0])
		if rail and key == "parked":
			continue
		if stage.site != "" and key == "enemy":
			continue  # in un luogo non c'è nessun nemico
		_title(str(actor[1]), UI.YELLOW if actor_sel == key else UI.CREAM)
		for axis: int in ([0] if rail else [0, 2]):
			_slider("XYZ"[axis], -12.0, 12.0, 0.05, _actor_start(key)[axis],
				func() -> float: return _actor_pos(key)[axis],
				func(v: float) -> void:
					var pos := _actor_pos(key)
					pos[axis] = v
					_set_actor_pos(key, pos))
		if key == "parked":
			_slider("GIRA", -180, 180, 1, rad_to_deg(0.18), func() -> float: return rad_to_deg(stage.parked_yaw),
				func(v: float) -> void:
					var data := _sd()
					if not data.has("actors"):
						data["actors"] = {}
					data["actors"]["parked_yaw"] = snappedf(deg_to_rad(v), 0.001)
					_touch_set(), 0)
		_gap(2.0)
	_buttons([["RIMETTI A POSTO", func() -> void:
		_sd().erase("actors")
		_touch_set()]])
	_gap()
	_note("Puoi anche trascinarli nella scena. Sui binari si spostano solo lungo il binario.")


func _actor_start(key: String) -> Vector3:
	var rail := str(_sd()["base"]) == "rail"
	match key:
		"player":
			if stage.site != "":
				return SiteSets.STAGING[stage.site]["player"]
			return Vector3(Stage3D.CART_X, 0, 0) if rail else Stage3D.FOOT_PLAYER
		"enemy":
			return Vector3(Stage3D.ENEMY_X, 0, 0) if rail else Stage3D.FOOT_ENEMY
	if stage.site != "":
		return SiteSets.STAGING[stage.site]["parked"]
	return Vector3(-6.9, 0, -1.3)


# --- Telecamera ----------------------------------------------------------------

func _shots() -> Array:
	return _sd()["shots"]


## L'inquadratura su cui si sta lavorando.
func _shot() -> Dictionary:
	shot_sel = clampi(shot_sel, 0, _shots().size() - 1)
	return _shots()[shot_sel]


func _select_shot(index: int) -> void:
	_stop_tour()
	shot_sel = clampi(index, 0, _shots().size() - 1)
	stage.shot_index = shot_sel
	stage.apply_set(_sd(), false)
	_rebuild()


func _shot_slider(label: String, key: String, lo: float, hi: float, start: float, degrees: bool, step: float = 0.01,
		decimals: int = 2) -> void:
	var k := rad_to_deg(1.0) if degrees else 1.0
	_slider(label, lo, hi, 1.0 if degrees else step, start * k,
		func() -> float: return float(_shot().get(key, start)) * k,
		func(v: float) -> void:
			_stop_tour(false)
			_put(_shot(), key, v / k, start)
			_touch_set(), 0 if degrees else decimals)


func _shot_rows() -> Array:
	var rows: Array = []
	var shots := _shots()
	for i in shots.size():
		var shot: Dictionary = shots[i]
		rows.append("%d  GIRA %d  INCLINA %d" % [i + 1, roundi(rad_to_deg(float(shot.get("yaw", Stage3D.CAM_YAW)))),
			roundi(rad_to_deg(float(shot.get("pitch", Stage3D.CAM_PITCH))))])
	return rows


func _build_camera_tab() -> void:
	var data := _sd()
	var list := Widgets.PickList.new()
	list.position = Vector2(PX, _cy)
	list.size = Vector2(PW, 3 * Widgets.PickList.ROW + 2.0)
	list.items = _shot_rows()
	list.selected = shot_sel
	list.reveal(shot_sel)
	list.picked.connect(_select_shot)
	_panel.add_child(list)
	_cy += list.size.y + 2.0
	_buttons([["AGGIUNGI", _add_shot], ["TOGLI", _remove_shot], ["SU", _move_shot.bind(-1)], ["GIU", _move_shot.bind(1)]])
	_shot_slider("GIRA", "yaw", -180, 180, Stage3D.CAM_YAW, true)
	_shot_slider("INCLINA", "pitch", 5, 89, Stage3D.CAM_PITCH, true)
	_shot_slider("DISTANZA", "zoom", 0.4, 2.5, 1.0, false)
	_shot_slider("CENTRO X", "x", -8.0, 8.0, 0.0, false)
	_shot_slider("CENTRO Y", "y", -4.0, 6.0, 0.0, false)
	# Tempi del giro: quanto resta qui, e quanto impiega per la successiva
	# (zero: stacco netto).
	_shot_slider("FERMA", "hold", 0.0, 30.0, Stage3D.TOUR_HOLD, false, 0.5, 1)
	_shot_slider("VIAGGIO", "move", 0.0, 30.0, Stage3D.TOUR_MOVE, false, 0.5, 1)
	var giro := str(data.get("giro", "tondo"))
	_buttons([["IN TONDO", _set_giro.bind("tondo"), giro != "tondo"], ["VA E VIENI", _set_giro.bind("va_e_vieni"), giro != "va_e_vieni"],
		["FERMA", _set_giro.bind("fermo"), giro != "fermo"]])
	_buttons([["FERMA LA PROVA" if stage.tour_preview else "PROVA IL GIRO", _toggle_tour],
		["CORNICE: " + ("SI" if _frame_on else "NO"), func() -> void:
			_frame_on = not _frame_on
			_rebuild()]])
	if stage.tour_length() > 0.0:
		_slider("TEMPO", 0.0, stage.tour_length(), 0.1, 0.0,
			func() -> float: return fposmod(stage._tour_time, maxf(0.1, stage.tour_length())) if stage.tour_preview else 0.0,
			func(v: float) -> void:
				stage.tour_preview = true
				stage.tour_paused = true
				stage._tour_time = v, 1)


## Una nuova inquadratura, uguale a quella scelta, subito dopo di lei.
func _add_shot() -> void:
	_stop_tour()
	_shots().insert(shot_sel + 1, _shot().duplicate(true))
	shot_sel += 1
	stage.shot_index = shot_sel
	_touch_set()
	_rebuild()


func _remove_shot() -> void:
	if _shots().size() <= 1:
		_say("NE SERVE ALMENO UNA")
		return
	_stop_tour()
	_shots().remove_at(shot_sel)
	shot_sel = mini(shot_sel, _shots().size() - 1)
	stage.shot_index = shot_sel
	_touch_set()
	_rebuild()


func _move_shot(direction: int) -> void:
	var to := shot_sel + direction
	if to < 0 or to >= _shots().size():
		return
	_stop_tour()
	var shots := _shots()
	var moved: Dictionary = shots[shot_sel]
	shots[shot_sel] = shots[to]
	shots[to] = moved
	shot_sel = to
	stage.shot_index = shot_sel
	_touch_set()
	_rebuild()


func _set_giro(value: String) -> void:
	_sd()["giro"] = value
	_touch_set()
	_rebuild()


func _toggle_tour() -> void:
	if stage.tour_preview:
		_stop_tour()
	elif stage.tour_length() <= 0.0:
		_say("SERVONO DUE INQUADRATURE")
		return
	else:
		stage.tour_preview = true
		stage.tour_paused = false
		stage.restart_tour()
	_rebuild()


## Ferma la prova del giro e torna sull'inquadratura scelta.
func _stop_tour(refresh: bool = true) -> void:
	if not stage.tour_preview:
		return
	stage.tour_preview = false
	stage.tour_paused = false
	if refresh and set_name != "":
		stage.apply_set(_sd(), false)


# --- Luce ----------------------------------------------------------------------

func _build_light_tab() -> void:
	var data := _sd()
	_title("SOLE")
	_slider("FORZA", 0.0, 3.0, 0.01, 1.0, func() -> float: return float((data.get("light", {}) as Dictionary).get("sun", 1.0)),
		func(v: float) -> void:
			if not data.has("light"):
				data["light"] = {}
			data["light"]["sun"] = v
			_touch_set())
	_title("COLORE DEL FONDO")
	_color_chooser(func() -> Color: return Color(str((data.get("light", {}) as Dictionary).get("sky", "161b46"))),
		func(c: Color) -> void:
			if not data.has("light"):
				data["light"] = {}
			data["light"]["sky"] = Data.hex(c)
			_touch_set(), true)
	_gap()
	var decor := bool(data.get("decor", true))
	_buttons([["ARREDO DI BASE: " + ("SI" if decor else "NO"), func() -> void:
		data["decor"] = not decor
		_touch_set()
		_rebuild()]])
	if str(data["base"]) == "rail":
		_title("TRATTO IN ANTEPRIMA", UI.CREAM)
		_chooser(stage.segment, func(direction: int) -> void:
			stage.segment = SEGMENTS[posmod(SEGMENTS.find(stage.segment) + direction, SEGMENTS.size())]
			_rebuild())


# === Uscita ==================================================================

func _ask_exit() -> void:
	if _dirty_models.is_empty() and not _dirty_set:
		closed.emit()
		return
	for child in _confirm.get_children():
		_confirm.remove_child(child)
		child.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(UI.NAVY, 0.8)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.draw.connect(func() -> void:
		UI.plate(shade, Rect2(140, 96, 200, 78), UI.PANEL, UI.GOLD)
		UI.text(shade, UI.medium(), Rect2(140, 100, 200, 16), "MODIFICHE NON SALVATE", UI.MEDIUM, UI.YELLOW))
	_confirm.add_child(shade)
	_button(_confirm, "SALVA ED ESCI", Rect2(150, 122, 180, BTN + 2), func() -> void:
		_save_models()
		_save_set()
		closed.emit())
	_button(_confirm, "ESCI SENZA SALVARE", Rect2(150, 138, 180, BTN + 2), func() -> void:
		for id: String in _dirty_models:
			Data.reload_model(id)
		if set_name != "":
			Data.reload_set(set_name)
		closed.emit())
	_button(_confirm, "RESTA IN OFFICINA", Rect2(150, 154, 180, BTN + 2), func() -> void: _confirm.visible = false)
	_confirm.visible = true


# === Mouse nella scena =======================================================

func _texel() -> float:
	return stage.camera.size / float(Stage3D.RENDER_SIZE.y)


## Il raggio che parte dal puntatore: [origine, direzione].
func _ray(mouse: Vector2) -> Array:
	var point := mouse + Stage3D.MARGIN - stage.pixel_offset
	return [stage.camera.project_ray_origin(point), stage.camera.project_ray_normal(point)]


## Distanza a cui il raggio tocca un pezzo, o INF se lo manca.
func _hit_mesh(node: MeshInstance3D, ray: Array) -> float:
	if node == null or node.mesh == null or not node.is_visible_in_tree():
		return INF
	var inverse := node.global_transform.affine_inverse()
	var from: Vector3 = inverse * (ray[0] as Vector3)
	var to: Vector3 = inverse * ((ray[0] as Vector3) + (ray[1] as Vector3) * 400.0)
	var hit: Variant = node.mesh.get_aabb().intersects_segment(from, to)
	if hit == null:
		return INF
	return ((node.global_transform * (hit as Vector3)) - (ray[0] as Vector3)).length()


func _hit_tree(root: Node, ray: Array) -> float:
	var best := INF
	if root is MeshInstance3D and not (root.mesh is QuadMesh):
		best = _hit_mesh(root, ray)
	for child in root.get_children():
		best = minf(best, _hit_tree(child, ray))
	return best


## Dove il raggio incontra il piano orizzontale all'altezza data.
func _on_plane(ray: Array, height: float) -> Vector3:
	var origin: Vector3 = ray[0]
	var dir: Vector3 = ray[1]
	if absf(dir.y) < 0.001:
		return origin
	return origin + dir * ((height - origin.y) / dir.y)


func _on_scene_input(event: InputEvent) -> void:
	if _confirm.visible:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(event.position)
			else:
				_drag = ""
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_wheel(1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0, event.shift_pressed)
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			_pan(event.relative)
		elif event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_turn(event.relative)
		elif event.button_mask & MOUSE_BUTTON_MASK_LEFT and _drag != "":
			_move(event.position, event.relative, event.shift_pressed)


func _press(mouse: Vector2) -> void:
	var ray := _ray(mouse)
	if mode == "models":
		var best := -1
		var best_distance := INF
		for i in _parts().size() + _added().size():
			var distance := _hit_mesh(_part_node(i), ray)
			if distance < best_distance:
				best_distance = distance
				best = i
		part_picked.emit(best, _palette_index(best))
		if model_tab == "colori":
			if best >= 0 and best < _parts().size():
				var base: Variant = Tweaks.base_color(_parts()[best])
				var palette := Tweaks.palette(_shown())
				for i in palette.size():
					if base != null and (palette[i]["color"] as Color).is_equal_approx(base):
						color_sel = i
				_rebuild()
			return
		if model_tab != "pezzi":
			if best < 0:
				return
			model_tab = "pezzi"
		part_sel = best
		_drag = "part" if best >= 0 else ""
		_rebuild()
		return
	if set_name == "":
		return
	# Scenografie: prima gli oggetti, poi gli attori.
	var props := _props()
	var found := -1
	var found_distance := INF
	for i in props.size():
		var holder: Node3D = stage.set_holders[i][0]
		var distance := INF
		if SetProps.is_marker(props[i]):
			if stage.screen_position(holder.global_position).distance_to(mouse) < 7.0:
				distance = 0.0
		elif not SiteSets.is_backdrop(str(props[i].get("type", ""))):
			distance = _hit_tree(holder, ray)
		if distance < found_distance:
			found_distance = distance
			found = i
	var actor := ""
	for key: String in ["player", "enemy", "parked"]:
		var root := _actor_root(key)
		if root != null and not (stage.site != "" and key == "enemy"):
			var distance := _hit_tree(root, ray)
			if distance < found_distance:
				found_distance = distance
				actor = key
				found = -1
	var changed := found != prop_sel or actor != actor_sel
	prop_sel = found
	actor_sel = actor
	_drag = ""
	if found >= 0:
		var pos := Data.vec(props[found].get("pos"), Vector3.ZERO)
		_drag = "prop"
		_drag_offset = _on_plane(ray, pos.y) - pos
		if set_tab != "oggetti":
			set_tab = "oggetti"
			changed = true
	elif actor != "":
		_drag = "actor"
		_drag_offset = _on_plane(ray, 0.0) - _actor_pos(actor)
		if set_tab != "attori":
			set_tab = "attori"
			changed = true
	if changed:
		_rebuild()


func _actor_root(key: String) -> Node3D:
	var rail := stage.scenario == "rail"
	var d: Dictionary
	match key:
		"player":
			d = stage.model_shown(stage.vehicle if rail else stage.character)
		"enemy":
			if stage.foes.is_empty():
				return null
			d = stage.foes[0]["d"]
		_:
			if rail:
				return null
			d = stage.model_shown(stage.vehicle)
	return d.get("root")


func _move(mouse: Vector2, relative: Vector2, vertical: bool) -> void:
	var ray := _ray(mouse)
	match _drag:
		"part":
			var node := _part_node(part_sel)
			if node == null:
				return
			# Nel piano dello schermo, riportato nello spazio del gruppo del pezzo.
			var world := (stage.camera.global_basis.x * relative.x - stage.camera.global_basis.y * relative.y) * _texel()
			var parent: Node3D = node.get_parent()
			var local := parent.global_transform.basis.inverse() * world
			_part_set(part_sel, "pos", _part_get(part_sel, "pos") + local)
		"prop":
			var spec: Dictionary = _props()[prop_sel]
			var pos := Data.vec(spec.get("pos"), Vector3.ZERO)
			if vertical:
				pos.y -= relative.y * _texel() / maxf(0.2, cos(stage.cam_pitch))
				_drag_offset = _on_plane(ray, pos.y) - pos
			else:
				var hit := _on_plane(ray, pos.y) - _drag_offset
				pos = Vector3(hit.x, pos.y, hit.z)
			spec["pos"] = Data.arr(pos)
			_touch_set()
		"actor":
			var hit := _on_plane(ray, 0.0) - _drag_offset
			var pos := _actor_pos(actor_sel)
			_set_actor_pos(actor_sel, Vector3(hit.x, pos.y, hit.z))


func _turn(relative: Vector2) -> void:
	if mode == "models":
		stage.edit_yaw -= relative.x * 0.012
		stage.edit_pitch = clampf(stage.edit_pitch + relative.y * 0.008, 0.05, 1.45)
	elif set_name == "":
		return
	elif prop_sel >= 0 and set_tab != "camera":
		var spec: Dictionary = _props()[prop_sel]
		spec["yaw"] = snappedf(wrapf(float(spec.get("yaw", 0.0)) + relative.x * 0.03, -PI, PI), 0.001)
		_touch_set()
	else:
		# Niente oggetto scelto: il tasto destro gira e inclina l'inquadratura.
		_stop_tour(false)
		var shot := _shot()
		_put(shot, "yaw", wrapf(float(shot.get("yaw", Stage3D.CAM_YAW)) - relative.x * 0.01, -PI, PI), Stage3D.CAM_YAW)
		_put(shot, "pitch", clampf(float(shot.get("pitch", Stage3D.CAM_PITCH)) + relative.y * 0.008, deg_to_rad(5), deg_to_rad(89)),
			Stage3D.CAM_PITCH)
		_touch_set()


## Tasto centrale: sposta il centro dell'inquadratura (nei modelli, il punto guardato).
func _pan(relative: Vector2) -> void:
	var world := (-stage.camera.global_basis.x * relative.x + stage.camera.global_basis.y * relative.y) * _texel()
	if mode == "models":
		stage.edit_focus += world
	elif set_name != "":
		_stop_tour(false)
		var shot := _shot()
		_put(shot, "x", clampf(float(shot.get("x", 0.0)) + world.x, -8.0, 8.0), 0.0)
		_put(shot, "y", clampf(float(shot.get("y", 0.0)) + world.y, -4.0, 6.0), 0.0)
		_touch_set()


func _wheel(direction: float, shift: bool) -> void:
	var factor := 1.06 if direction > 0.0 else 1.0 / 1.06
	if mode == "models":
		if shift and part_sel >= 0:
			_part_set(part_sel, "scale", _part_get(part_sel, "scale") * factor)
		else:
			stage.edit_size = clampf(stage.edit_size / factor, 0.8, 16.0)
	elif set_name == "":
		return
	elif prop_sel >= 0 and set_tab != "camera":
		var spec: Dictionary = _props()[prop_sel]
		spec["scale"] = Data.arr((Data.vec(spec.get("scale"), Vector3.ONE) * factor).clampf(0.1, 12.0))
		_touch_set()
	else:
		# Niente oggetto scelto: la rotella avvicina e allontana l'inquadratura.
		_stop_tour(false)
		var shot := _shot()
		_put(shot, "zoom", clampf(float(shot.get("zoom", 1.0)) / factor, 0.4, 2.5), 1.0)
		_touch_set()


# === Segni sopra la scena ====================================================

func _draw_overlay() -> void:
	if mode == "models":
		var node := _part_node(part_sel)
		if node != null and model_tab == "pezzi":
			_draw_box(node, UI.YELLOW)
		return
	if set_name == "":
		return
	if _frame_on:
		_draw_combat_frame()
	var props := _props()
	for i in mini(props.size(), stage.set_holders.size()):
		var holder: Node3D = stage.set_holders[i][0]
		if SetProps.is_marker(props[i]):
			var at := stage.screen_position(holder.global_position).round()
			var color := Color(str(props[i].get("color", "ffffff")))
			UI.pixel_icon(_overlay, ["..xxx..", ".xooox.", "xooooox", "xooooox", "xooooox", ".xooox.", "..xxx.."],
				at - Vector2(3, 3), 1.0, {"x": UI.NAVY, "o": color})
			if i == prop_sel:
				_frame(Rect2(at - Vector2(5, 5), Vector2(11, 11)), UI.YELLOW)
		elif i == prop_sel:
			_draw_tree_box(holder, UI.YELLOW)
	if actor_sel != "":
		var root := _actor_root(actor_sel)
		if root != null:
			var at := stage.screen_position(root.global_position).round()
			for x: float in [-9.0, 6.0]:
				_overlay.draw_rect(Rect2(at + Vector2(x, 0), Vector2(4, 1)), UI.YELLOW)
			_overlay.draw_rect(Rect2(at + Vector2(0, -4), Vector2(1, 9)), UI.YELLOW)


## Gli ingombri dell'interfaccia dello scontro, per capire cosa resterà coperto.
## Le misure ricalcano hud_view.gd e main.gd: se là cambiano, vanno riviste.
func _draw_combat_frame() -> void:
	var shift := stage.view_shift.round()
	var rail := stage.scenario == "rail"
	var zones: Array = [["CARTE", Rect2(126, 212, 262, 58)], ["PLANCIA", HudView.BOARD], ["ENERGIA", Rect2(39, 250, 88, 16)],
		["TURNO", Rect2(4, 3, 70, 15)]]
	if rail:
		zones.append(["PERCORSO", Rect2(78, 3, 300, 30)])
		zones.append(["TACHIMETRO", Rect2(HudView.DIAL - Vector2(27, 27), Vector2(55, 55))])
	# Vita del giocatore, e nome, vita e intenzione del nemico: seguono i modelli.
	var player := stage.screen_position(stage.player_anchor()).round()
	zones.append(["VITA", Rect2(player - shift - Vector2(HudView.BAR_W / 2.0 + 1, 2), Vector2(HudView.BAR_W + 26, 7))])
	var enemy := stage.screen_position(stage.enemy_anchor(0)).round() - shift
	enemy = Vector2(clampf(enemy.x, 52.0, 428.0), maxf(enemy.y, 64.0))
	zones.append(["NEMICO", Rect2(enemy - Vector2(48, 30), Vector2(108, 38))])
	for zone: Array in zones:
		var rect := Rect2((zone[1] as Rect2).position + shift, (zone[1] as Rect2).size)
		_overlay.draw_rect(rect, Color(UI.NAVY, 0.55))
		_frame(rect, UI.CORAL)
		UI.text(_overlay, UI.small(), Rect2(rect.position + Vector2(2, 0), Vector2(rect.size.x - 2, 8)), str(zone[0]), UI.SMALL,
			UI.CORAL, HORIZONTAL_ALIGNMENT_LEFT)
	# Il bordo dello schermo di gioco.
	_frame(Rect2(shift, UI.SCREEN), UI.CREAM)


## Il contorno di un pezzo: gli otto spigoli della sua scatola, a pixel interi.
func _draw_box(node: MeshInstance3D, color: Color) -> void:
	if node.mesh == null:
		return
	var box := node.mesh.get_aabb()
	var corners: Array = []
	for i in 8:
		corners.append(stage.screen_position(node.global_transform * box.get_endpoint(i)))
	for edge: Array in [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]:
		_pixel_line(corners[edge[0]], corners[edge[1]], color)


## Il rettangolo sullo schermo che contiene tutto un oggetto.
func _draw_tree_box(root: Node3D, color: Color) -> void:
	var rect := Rect2()
	var first := true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node: MeshInstance3D = node
		if mesh_node.mesh == null or mesh_node.mesh is QuadMesh:
			continue
		var box := mesh_node.mesh.get_aabb()
		for i in 8:
			var point := stage.screen_position(mesh_node.global_transform * box.get_endpoint(i))
			if first:
				rect = Rect2(point, Vector2.ZERO)
				first = false
			else:
				rect = rect.expand(point)
	if not first:
		_frame(Rect2(rect.position.round() - Vector2(2, 2), rect.size.round() + Vector2(4, 4)), color)


## Cornice vuota spessa un pixel esatto.
func _frame(rect: Rect2, color: Color) -> void:
	_overlay.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), color)
	_overlay.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 1), Vector2(rect.size.x, 1)), color)
	_overlay.draw_rect(Rect2(rect.position, Vector2(1, rect.size.y)), color)
	_overlay.draw_rect(Rect2(rect.position + Vector2(rect.size.x - 1, 0), Vector2(1, rect.size.y)), color)


func _pixel_line(from: Vector2, to: Vector2, color: Color) -> void:
	var steps := int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
	if steps > 600:
		return
	for i in steps + 1:
		var p := from.lerp(to, float(i) / maxf(1.0, steps)).round()
		_overlay.draw_rect(Rect2(p, Vector2.ONE), color)
