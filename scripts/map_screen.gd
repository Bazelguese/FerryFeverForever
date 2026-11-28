extends Control
## La mappa giocabile: lo spaccato del pianeta, con i nodi cliccabili.

const MapData := preload("res://scripts/map_data.gd")
const MapSection := preload("res://scripts/map_section.gd")
const Palette := preload("res://scripts/palette.gd")
const UI := preload("res://scripts/ui.gd")
const PlateButton := preload("res://scripts/plate_button.gd")

signal node_chosen(id: int)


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
var notice_button: PlateButton


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Il disegno della mappa usa linee e cerchi: lo si rende a 480x270 e poi lo
	# si ingrandisce, altrimenti verrebbero più fini della griglia.
	var viewport := SubViewport.new()
	viewport.size = Vector2i(UI.SCREEN)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	section = MapSection.new()
	section.data = data
	viewport.add_child(section)
	var screen := TextureRect.new()
	screen.texture = viewport.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Stessa tavolozza delle scene 3D, senza la loro correzione del colore.
	var post := ShaderMaterial.new()
	post.shader = preload("res://shaders/pixel_post.gdshader")
	Palette.apply(post)
	post.set_shader_parameter("scene_look", false)
	# Qui quasi tutto è a tinte piatte: retinatura leggera, solo per il cielo.
	post.set_shader_parameter("dither", 0.015)
	screen.material = post
	screen.size = UI.SCREEN
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	notice_button = PlateButton.make("")
	notice_button.position = Vector2(196, 154)
	notice_button.size = Vector2(88, 21)
	notice_button.visible = false
	add_child(notice_button)


func set_data(value: MapData) -> void:
	data = value
	if section:
		section.data = value
		section.travel_from = -1
		section.travel_t = 1.0


func node_rect(id: int) -> Rect2:
	var p := section.node_pos(id)
	return Rect2(p - Vector2(9, 9), Vector2(19, 19))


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


## Puntatore e clic letti direttamente dagli eventi: la mappa è fatta di
## disegni, non di pulsanti, quindi non c'è un oggetto che li riceva per noi.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseMotion:
		mouse_pos = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		mouse_pos = event.position
		for id in data.children(data.current):
			if node_rect(id).has_point(mouse_pos):
				choose(id)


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
	var small := UI.small()
	var medium := UI.medium()
	UI.plate(overlay, Rect2(6, 5, 84, 19), UI.CREAM, UI.GOLD)
	UI.text(overlay, UI.medium(), Rect2(6, 5, 84, 17), "LA DISCESA", UI.MEDIUM, UI.DARK_RED)
	# Vita: la stessa che ci si porta da uno scontro all'altro.
	var bar := Rect2(96, 8, 80, 13)
	UI.plate(overlay, bar, UI.NAVY, UI.CREAM)
	var inner := bar.grow(-2.0)
	var fill := clampf(float(player_hp) / maxf(1.0, player_max_hp), 0.0, 1.0)
	overlay.draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * fill), inner.size.y)), UI.CORAL)
	UI.text(overlay, small, Rect2(bar.position, bar.size - Vector2(0, 1)), "VITA %d/%d" % [player_hp, player_max_hp], UI.SMALL, UI.CREAM)

	for i in MapSection.BANDS.size():
		var y := float(MapSection.BANDS[i]["top"]) + 5.0 + (22.0 if i == 0 else 0.0)
		var tag := Rect2(6, y, 44, 10)
		overlay.draw_rect(tag, UI.NAVY)
		overlay.draw_rect(Rect2(tag.position, Vector2(2, tag.size.y)), UI.STEEL_DARK)
		UI.text(overlay, small, Rect2(tag.position + Vector2(5, 0), tag.size - Vector2(5, 0)), "STRATO %d" % (i + 1), UI.SMALL, UI.STEEL,
			HORIZONTAL_ALIGNMENT_LEFT)

	_legend(small)

	# Cartellino col nome del nodo sotto il puntatore.
	if section.hover >= 0:
		var type: Dictionary = MapData.TYPES[data.nodes[section.hover]["type"]]
		var label := str(type["name"]).to_upper()
		var w := UI.width(medium, label, UI.MEDIUM) + 12.0
		var rect := node_rect(section.hover)
		var tip := Rect2(roundf(clampf(rect.get_center().x - w / 2.0, 4.0, 476.0 - w)), rect.position.y - 20.0, w, 17.0)
		UI.plate(overlay, tip, UI.CREAM, UI.GOLD)
		UI.text(overlay, medium, Rect2(tip.position, tip.size - Vector2(0, 1)), label, UI.MEDIUM, UI.DARK_RED)
	elif notice_title == "" and not busy and fmod(time, 1.2) < 0.9:
		UI.text(overlay, small, Rect2(0, 259, 480, 10), "SCEGLI UNO DEI NODI CHE LAMPEGGIANO", UI.SMALL, UI.CREAM)

	if notice_title != "":
		overlay.draw_rect(Rect2(0, 0, 480, 270), Color(UI.NAVY, 0.72))
		var box := Rect2(120, 84, 240, 100)
		UI.plate(overlay, box, UI.PANEL, UI.GOLD)
		overlay.draw_rect(Rect2(box.position + Vector2(1, 1), Vector2(box.size.x - 2, 24)), UI.CREAM)
		UI.text(overlay, UI.medium(), Rect2(box.position + Vector2(0, 1), Vector2(box.size.x, 22)), notice_title, UI.MEDIUM, UI.DARK_RED)
		var lines := notice_text.split("\\n")
		for i in lines.size():
			UI.text(overlay, small, Rect2(box.position.x + 8, box.position.y + 32 + i * 10, box.size.x - 16, 10), lines[i].to_upper(), UI.SMALL, UI.CREAM)


func _legend(small: Font) -> void:
	var keys := ["rail", "foot", "event", "rest", "boss"]
	var box := Rect2(382, 5, 93, 8.0 + keys.size() * 12.0)
	UI.plate(overlay, box, UI.PANEL, UI.GOLD)
	for i in keys.size():
		var type: Dictionary = MapData.TYPES[keys[i]]
		var y := box.position.y + 5.0 + i * 12.0
		UI.pixel_icon(overlay, type["icon"], Vector2(box.position.x + 5, y), 1.0, {"x": type["color"], "o": Color(type["color"]).lightened(0.3)})
		UI.text(overlay, small, Rect2(box.position.x + 18, y, 68, 9), str(type["name"]).to_upper(), UI.SMALL, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
