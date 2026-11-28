extends Control
## Menu di scelta: corporazione, personaggio e mezzo. Mostra gli oggetti di
## partenza e il mazzo che ne risulta. Griglia a 480x270.

const Roster := preload("res://scripts/roster.gd")
const CardDB := preload("res://scripts/card_db.gd")
const CardView := preload("res://scripts/card_view.gd")
const InfoBox := preload("res://scripts/info_box.gd")
const PlateButton := preload("res://scripts/plate_button.gd")
const UI := preload("res://scripts/ui.gd")

signal confirmed(character: String, vehicle: String, scenario: String)

const LEFT := Rect2(6, 24, 231, 112)
const RIGHT := Rect2(243, 24, 231, 112)
const CARDS_TOP := 150.0

var corporation := Roster.DEFAULT_CORPORATION
var character := Roster.DEFAULT_CHARACTER
var vehicle := Roster.DEFAULT_VEHICLE
## Faccia delle carte mostrata. Se choose_fight è vero è anche il tipo di
## scontro che parte; dalla mappa invece lo scontro lo decide il nodo.
var scenario := "rail"
var choose_fight := true

var _dynamic: Control
var _info: InfoBox
var _counts: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dynamic = Control.new()
	_dynamic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dynamic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dynamic)
	_info = InfoBox.new()
	_info.visible = false
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.z_index = 20
	add_child(_info)
	rebuild()


func rebuild() -> void:
	if _dynamic == null:
		return
	for child in _dynamic.get_children():
		child.queue_free()
	_info.visible = false
	var corp: Dictionary = Roster.CORPORATIONS[corporation]

	var x := 196.0
	for id: String in Roster.CORPORATIONS:
		var button := _choice(str(Roster.CORPORATIONS[id]["name"]).to_upper(), Rect2(x, 4, 172, 15), id == corporation)
		button.pressed.connect(_pick_corporation.bind(id))
		x += 176.0

	_unit_buttons(corp["characters"], character, LEFT, _pick_character)
	_unit_buttons(corp["vehicles"], vehicle, RIGHT, _pick_vehicle)

	# Mazzo di partenza, nella faccia scelta. Otto carte non stanno affiancate:
	# si sovrappongono di poco, e quella sotto il puntatore passa davanti.
	_counts.clear()
	var order: Array[String] = []
	var counts := {}
	for id: String in Roster.deck(character, vehicle):
		if not counts.has(id):
			counts[id] = 0
			order.append(id)
		counts[id] += 1
	var step := minf(CardView.SIZE.x + 2.0, (UI.SCREEN.x - 8.0 - CardView.SIZE.x) / maxf(1.0, order.size() - 1.0))
	step = floorf(step)
	var left := roundf((UI.SCREEN.x - (order.size() - 1) * step - CardView.SIZE.x) / 2.0)
	for i in order.size():
		var view := CardView.new()
		_dynamic.add_child(view)
		view.setup(order[i], scenario)
		view.rest_position = Vector2(left + i * step, CARDS_TOP)
		view.position = view.rest_position
		view.hover_changed.connect(_on_card_hover)
		_counts.append({"x": left + i * step, "count": counts[order[i]]})

	var rail := _choice("IN CORSA", Rect2(58, 248, 62, 17), scenario == "rail")
	rail.pressed.connect(_pick_scenario.bind("rail"))
	var foot := _choice("A PIEDI", Rect2(124, 248, 62, 17), scenario == "foot")
	foot.pressed.connect(_pick_scenario.bind("foot"))
	var go: PlateButton = PlateButton.make("INIZIA")
	go.position = Vector2(400, 246)
	go.size = Vector2(74, 21)
	go.pressed.connect(func() -> void: confirmed.emit(character, vehicle, scenario))
	_dynamic.add_child(go)
	queue_redraw()


func _draw() -> void:
	var small := UI.small()
	var medium := UI.medium()
	draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), UI.NAVY)
	var corp: Dictionary = Roster.CORPORATIONS[corporation]
	UI.text(self, medium, Rect2(8, 4, 130, 14), "SCEGLI LA SQUADRA", UI.MEDIUM, UI.YELLOW, HORIZONTAL_ALIGNMENT_LEFT)
	UI.text(self, small, Rect2(134, 4, 58, 14), "CORPORAZIONE", UI.SMALL, UI.STEEL, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.text(self, small, Rect2(374, 4, 104, 14), "TEMA: %s" % str(corp["theme"]).to_upper(), UI.SMALL, UI.CREAM,
		HORIZONTAL_ALIGNMENT_LEFT)

	_draw_unit("PERSONAGGIO", character, LEFT)
	_draw_unit("MEZZO", vehicle, RIGHT)

	UI.text(self, small, Rect2(8, 138, 464, 9), "MAZZO DI PARTENZA, FACCIA %s. PASSA SOPRA UNA CARTA PER LEGGERLE ENTRAMBE." % (
		str(CardDB.SCENARIO_LABELS[scenario]).to_upper()), UI.SMALL, UI.STEEL, HORIZONTAL_ALIGNMENT_LEFT)
	for entry: Dictionary in _counts:
		UI.text(self, small, Rect2(float(entry["x"]), CARDS_TOP + CardView.SIZE.y + 2.0, CardView.SIZE.x, 9),
			"X%d" % entry["count"], UI.SMALL, UI.CREAM)

	UI.text(self, small, Rect2(8, 248, 48, 16), "SCONTRO" if choose_fight else "FACCIA", UI.SMALL, UI.STEEL,
		HORIZONTAL_ALIGNMENT_LEFT)
	UI.text(self, small, Rect2(194, 246, 200, 9), "VITA UNICA %d   12 CARTE" % Roster.max_hp(character, vehicle),
		UI.SMALL, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	UI.text(self, small, Rect2(194, 256, 200, 9), "COSTI E NUMERI SONO SEGNAPOSTO", UI.SMALL, UI.STEEL,
		HORIZONTAL_ALIGNMENT_LEFT)


func _draw_unit(heading: String, id: String, rect: Rect2) -> void:
	var small := UI.small()
	var unit := Roster.get_unit(id)
	UI.plate(self, rect, UI.PANEL, UI.STEEL_DARK)
	var x := rect.position.x + 5.0
	var w := rect.size.x - 10.0
	UI.text(self, small, Rect2(x, rect.position.y + 2, 100, 9), heading, UI.SMALL, UI.STEEL, HORIZONTAL_ALIGNMENT_LEFT)
	UI.text(self, small, Rect2(x, rect.position.y + 2, w, 9), "VITA %d" % unit["hp"], UI.SMALL, UI.CREAM,
		HORIZONTAL_ALIGNMENT_RIGHT)
	var y := rect.position.y + 30.0
	y = _paragraph(str(unit["style"]), x, y, w, UI.CREAM) + 3.0
	UI.text(self, small, Rect2(x, y, w, 9), "OGGETTO DI PARTENZA", UI.SMALL, UI.YELLOW, HORIZONTAL_ALIGNMENT_LEFT)
	y += 9.0
	y = _paragraph("In corsa: %s" % unit["object"]["rail"], x, y, w, UI.CREAM if scenario == "rail" else UI.STEEL) + 2.0
	_paragraph("A piedi: %s" % unit["object"]["foot"], x, y, w, UI.CREAM if scenario == "foot" else UI.STEEL)


## Testo su più righe; restituisce la y dopo l'ultima.
func _paragraph(text: String, x: float, y: float, w: float, color: Color) -> float:
	var small := UI.small()
	for line in UI.wrap(small, text.to_upper(), UI.SMALL, w):
		UI.text(self, small, Rect2(x, y, w, 9), line, UI.SMALL, color, HORIZONTAL_ALIGNMENT_LEFT)
		y += 8.0
	return y


func _unit_buttons(ids: Array, selected: String, rect: Rect2, on_pick: Callable) -> void:
	var width := floorf((rect.size.x - 10.0 - (ids.size() - 1) * 4.0) / ids.size())
	for i in ids.size():
		var id: String = ids[i]
		var button := _choice(Roster.unit_name(id).to_upper(),
			Rect2(rect.position + Vector2(5 + i * (width + 4.0), 12), Vector2(width, 15)), id == selected)
		button.pressed.connect(on_pick.bind(id))


func _choice(text: String, rect: Rect2, selected: bool) -> PlateButton:
	var button: PlateButton = PlateButton.make(text)
	button.muted = not selected
	button.position = rect.position
	button.size = rect.size
	_dynamic.add_child(button)
	return button


func _on_card_hover(view: Control, inside: bool) -> void:
	if inside:
		_info.show_card(view.card_id, scenario, Rect2(view.rest_position, CardView.SIZE))
	else:
		_info.visible = false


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


func _pick_vehicle(id: String) -> void:
	vehicle = id
	rebuild()


func _pick_scenario(id: String) -> void:
	scenario = id
	rebuild()
