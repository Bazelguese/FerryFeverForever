extends Control
## Anteprima delle tre proposte di mappa. Tasti 1, 2, 3 per passare dall'una
## all'altra. Non è ancora collegata agli scontri.

const MapData := preload("res://scripts/map_data.gd")
const MapSection := preload("res://scripts/map_section.gd")
const MapBlueprint := preload("res://scripts/map_blueprint.gd")
const MapDiorama := preload("res://scripts/map_diorama.gd")
const POST := preload("res://shaders/pixel_post.gdshader")
const UI := preload("res://scripts/ui.gd")

const LOW_RES := Vector2i(427, 240)

var data := MapData.new()
var style := "a"
var time := 0.0
var section: MapSection
var blueprint: MapBlueprint
var diorama: MapDiorama
var layers := {}
var overlay: Control


func _ready() -> void:
	data.generate(7)
	data.example_progress(2)
	if OS.get_environment("MAP_STYLE") != "":
		style = OS.get_environment("MAP_STYLE")

	# A: spaccato, disegnato a bassa risoluzione.
	var viewport_a := SubViewport.new()
	viewport_a.size = LOW_RES
	viewport_a.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport_a)
	section = MapSection.new()
	section.data = data
	viewport_a.add_child(section)
	layers["a"] = _screen(viewport_a, false)

	# B: diorama 3D, stessa resa delle scene di scontro.
	var viewport_b := SubViewport.new()
	viewport_b.size = LOW_RES
	viewport_b.own_world_3d = true
	viewport_b.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport_b)
	diorama = MapDiorama.new()
	diorama.data = data
	viewport_b.add_child(diorama)
	diorama.build()
	layers["b"] = _screen(viewport_b, true)

	# C: schema, a piena risoluzione.
	blueprint = MapBlueprint.new()
	blueprint.data = data
	blueprint.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(blueprint)
	layers["c"] = blueprint

	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	_show()


func _screen(viewport: SubViewport, outline: bool) -> TextureRect:
	var screen := TextureRect.new()
	screen.texture = viewport.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.stretch_mode = TextureRect.STRETCH_SCALE
	screen.size = Vector2(LOW_RES) * 3.0
	if outline:
		var post := ShaderMaterial.new()
		post.shader = POST
		screen.material = post
	add_child(screen)
	return screen


func _show() -> void:
	for key: String in layers:
		layers[key].visible = key == style


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed:
		match event.keycode:
			KEY_1: style = "a"
			KEY_2: style = "b"
			KEY_3: style = "c"
		_show()


func _process(delta: float) -> void:
	time += delta
	overlay.queue_redraw()


func _draw_overlay() -> void:
	if style == "c":
		return
	var title := UI.title()
	UI.plate(overlay, Rect2(20, 18, 250, 44), UI.CREAM, UI.GOLD)
	UI.text(overlay, title, Rect2(20, 18, 250, 44), "LA DISCESA", 32, UI.DARK_RED)
	if style == "a":
		# Nomi degli strati lungo il bordo.
		for i in MapSection.BANDS.size():
			var y := float(MapSection.BANDS[i]["top"]) * 3.0 + 14.0
			var tag := Rect2(20, y + (52.0 if i == 0 else 0.0), 116, 26)
			overlay.draw_rect(tag, UI.NAVY)
			overlay.draw_rect(Rect2(tag.position, Vector2(6, tag.size.y)), UI.TEAL if i == 0 else UI.STEEL_DARK)
			UI.text(overlay, title, Rect2(tag.position + Vector2(14, 0), tag.size - Vector2(14, 0)), "STRATO %d" % (i + 1), 20,
				UI.CREAM if i == 0 else UI.STEEL, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		# Sul diorama i tipi di nodo si leggono da un cartellino sopra ciascuno.
		for node in data.nodes:
			var id: int = node["id"]
			var p := diorama.screen_position(id) * 3.0
			var type: Dictionary = MapData.TYPES[node["type"]]
			var done := id in data.visited and id != data.current
			var open := data.is_reachable(id)
			var bob := roundf(sin(time * 4.0 + id) * 3.0) if open else 0.0
			var rect := Rect2(p.x - 18, p.y - 18 + bob, 36, 36)
			UI.plate(overlay, rect, UI.CREAM if (open or id == data.current) else (UI.STEEL_DARK if done else UI.PANEL),
				UI.YELLOW if id == data.current else (UI.CORAL if open else UI.NAVY), 3.0)
			var ink: Color = UI.DARK_RED if (open or id == data.current) else (UI.PANEL if done else type["color"])
			UI.pixel_icon(overlay, type["icon"], rect.position + Vector2(4.5, 4.5), 3.0, {"x": ink, "o": ink.lightened(0.3)})
	_legend(title)


func _legend(title: Font) -> void:
	var keys := ["rail", "foot", "event", "rest", "boss"]
	var box := Rect2(1046, 18, 222, 30.0 + keys.size() * 34.0)
	UI.plate(overlay, box, UI.PANEL, UI.GOLD)
	for i in keys.size():
		var type: Dictionary = MapData.TYPES[keys[i]]
		var y := box.position.y + 14.0 + i * 34.0
		UI.pixel_icon(overlay, type["icon"], Vector2(box.position.x + 14, y), 3.0, {"x": type["color"], "o": Color(type["color"]).lightened(0.3)})
		UI.text(overlay, title, Rect2(box.position.x + 52, y, 164, 28), str(type["name"]).to_upper(), 18, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
