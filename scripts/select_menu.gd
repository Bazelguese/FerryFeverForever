extends Control
## Menu di scelta della squadra: personaggio e mezzo in vetrina, in 3D, con i
## loro oggetti di partenza; il mazzo si apre a parte. Griglia a 480x270.

const Roster := preload("res://scripts/roster.gd")
const CardDB := preload("res://scripts/card_db.gd")
const CardView := preload("res://scripts/card_view.gd")
const InfoBox := preload("res://scripts/info_box.gd")
const PlateButton := preload("res://scripts/plate_button.gd")
const LineButton := preload("res://scripts/line_button.gd")
const Showcase := preload("res://scripts/showcase3d.gd")
const POST := preload("res://shaders/pixel_post.gdshader")
const Palette := preload("res://scripts/palette.gd")
const UI := preload("res://scripts/ui.gd")
const Sound := preload("res://scripts/sound.gd")

signal confirmed(character: String, vehicle: String, scenario: String)
## Premuto il pulsante OFFICINA (c'è solo se show_workshop è vero).
signal workshop_requested

## Le due vetrine e, sotto, le due schede.
const LEFT_WIN := Rect2(6, 26, 231, 138)
const RIGHT_WIN := Rect2(243, 26, 231, 138)
const LEFT_INFO := Rect2(6, 167, 231, 74)
const RIGHT_INFO := Rect2(243, 167, 231, 74)
const DECK_PANEL := Rect2(4, 36, 472, 198)

var corporation := Roster.DEFAULT_CORPORATION
var character := Roster.DEFAULT_CHARACTER
var vehicle := Roster.DEFAULT_VEHICLE
## Faccia delle carte mostrata. Se choose_fight è vero è anche il tipo di
## scontro che parte; dalla mappa invece lo scontro lo decide il nodo.
var scenario := "rail"
var choose_fight := true
var deck_open := false
var show_workshop := false

var _viewports: Array[SubViewport] = []
var _shows: Array[Showcase] = []
var _overlay: Control
var _dynamic: Control
var _deck_layer: Control
var _info: InfoBox
var _counts: Array = []
var _time := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for win: Rect2 in [LEFT_WIN, RIGHT_WIN]:
		var inner := win.grow(-1.0)
		var viewport := SubViewport.new()
		viewport.size = Vector2i(inner.size)
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(viewport)
		var show := Showcase.new()
		show.pixel_height = inner.size.y
		viewport.add_child(show)
		var screen := TextureRect.new()
		screen.texture = viewport.get_texture()
		screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		screen.position = inner.position
		screen.size = inner.size
		screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var post := ShaderMaterial.new()
		post.shader = POST
		Palette.apply(post)
		screen.material = post
		add_child(screen)
		_viewports.append(viewport)
		_shows.append(show)
		# Trascinando sulla vetrina si gira il modello.
		var grab := Control.new()
		grab.position = inner.position
		grab.size = inner.size
		grab.mouse_default_cursor_shape = Control.CURSOR_DRAG
		grab.gui_input.connect(_on_grab_input.bind(show))
		add_child(grab)
	_overlay = _layer()
	_overlay.draw.connect(_draw_overlay)
	_dynamic = _layer()
	_deck_layer = _layer()
	_deck_layer.draw.connect(_draw_deck)
	_info = InfoBox.new()
	_info.visible = false
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.z_index = 20
	add_child(_info)
	visibility_changed.connect(_on_visibility_changed)
	rebuild()


## Rifà i modelli in vetrina: serve dopo che l'officina li ha ritoccati.
func refresh_models() -> void:
	for show in _shows:
		var id := show.unit_id
		show.unit_id = ""
		show.show_unit(id)


func _on_grab_input(event: InputEvent, show: Showcase) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		show.drag(event.relative.x * 0.035)


func _layer() -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


## Le vetrine si fermano quando il menu è nascosto.
func _on_visibility_changed() -> void:
	for viewport in _viewports:
		viewport.render_target_update_mode = (SubViewport.UPDATE_ALWAYS if is_visible_in_tree()
			else SubViewport.UPDATE_DISABLED)


func _process(delta: float) -> void:
	_time += delta
	if is_visible_in_tree():
		_overlay.queue_redraw()


func rebuild() -> void:
	if _dynamic == null:
		return
	for layer: Control in [_dynamic, _deck_layer]:
		for child in layer.get_children():
			child.queue_free()
	_info.visible = false
	_shows[0].show_unit(character)
	_shows[1].show_unit(vehicle)
	var corp: Dictionary = Roster.CORPORATIONS[corporation]
	var corps: Array = Roster.CORPORATIONS.keys()

	# Frecce: corporazione, personaggio, mezzo.
	_arrows(Rect2(150, 3, 180, 17), corps, corporation, _pick_corporation)
	_arrows(_name_rect(LEFT_WIN), corp["characters"], character, _pick_character)
	_arrows(_name_rect(RIGHT_WIN), corp["vehicles"], vehicle, _pick_vehicle)

	var deck := _button("VEDI IL MAZZO", Rect2(6, 246, 96, 19), _dynamic)
	deck.sound = "page"
	deck.pressed.connect(_toggle_deck.bind(true))
	_face_buttons(_dynamic, 160.0, 246.0)
	if show_workshop:
		var shop: PlateButton = LineButton.create("OFFICINA", UI.SMALL)
		shop.position = Vector2(424, 2)
		shop.size = Vector2(50, 10)
		shop.pressed.connect(func() -> void: workshop_requested.emit())
		_dynamic.add_child(shop)
	var go := _button("INIZIA", Rect2(400, 244, 74, 22), _dynamic)
	go.sound = "confirm"
	go.pressed.connect(func() -> void: confirmed.emit(character, vehicle, scenario))

	if deck_open:
		_build_deck()
	queue_redraw()
	_overlay.queue_redraw()
	_deck_layer.queue_redraw()


## Il mazzo di partenza, aperto sopra il menu.
func _build_deck() -> void:
	# Blocca i pulsanti che stanno sotto.
	var shade := ColorRect.new()
	shade.color = Color(UI.BLACK, 0.8)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_deck_layer.add_child(shade)
	_deck_layer.move_child(shade, 0)
	shade.show_behind_parent = true
	_counts.clear()
	var order: Array[String] = []
	var counts := {}
	for id: String in Roster.deck(character, vehicle):
		if not counts.has(id):
			counts[id] = 0
			order.append(id)
		counts[id] += 1
	# Otto carte non stanno affiancate: si sovrappongono di poco, e quella
	# sotto il puntatore passa davanti.
	var room := DECK_PANEL.size.x - 12.0
	var step := floorf(minf(CardView.SIZE.x + 2.0, (room - CardView.SIZE.x) / maxf(1.0, order.size() - 1.0)))
	var left := roundf(DECK_PANEL.position.x + (DECK_PANEL.size.x - (order.size() - 1) * step - CardView.SIZE.x) / 2.0)
	var top := DECK_PANEL.position.y + 34.0
	for i in order.size():
		var view := CardView.new()
		_deck_layer.add_child(view)
		view.setup(order[i], scenario)
		view.rest_position = Vector2(left + i * step, top)
		view.position = view.rest_position
		view.hover_changed.connect(_on_card_hover)
		_counts.append({"x": left + i * step, "y": top + CardView.SIZE.y + 3.0, "count": counts[order[i]]})
	_face_buttons(_deck_layer, DECK_PANEL.position.x + 250.0, DECK_PANEL.position.y + 5.0)
	var close := _button("CHIUDI", Rect2(DECK_PANEL.end.x - 62, DECK_PANEL.end.y - 24, 56, 19), _deck_layer)
	close.sound = "close"
	close.pressed.connect(_toggle_deck.bind(false))


func _face_buttons(layer: Control, x: float, y: float) -> void:
	for i in 2:
		var face: String = ["rail", "foot"][i]
		var button := _button(str(CardDB.SCENARIO_LABELS[face]).to_upper(), Rect2(x + i * 66.0, y, 62, 19), layer)
		button.muted = face != scenario
		button.pressed.connect(_pick_scenario.bind(face))


# --- Disegno ---------------------------------------------------------------

func _draw() -> void:
	var small := UI.small()
	var medium := UI.medium()
	draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), UI.BLACK)
	# Fascia in alto.
	draw_rect(Rect2(0, 23, UI.SCREEN.x, 1), UI.FAINT)
	var corp: Dictionary = Roster.CORPORATIONS[corporation]
	UI.mono_text(self, 8, 15, "Scegli la squadra", UI.BONE, UI.MONO, false)
	UI.frame_box(self, Rect2(150, 3, 180, 17), UI.DIM, UI.BLACK)
	var corp_name := str(corp["name"]).to_upper()
	UI.mono_text(self, 240.0 - UI.mono_width(corp_name) / 2.0, 15, corp_name, UI.AMBER, UI.MONO, false)
	if not show_workshop:
		UI.text(self, small, Rect2(360, 3, 114, 8), "CORPORAZIONE", UI.SMALL, UI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.text(self, small, Rect2(360, 12, 114, 8), "TEMA: %s" % str(corp["theme"]).to_upper(), UI.SMALL, UI.BONE,
		HORIZONTAL_ALIGNMENT_RIGHT)

	# Cornici delle vetrine e schede.
	for win: Rect2 in [LEFT_WIN, RIGHT_WIN]:
		draw_rect(win, UI.DIM)
	_draw_info(character, LEFT_INFO)
	_draw_info(vehicle, RIGHT_INFO)

	UI.text(self, small, Rect2(108, 246, 50, 18), "SCONTRO" if choose_fight else "FACCIA", UI.SMALL, UI.DIM,
		HORIZONTAL_ALIGNMENT_RIGHT)
	UI.rich(self, 346, 259, [["Vita unica ", UI.BONE], [str(Roster.max_hp(character, vehicle)), UI.RED]])


## Sopra le vetrine: etichetta, vita e targa col nome.
func _draw_overlay() -> void:
	var small := UI.small()
	var medium := UI.medium()
	var entries := [["PERSONAGGIO", character, LEFT_WIN], ["MEZZO", vehicle, RIGHT_WIN]]
	for entry: Array in entries:
		var unit := Roster.get_unit(entry[1])
		var win: Rect2 = entry[2]
		var tag := Rect2(win.position + Vector2(4, 4), Vector2(UI.width(small, entry[0], UI.SMALL) + 8.0, 10))
		_overlay.draw_rect(tag, Color(UI.BLACK, 0.8))
		UI.text(_overlay, small, tag, entry[0], UI.SMALL, UI.DIM)
		var hp := "VITA %d" % unit["hp"]
		# Per i mezzi anche la velocità da cui partono in corsa.
		if unit.has("start_speed"):
			hp += "  VEL %d  URTO %d  STAZZA %d" % [unit["start_speed"], unit["impact"], unit["size"]]
		var hp_rect := Rect2(win.end.x - UI.width(small, hp, UI.SMALL) - 12.0, win.position.y + 4.0,
			UI.width(small, hp, UI.SMALL) + 8.0, 10)
		UI.frame_box(_overlay, hp_rect, UI.RED, Color(UI.BLACK, 0.8))
		UI.text(_overlay, small, hp_rect, hp, UI.SMALL, UI.BONE)
		UI.text(_overlay, small, Rect2(win.position.x, win.position.y + 16.0, win.size.x, 10), "TRASCINA PER GIRARE", UI.SMALL,
			Color(UI.BONE, 0.45))
		var name_rect := _name_rect(win)
		UI.frame_box(_overlay, name_rect, UI.DIM, Color(UI.BLACK, 0.9))
		var unit_name := str(unit["name"]).to_upper()
		UI.mono_text(_overlay, name_rect.get_center().x - UI.mono_width(unit_name) / 2.0, name_rect.position.y + 12.0, unit_name,
			UI.BONE, UI.MONO, false)


func _draw_info(id: String, rect: Rect2) -> void:
	var small := UI.small()
	var unit := Roster.get_unit(id)
	UI.frame_box(self, rect, UI.FAINT, UI.BLACK)
	var x := rect.position.x + 5.0
	var w := rect.size.x - 10.0
	var y := rect.position.y + 3.0
	y = _paragraph(str(unit["style"]), x, y, w, UI.BONE) + 2.0
	draw_rect(Rect2(x, y, w, 1), UI.FAINT)
	y += 2.0
	UI.text(self, small, Rect2(x, y, w, 9), "OGGETTO DI PARTENZA", UI.SMALL, UI.AMBER, HORIZONTAL_ALIGNMENT_LEFT)
	y += 9.0
	y = _paragraph("In corsa: %s" % unit["object"]["rail"], x, y, w, UI.BONE if scenario == "rail" else UI.DIM) + 1.0
	_paragraph("A piedi: %s" % unit["object"]["foot"], x, y, w, UI.BONE if scenario == "foot" else UI.DIM)


func _draw_deck() -> void:
	if not deck_open:
		return
	var small := UI.small()
	var medium := UI.medium()
	UI.frame_box(_deck_layer, DECK_PANEL, UI.DIM, UI.BLACK)
	UI.mono_text(_deck_layer, DECK_PANEL.position.x + 8.0, DECK_PANEL.position.y + 18.0, "Mazzo di partenza", UI.BONE, UI.MONO, false)
	UI.text(_deck_layer, small, Rect2(DECK_PANEL.position + Vector2(160, 5), Vector2(86, 18)), "FACCIA MOSTRATA", UI.SMALL, UI.DIM,
		HORIZONTAL_ALIGNMENT_RIGHT)
	for entry: Dictionary in _counts:
		UI.text(_deck_layer, small, Rect2(float(entry["x"]), float(entry["y"]), CardView.SIZE.x, 9), "X%d" % entry["count"],
			UI.SMALL, UI.DIM)
	UI.text(_deck_layer, small, Rect2(DECK_PANEL.position.x + 8.0, DECK_PANEL.end.y - 22.0, 380, 9),
		"12 CARTE: 6 DEL PERSONAGGIO E 6 DEL MEZZO. SCURE IN CORSA, CHIARE A PIEDI.", UI.SMALL, UI.BONE, HORIZONTAL_ALIGNMENT_LEFT)
	UI.text(_deck_layer, small, Rect2(DECK_PANEL.position.x + 8.0, DECK_PANEL.end.y - 13.0, 380, 9),
		"I PULSANTI IN ALTO CAMBIANO LA FACCIA MOSTRATA. COSTI E NUMERI SONO SEGNAPOSTO.", UI.SMALL, UI.DIM,
		HORIZONTAL_ALIGNMENT_LEFT)


## Testo su più righe; restituisce la y dopo l'ultima.
func _paragraph(text: String, x: float, y: float, w: float, color: Color) -> float:
	var small := UI.small()
	for line in UI.wrap(small, text.to_upper(), UI.SMALL, w):
		UI.text(self, small, Rect2(x, y, w, 9), line, UI.SMALL, color, HORIZONTAL_ALIGNMENT_LEFT)
		y += 8.0
	return y


# --- Pulsanti --------------------------------------------------------------

## Targa col nome, in basso al centro della vetrina.
func _name_rect(win: Rect2) -> Rect2:
	return Rect2(roundf(win.get_center().x - 62.0), win.end.y - 22.0, 124, 17)


## Due frecce ai lati di una targa, per scorrere le scelte.
func _arrows(rect: Rect2, ids: Array, current: String, on_pick: Callable) -> void:
	for dir: int in [-1, 1]:
		var x := rect.position.x - 19.0 if dir < 0 else rect.end.x + 2.0
		var button := _button("<" if dir < 0 else ">", Rect2(x, rect.position.y, 17, rect.size.y), _dynamic)
		button.disabled = ids.size() < 2
		button.sound = "switch"
		var next: String = ids[posmod(ids.find(current) + dir, ids.size())]
		button.pressed.connect(on_pick.bind(next))


func _button(text: String, rect: Rect2, layer: Control) -> PlateButton:
	var button: PlateButton = LineButton.create(text)
	button.position = rect.position
	button.size = rect.size
	layer.add_child(button)
	return button


func _on_card_hover(_view: Control, _inside: bool) -> void:
	pass


func _toggle_deck(open: bool) -> void:
	deck_open = open
	rebuild()


func _pick_corporation(id: String) -> void:
	corporation = id
	var corp: Dictionary = Roster.CORPORATIONS[id]
	if not corp["characters"].has(character):
		character = corp["characters"][0]
	if not corp["vehicles"].has(vehicle):
		vehicle = corp["vehicles"][0]
	rebuild()


func _pick_character(id: String) -> void:
	character = id
	rebuild()
	_landing()


func _pick_vehicle(id: String) -> void:
	vehicle = id
	rebuild()
	_landing()


## Il modello nuovo cade sulla pedana: il tonfo arriva quando tocca.
func _landing() -> void:
	Sound.play("thud", 1.0, 0.3, 0.7)


func _pick_scenario(id: String) -> void:
	scenario = id
	rebuild()
