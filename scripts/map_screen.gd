extends Control
## La mappa giocabile: lo spaccato del pianeta, con i nodi cliccabili.

const MapData := preload("res://scripts/map_data.gd")
const MapSection := preload("res://scripts/map_section.gd")
const UI := preload("res://scripts/ui.gd")

signal node_chosen(id: int)

const LOW_RES := Vector2i(427, 240)
const SCALE := 3.0

var data: MapData
var player_hp := 0
var player_max_hp := 0
var section: MapSection
var overlay: Control
var time := 0.0
## Vero mentre il carrello viaggia o si sta entrando in uno scontro: in quel
## momento non si può scegliere un altro nodo. Lo riapre chi gestisce il giro.
var busy := false
var mouse_pos := Vector2(-100, -100)
## Avviso mostrato al centro (eventi e soste segnaposto, fine strato).
var notice_title := ""
var notice_text := ""
var notice_button: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var viewport := SubViewport.new()
	viewport.size = LOW_RES
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	section = MapSection.new()
	section.data = data
	viewport.add_child(section)
	var screen := TextureRect.new()
	screen.texture = viewport.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.stretch_mode = TextureRect.STRETCH_SCALE
	screen.size = Vector2(LOW_RES) * SCALE
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)

	notice_button = Button.new()
	notice_button.add_theme_font_override("font", UI.title())
	notice_button.add_theme_font_size_override("font_size", 28)
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		notice_button.add_theme_color_override(color_name, UI.NAVY)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = UI.CREAM if state in ["hover", "pressed"] else UI.YELLOW
		box.border_color = UI.NAVY
		box.set_border_width_all(4)
		box.anti_aliasing = false
		notice_button.add_theme_stylebox_override(state, box)
	notice_button.position = Vector2(540, 410)
	notice_button.size = Vector2(200, 52)
	notice_button.visible = false
	add_child(notice_button)


func set_data(value: MapData) -> void:
	data = value
	if section:
		section.data = value
		section.travel_from = -1
		section.travel_t = 1.0


func node_rect(id: int) -> Rect2:
	var p := section.node_pos(id) * SCALE
	return Rect2(p - Vector2(27, 27), Vector2(54, 54))


func _process(delta: float) -> void:
	time += delta
	var hover := -1
	if not busy and notice_title == "":
		for id in data.children(data.current):
			if node_rect(id).has_point(mouse_pos):
				hover = id
	section.hover = hover
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hover >= 0 else Control.CURSOR_ARROW
	overlay.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_pos = event.position


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if section.hover >= 0:
			choose(section.hover)


## Sposta il carrello sul nodo scelto e poi avvisa che ci è arrivato.
func choose(id: int) -> void:
	if busy or notice_title != "" or not data.is_reachable(id):
		return
	busy = true
	section.travel_from = data.current
	section.travel_t = 0.0
	data.move_to(id)
	var tween := create_tween()
	tween.tween_property(section, "travel_t", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.25)
	tween.tween_callback(func() -> void: node_chosen.emit(id))


## Mostra un avviso al centro; "on_close" viene chiamata alla chiusura.
func show_notice(title: String, text: String, button: String, on_close: Callable) -> void:
	notice_title = title
	notice_text = text
	notice_button.text = button
	notice_button.visible = true
	for connection in notice_button.pressed.get_connections():
		notice_button.pressed.disconnect(connection["callable"])
	notice_button.pressed.connect(func() -> void:
		notice_title = ""
		notice_button.visible = false
		on_close.call(), CONNECT_ONE_SHOT)


func _draw_overlay() -> void:
	var title := UI.title()
	UI.plate(overlay, Rect2(20, 18, 250, 44), UI.CREAM, UI.GOLD)
	UI.text(overlay, title, Rect2(20, 18, 250, 44), "LA DISCESA", 32, UI.DARK_RED)
	# Vita: la stessa che ci si porta da uno scontro all'altro.
	var bar := Rect2(290, 24, 220, 32)
	UI.plate(overlay, bar, UI.NAVY, UI.CREAM)
	var inner := bar.grow(-6.0)
	var fill := clampf(float(player_hp) / maxf(1.0, player_max_hp), 0.0, 1.0)
	overlay.draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * fill), inner.size.y)), UI.CORAL)
	UI.text(overlay, title, bar, "VITA %d/%d" % [player_hp, player_max_hp], 22, UI.CREAM)

	for i in MapSection.BANDS.size():
		var y := float(MapSection.BANDS[i]["top"]) * SCALE + 14.0 + (52.0 if i == 0 else 0.0)
		var tag := Rect2(20, y, 116, 26)
		overlay.draw_rect(tag, UI.NAVY)
		overlay.draw_rect(Rect2(tag.position, Vector2(6, tag.size.y)), UI.STEEL_DARK)
		UI.text(overlay, title, Rect2(tag.position + Vector2(14, 0), tag.size - Vector2(14, 0)), "STRATO %d" % (i + 1), 20, UI.STEEL,
			HORIZONTAL_ALIGNMENT_LEFT)

	_legend(title)

	# Cartellino col nome del nodo sotto il puntatore.
	if section.hover >= 0:
		var type: Dictionary = MapData.TYPES[data.nodes[section.hover]["type"]]
		var label := str(type["name"]).to_upper()
		var w := title.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 32.0
		var rect := node_rect(section.hover)
		var tip := Rect2(clampf(rect.get_center().x - w / 2.0, 10.0, 1270.0 - w), rect.position.y - 44.0, w, 34.0)
		UI.plate(overlay, tip, UI.CREAM, UI.GOLD)
		UI.text(overlay, title, tip, label, 24, UI.DARK_RED)
	elif notice_title == "" and not busy:
		UI.text(overlay, title, Rect2(0, 682, 1280, 28), "SCEGLI UNO DEI NODI CHE LAMPEGGIANO", 22, Color(UI.CREAM, 0.6 + 0.3 * sin(time * 3.0)))

	if notice_title != "":
		overlay.draw_rect(Rect2(0, 0, 1280, 720), Color(UI.NAVY, 0.72))
		var box := Rect2(340, 230, 600, 260)
		UI.plate(overlay, box, UI.PANEL, UI.GOLD)
		overlay.draw_rect(Rect2(box.position + Vector2(4, 4), Vector2(box.size.x - 8, 58)), UI.CREAM)
		UI.text(overlay, title, Rect2(box.position + Vector2(0, 4), Vector2(box.size.x, 58)), notice_title, 40, UI.DARK_RED)
		var lines := notice_text.split("\\n")
		for i in lines.size():
			UI.text(overlay, title, Rect2(box.position.x + 20, box.position.y + 82 + i * 28, box.size.x - 40, 28), lines[i], 24, UI.CREAM)


func _legend(title: Font) -> void:
	var keys := ["rail", "foot", "event", "rest", "boss"]
	var box := Rect2(1046, 18, 222, 30.0 + keys.size() * 34.0)
	UI.plate(overlay, box, UI.PANEL, UI.GOLD)
	for i in keys.size():
		var type: Dictionary = MapData.TYPES[keys[i]]
		var y := box.position.y + 14.0 + i * 34.0
		UI.pixel_icon(overlay, type["icon"], Vector2(box.position.x + 14, y), 3.0, {"x": type["color"], "o": Color(type["color"]).lightened(0.3)})
		UI.text(overlay, title, Rect2(box.position.x + 52, y, 164, 28), str(type["name"]).to_upper(), 18, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
