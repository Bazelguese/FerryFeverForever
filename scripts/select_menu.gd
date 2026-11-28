extends Control
## Menu di scelta: corporazione, personaggio, mezzo e tipo di scontro.
## Mostra anche gli oggetti di partenza e il mazzo che ne risulta.

const Roster := preload("res://scripts/roster.gd")
const CardDB := preload("res://scripts/card_db.gd")
const CardView := preload("res://scripts/card_view.gd")
const UI := preload("res://scripts/ui.gd")

signal confirmed(character: String, vehicle: String, scenario: String)

var corporation := Roster.DEFAULT_CORPORATION
var character := Roster.DEFAULT_CHARACTER
var vehicle := Roster.DEFAULT_VEHICLE
var scenario := "rail"

var _dynamic: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background := ColorRect.new()
	background.color = UI.NAVY
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_dynamic = Control.new()
	_dynamic.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dynamic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dynamic)
	_rebuild()


func _rebuild() -> void:
	for child in _dynamic.get_children():
		child.queue_free()
	var corp: Dictionary = Roster.CORPORATIONS[corporation]

	_label("SCEGLI LA SQUADRA", Rect2(30, 6, 380, 50), 44, UI.YELLOW, true)

	# Corporazione.
	_label("CORPORAZIONE", Rect2(430, 12, 150, 40), 24, UI.STEEL, true)
	var x := 580.0
	for id: String in Roster.CORPORATIONS:
		var button := _choice(str(Roster.CORPORATIONS[id]["name"]).to_upper(), Rect2(x, 12, 330, 40), id == corporation)
		button.pressed.connect(_pick_corporation.bind(id))
		x += 340.0
	_label("TEMA: %s" % str(corp["theme"]).to_upper(), Rect2(x + 10, 12, 330, 40), 22, UI.CREAM, true)

	# Personaggio e mezzo.
	_unit_panel("PERSONAGGIO", corp["characters"], character, Rect2(30, 62, 600, 288), _pick_character)
	_unit_panel("MEZZO", corp["vehicles"], vehicle, Rect2(650, 62, 600, 288), _pick_vehicle)

	# Mazzo di partenza, nella faccia dello scontro scelto.
	var label := "MAZZO DI PARTENZA — %s  (passa sopra una carta per leggere entrambe le facce)" % (
		str(CardDB.SCENARIO_LABELS[scenario]).to_upper())
	_label(label, Rect2(30, 356, 1220, 26), 20, UI.STEEL, true)
	var counts := {}
	var order: Array[String] = []
	for id: String in Roster.deck(character, vehicle):
		if not counts.has(id):
			counts[id] = 0
			order.append(id)
		counts[id] += 1
	var step := 155.0
	var left := (1280.0 - (order.size() - 1) * step - CardView.SIZE.x) / 2.0
	for i in order.size():
		var view := CardView.new()
		_dynamic.add_child(view)
		view.setup(order[i], scenario)
		view.position = Vector2(left + i * step, 394)
		_label("x %d" % counts[order[i]], Rect2(left + i * step, 608, CardView.SIZE.x, 24), 22, UI.CREAM, true,
			HORIZONTAL_ALIGNMENT_CENTER)

	# Tipo di scontro e avvio.
	_label("SCONTRO", Rect2(30, 654, 110, 44), 24, UI.STEEL, true)
	var rail := _choice("IN CORSA", Rect2(140, 652, 170, 48), scenario == "rail")
	rail.pressed.connect(_pick_scenario.bind("rail"))
	var foot := _choice("A PIEDI", Rect2(320, 652, 170, 48), scenario == "foot")
	foot.pressed.connect(_pick_scenario.bind("foot"))
	var hp := Roster.max_hp(character, vehicle)
	_label("Vita unica: %d   ·   12 carte   ·   costi e numeri sono segnaposto" % hp,
		Rect2(510, 654, 500, 44), 18, UI.CREAM, false)
	var go := UI.make_button("INIZIA", 34)
	go.position = Vector2(1040, 646)
	go.size = Vector2(210, 58)
	go.pressed.connect(func() -> void: confirmed.emit(character, vehicle, scenario))
	_dynamic.add_child(go)


func _unit_panel(heading: String, ids: Array, selected: String, rect: Rect2, on_pick: Callable) -> void:
	var panel := ColorRect.new()
	panel.color = UI.PANEL
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dynamic.add_child(panel)
	_label(heading, Rect2(rect.position + Vector2(12, 4), Vector2(200, 28)), 24, UI.STEEL, true)
	_label("VITA %d" % Roster.get_unit(selected)["hp"], Rect2(rect.end.x - 212, rect.position.y + 4, 200, 28), 24,
		UI.CREAM, true, HORIZONTAL_ALIGNMENT_RIGHT)
	var width := (rect.size.x - 24.0 - (ids.size() - 1) * 10.0) / ids.size()
	for i in ids.size():
		var id: String = ids[i]
		var button := _choice(Roster.unit_name(id).to_upper(),
			Rect2(rect.position + Vector2(12 + i * (width + 10.0), 34), Vector2(width, 42)), id == selected)
		button.pressed.connect(on_pick.bind(id))
	var unit := Roster.get_unit(selected)
	var x := rect.position.x + 14.0
	var w := rect.size.x - 28.0
	_label(unit["style"], Rect2(x, rect.position.y + 82, w, 44), 18, UI.CREAM, false)
	_label("OGGETTO DI PARTENZA", Rect2(x, rect.position.y + 128, w, 22), 20, UI.YELLOW, true)
	_label("In corsa: %s" % unit["object"]["rail"], Rect2(x, rect.position.y + 152, w, 66), 18,
		UI.CREAM if scenario == "rail" else UI.STEEL, false)
	_label("A piedi: %s" % unit["object"]["foot"], Rect2(x, rect.position.y + 220, w, 66), 18,
		UI.CREAM if scenario == "foot" else UI.STEEL, false)


func _choice(text: String, rect: Rect2, selected: bool) -> Button:
	var button := UI.make_button(text, 28, selected)
	button.position = rect.position
	button.size = rect.size
	_dynamic.add_child(button)
	return button


func _label(text: String, rect: Rect2, font_size: int, color: Color, heading: bool,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	# L'a capo va impostato prima della dimensione, altrimenti l'etichetta si
	# allarga quanto il testo su una riga sola.
	label.autowrap_mode = TextServer.AUTOWRAP_OFF if heading else TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = heading
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if heading else VERTICAL_ALIGNMENT_TOP
	label.add_theme_font_override("font", UI.title() if heading else UI.body())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dynamic.add_child(label)
	return label


func _pick_corporation(id: String) -> void:
	corporation = id
	var corp: Dictionary = Roster.CORPORATIONS[id]
	if not corp["characters"].has(character):
		character = corp["characters"][0]
	if not corp["vehicles"].has(vehicle):
		vehicle = corp["vehicles"][0]
	_rebuild()


func _pick_character(id: String) -> void:
	character = id
	_rebuild()


func _pick_vehicle(id: String) -> void:
	vehicle = id
	_rebuild()


func _pick_scenario(id: String) -> void:
	scenario = id
	_rebuild()
