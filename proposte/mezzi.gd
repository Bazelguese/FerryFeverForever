extends Node
## Tavola dei mezzi nuovi in prova (proposte/mezzi_rotaia.gd): ogni riga un
## mezzo, ogni colonna un momento dello scontro, con i due personaggi a bordo.
## Stessa resa degli scontri (contorno, tavolozza, pixel). Non fa parte del gioco.
##
##   godot --path . res://proposte/mezzi.tscn -- /percorso/uscita.png [mezzo] [film]
##
## Con un mezzo (slitta, cingolato, ruotoni, corazzato) fa solo la sua riga.
## Con "film" salva un fotogramma ogni 1/30 di secondo per quattro secondi in
## /percorso/uscita-0000.png..., per montarne un filmato: la riga in corsa.

const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")
const ModelsAtc := preload("res://scripts/models_atc.gd")
const Mezzi := preload("res://proposte/mezzi_rotaia.gd")
const UI := preload("res://scripts/ui.gd")
const Palette := preload("res://scripts/palette.gd")
const POST := preload("res://shaders/pixel_post.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")

## Pixel per metro, come nello scontro in corsa (CAM_SIZE 7.9 su 272 pixel).
var PPM := 34.4
var CELL := Vector2i(132, 112)
const LABEL := 12
const TOP := 16
const SCALE := 2
const STEP := 1.0 / 30.0
## Le colonne: [titolo, personaggio, momento, inquadratura].
const COLUMNS := [
	["DI FIANCO", "junkiddo", "fermo", "fianco"],
	["IN CORSA", "junkiddo", "corsa", "scontro"],
	["IN CORSA", "junking", "corsa", "scontro"],
	["COLPO", "junking", "colpo", "scontro"],
	["COLPITO", "junkiddo", "colpito", "scontro"],
	["IN GUARDIA", "junkiddo", "guardia", "scontro"],
	["ESULTA", "junking", "esulta", "scontro"],
	["BATTUTO", "junkiddo", "battuto", "scontro"],
	["BATTUTO", "junking", "battuto", "scontro"],
]
const NAMES := {"atsniffer42b": "ATSNIFFER42B", "turbodiesel69": "TURBODIESEL69", "slitta": "SLITTA MAGNETICA", "cingolato": "CINGOLATO", "ruotoni": "RUOTONI", "corazzato": "CORAZZATO A PIASTRE"}
## Quando si scatta la foto, in secondi.
const SHOT := 2.2

var k := Kit.new()
var out_path := ""
var film := false
var grande := false
var ids: Array = Mezzi.IDS
var cells: Array = []
var board: SubViewport
var canvas: Control
var clock := 0.0
var frames := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out_path = args[0] if args.size() > 0 else "user://mezzi.png"
	for arg in args.slice(1):
		if arg in Mezzi.IDS or arg in ["atsniffer42b", "turbodiesel69"]:
			ids = [arg]
		elif arg == "tutti":
			ids = ["atsniffer42b", "turbodiesel69"] + Mezzi.IDS
		elif arg == "film":
			film = true
		elif arg == "grande":
			grande = true
	var columns: Array = COLUMNS
	if grande:
		PPM = 80.0
		CELL = Vector2i(330, 250)
		columns = [["DI FIANCO", "junkiddo", "fermo", "fianco"], ["IN CORSA", "junkiddo", "corsa", "scontro"],
			["DALL'ALTRA PARTE", "junkiddo", "corsa", "altro"]]
	if film:
		columns = [["", "junkiddo", "corsa", "scontro"], ["", "junking", "colpo", "scontro"]]
	var size := Vector2i(CELL.x * columns.size(), TOP + (CELL.y + LABEL) * ids.size())
	board = SubViewport.new()
	board.size = size
	board.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	board.transparent_bg = false
	add_child(board)
	canvas = Control.new()
	canvas.size = size
	canvas.draw.connect(_draw_notes.bind(columns))
	board.add_child(canvas)
	for r in ids.size():
		for c in columns.size():
			var rect := Rect2(c * CELL.x, TOP + r * (CELL.y + LABEL), CELL.x, CELL.y)
			cells.append(_cell(rect, ids[r], columns[c]))


func _cell(rect: Rect2, id: String, column: Array) -> Dictionary:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(rect.size)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	board.add_child(viewport)
	var world := Node3D.new()
	viewport.add_child(world)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 120.0
	camera.size = rect.size.y / PPM
	world.add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("161b46")
	camera.environment = env
	var side: bool = column[3] == "fianco"
	var yaw := 0.0 if side else (2.4 if column[3] == "altro" else -0.44)
	var pitch := 0.12 if side else 0.56
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var target := Vector3(0.0, 1.05, 0.0)
	camera.position = target + dir * 40.0
	camera.look_at(target)
	_add_outline_pass(camera)

	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	world.add_child(sun)
	sun.look_at_from_position(Vector3(-5.5, 10, 7), Vector3.ZERO)
	# Terreno, traversine e rotaie, come nello scontro in corsa.
	k.box(world, Vector3(40, 0.1, 30), Vector3(0, -0.05, 0), Kit.FLOOR, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
	var ties := k.group(world)
	for i in 14:
		k.box(ties, Vector3(0.22, 0.08, 1.5), Vector3(-3.5 + i * 0.5, 0.04, 0), Kit.WOOD, 0.4, Vector3.ZERO, 0.0, Kit.WOOD_DARK)
	for z: float in [-0.5, 0.5]:
		k.box(world, Vector3(40, 0.12, 0.1), Vector3(0, Models.RAIL_TOP - 0.06, z), Kit.STEEL, 0.4)
	k.light(world, Vector3(0.5, 3.2, 2.4), Kit.LAMP, 3.0, 9.0)

	var vehicle := Mezzi.build(k, world, id)
	var pilot := ModelsAtc.character(k, vehicle["body"], column[1])
	ModelsAtc.board(pilot, vehicle)

	var screen := TextureRect.new()
	screen.texture = viewport.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.position = rect.position
	screen.size = rect.size
	var post := ShaderMaterial.new()
	post.shader = POST
	Palette.apply(post)
	screen.material = post
	board.add_child(screen)
	return {"vehicle": vehicle, "pilot": pilot, "moment": column[2], "ties": ties, "cheered": false}


func _add_outline_pass(camera: Camera3D) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.custom_aabb = AABB(Vector3.ONE * -10000.0, Vector3.ONE * 20000.0)
	var material := ShaderMaterial.new()
	material.shader = OUTLINE
	material.render_priority = -100
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 16384.0
	camera.add_child(node)
	node.position = Vector3(0, 0, -1)


## Come cambia ogni momento nel tempo: il colpo e il colpo subito arrivano
## poco prima della foto, la sconfitta e l'esultanza un po' prima.
func _state(moment: String, t: float) -> Dictionary:
	var s := {"time": t, "delta": STEP, "rolling": moment != "fermo", "speed": 4.0}
	match moment:
		"colpo":
			var p := fmod(t, 2.0) - 1.85 if film else t - 1.95
			if p > -0.35 and p < 0.0:
				s["swing"] = -sin((p + 0.35) / 0.35 * PI) * 0.6
			elif p >= 0.0 and p < 0.5:
				s["swing"] = sin(p / 0.5 * PI) * 1.9
		"colpito":
			s["recoil"] = maxf(0.0, 1.0 - (t - 1.95) * 7.0) if t > 1.95 else 0.0
		"guardia":
			s["guard"] = smoothstep(0.5, 1.2, t)
		"battuto":
			s["down"] = clampf((t - 0.3) * 0.8, 0.0, 1.0)
			s["rolling"] = t < 0.5
	return s


func _process(_delta: float) -> void:
	frames += 1
	clock += STEP
	for cell: Dictionary in cells:
		var s := _state(cell["moment"], clock)
		if s["rolling"]:
			# Il terreno scorre sotto: le traversine vanno indietro.
			(cell["ties"] as Node3D).position.x = -fposmod(clock * (2.0 + float(s["speed"]) * 0.9), 0.5)
		ModelsAtc.drive(cell["vehicle"], s)
		Mezzi.animate(cell["vehicle"], s)
		if cell["moment"] == "esulta" and clock > 1.0 and not cell["cheered"]:
			cell["cheered"] = true
			ModelsAtc.cheer(cell["pilot"], true)
		ModelsAtc.pose(cell["pilot"], float(s.get("swing", 0.0)), clock, float(s.get("recoil", 0.0)), float(s.get("down", 0.0)),
			cell["vehicle"])
	canvas.queue_redraw()
	if film:
		if frames > 10:
			await RenderingServer.frame_post_draw
			_save(out_path.get_basename() + "-%04d.png" % (frames - 11))
		if frames >= 10 + 120:
			get_tree().quit()
		return
	if clock >= SHOT:
		await RenderingServer.frame_post_draw
		_save(out_path)
		get_tree().quit()


func _save(path: String) -> void:
	var image := board.get_texture().get_image()
	image.resize(image.get_width() * SCALE, image.get_height() * SCALE, Image.INTERPOLATE_NEAREST)
	image.save_png(path)


func _draw_notes(columns: Array) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), UI.BLACK)
	for c in columns.size():
		var title: String = columns[c][0]
		if title != "":
			title += " - " + String(columns[c][1]).to_upper()
		_note(title, c * CELL.x + CELL.x / 2.0, TOP - 4.0, UI.BONE)
	for r in ids.size():
		_note(NAMES[ids[r]], canvas.size.x / 2.0, TOP + r * (CELL.y + LABEL) + CELL.y + LABEL - 3.0, UI.AMBER)


func _note(value: String, x: float, y: float, color: Color) -> void:
	var w := UI.width(UI.small(), value, UI.SMALL)
	canvas.draw_string(UI.small(), Vector2(roundf(x - w / 2.0), y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL, color)
