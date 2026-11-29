extends Node
## Tavola dei nemici nuovi in prova (proposte/nemici_rotaia.gd): ogni riga un
## nemico, ogni colonna un momento. Stessa resa degli scontri, stessa
## inquadratura; come nello scontro il nemico è girato e corre verso +x.
## Non fa parte del gioco.
##
##   godot --path . res://proposte/nemici.tscn -- /percorso/uscita.png [nemico] [grande|film]
##
## "grande" fa ogni nemico da vicino, di fianco e da due lati; "film" salva
## un fotogramma ogni 1/30 di secondo per sei secondi (/percorso/uscita-0000.png...).

const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")
const Nemici := preload("res://proposte/nemici_rotaia.gd")
const UI := preload("res://scripts/ui.gd")
const Palette := preload("res://scripts/palette.gd")
const POST := preload("res://shaders/pixel_post.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")

const TOP := 16
const LABEL := 12
const SCALE := 2
const STEP := 1.0 / 30.0
const SHOT := 2.2
## Le colonne: [titolo, momento, inquadratura].
const COLUMNS := [["DI FIANCO", "corsa", "fianco"], ["IN CORSA", "corsa", "scontro"], ["CARICA", "carica", "scontro"],
	["COLPO", "colpo", "scontro"], ["COLPITO", "colpito", "scontro"], ["DA DAVANTI", "corsa", "davanti"]]
const SPIDER_COLUMNS := [["DI FIANCO", "corsa", "fianco"], ["IN CORSA", "corsa", "scontro"], ["AVANZA", "avanza", "scontro"],
	["INDIETREGGIA", "indietreggia", "scontro"], ["SALTO", "salto", "scontro"], ["COLPO", "colpo", "scontro"]]
const NAMES := {"granchio": "GRANCHIO CINGOLATO (UNA CASELLA)", "sfera": "SFERA SPARABULLONI (UNA CASELLA)",
	"ragno": "RAGNO A MURO (I DUE BINARI)"}

var k := Kit.new()
var ppm := 42.0
var cell := Vector2i(170, 132)
var out_path := ""
var film := false
var grande := false
var ids: Array = Nemici.IDS
var cells: Array = []
var rows: Array = []
var board: SubViewport
var canvas: Control
var clock := 0.0
var frames := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out_path = args[0] if args.size() > 0 else "user://nemici.png"
	for arg in args.slice(1):
		if arg in Nemici.IDS:
			ids = [arg]
		elif arg == "film":
			film = true
		elif arg == "grande":
			grande = true
	for id: String in ids:
		var columns: Array = SPIDER_COLUMNS if id == "ragno" else COLUMNS
		if grande:
			columns = [["DI FIANCO", "corsa", "fianco"], ["IN CORSA", "corsa", "scontro"], ["DALL'ALTRA PARTE", "corsa", "altro"]]
		if film:
			columns = [["", "ciclo", "scontro"]]
		rows.append([id, columns])
	if grande:
		ppm = 70.0
		cell = Vector2i(340, 260)
	if film:
		ppm = 36.0
		cell = Vector2i(220, 160)
	var width := 0
	for row: Array in rows:
		width = maxi(width, cell.x * (row[1] as Array).size())
	var size := Vector2i(width, TOP + (cell.y + LABEL) * rows.size())
	if film:
		size = Vector2i(cell.x * rows.size(), TOP + cell.y + LABEL)
	board = SubViewport.new()
	board.size = size
	board.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(board)
	canvas = Control.new()
	canvas.size = size
	canvas.draw.connect(_draw_notes)
	board.add_child(canvas)
	for r in rows.size():
		var columns: Array = rows[r][1]
		for c in columns.size():
			var rect := Rect2(c * cell.x, TOP + r * (cell.y + LABEL), cell.x, cell.y)
			if film:
				rect = Rect2(r * cell.x, TOP, cell.x, cell.y)
			cells.append(_cell(rect, rows[r][0], columns[c]))


func _cell(rect: Rect2, id: String, column: Array) -> Dictionary:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(rect.size)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	board.add_child(viewport)
	var world := Node3D.new()
	viewport.add_child(world)
	var spider := id == "ragno"

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 160.0
	camera.size = rect.size.y / ppm * (1.55 if spider else 1.0)
	world.add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("161b46")
	camera.environment = env
	var yaw := -0.44
	var pitch := 0.56
	match column[2]:
		"fianco":
			yaw = 0.0
			pitch = 0.12
		"davanti":
			yaw = PI / 2.0 - 0.3
			pitch = 0.3
		"altro":
			yaw = 2.4
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var target := Vector3(0.0, 1.6 if spider else 1.0, 0.0)
	camera.position = target + dir * 60.0
	camera.look_at(target)
	_add_outline_pass(camera)

	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 80.0
	world.add_child(sun)
	sun.look_at_from_position(Vector3(-5.5, 10, 7), Vector3.ZERO)
	k.box(world, Vector3(60, 0.1, 40), Vector3(0, -0.05, 0), Kit.FLOOR, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
	# Uno o due binari, come nello scontro in corsa.
	var lanes: Array = [-Nemici.LANE_GAP / 2.0, Nemici.LANE_GAP / 2.0] if spider else [0.0]
	var ties := k.group(world)
	for lane: float in lanes:
		for i in 22:
			k.box(ties, Vector3(0.22, 0.08, 1.5), Vector3(-5.5 + i * 0.5, 0.04, lane), Kit.WOOD, 0.4, Vector3.ZERO, 0.0, Kit.WOOD_DARK)
		for z: float in [-0.5, 0.5]:
			k.box(world, Vector3(60, 0.12, 0.1), Vector3(0, Models.RAIL_TOP - 0.06, lane + z), Kit.STEEL, 0.4)
	k.light(world, Vector3(-1.0, 3.6, 2.6), Kit.LAMP, 3.0, 10.0)
	# Il nemico, girato come nello scontro: il muso verso +x.
	var holder := k.group(world, Vector3.ZERO, Vector3(0, PI, 0))
	var foe := Nemici.build(k, holder, id)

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
	return {"foe": foe, "moment": column[1], "ties": ties, "holder": holder}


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


## Una curva a campana tra "from" e "to" (secondi), con la cima a "peak" (0-1).
static func _bell(t: float, from: float, to: float, peak: float = 0.5) -> float:
	if t <= from or t >= to:
		return 0.0
	var u := (t - from) / (to - from)
	return sin(u / peak * PI / 2.0) if u < peak else cos((u - peak) / (1.0 - peak) * PI / 2.0)


## Come cambia ogni momento nel tempo. Nelle foto il momento cade su SHOT.
func _state(moment: String, t: float) -> Dictionary:
	var s := {"time": t, "delta": STEP, "speed": 4.0}
	match moment:
		"carica":
			s["charge"] = smoothstep(0.6, 1.4, t)
		"colpo":
			s["charge"] = _bell(t, 1.3, 2.3, 0.6) * (1.0 - smoothstep(1.85, 2.0, t))
			s["lunge"] = _bell(t, 1.9, 2.6, 0.4)
		"colpito":
			s["recoil"] = maxf(0.0, 1.0 - (t - 2.1) * 6.0) if t > 2.1 else 0.0
		"avanza":
			s["step"] = 1.0
		"indietreggia":
			s["step"] = -1.0
		"salto":
			s["jump"] = clampf((t - 1.4) / 1.4, 0.0, 1.0)
		"ciclo":
			# Il filmato: corre, carica, colpisce, è colpito; il ragno in più
			# avanza, indietreggia e salta.
			var u := fmod(t, 6.0)
			s["charge"] = _bell(u, 0.8, 1.9, 0.75) * (1.0 - smoothstep(1.55, 1.7, u))
			s["lunge"] = _bell(u, 1.55, 2.3, 0.35)
			s["recoil"] = maxf(0.0, 1.0 - (u - 2.8) * 5.0) if u > 2.8 else 0.0
			s["step"] = _bell(u, 3.3, 4.1) - _bell(u, 4.1, 4.9)
			s["jump"] = clampf((u - 4.9) / 1.05, 0.0, 1.0) if u > 4.9 else 0.0
	return s


func _process(_delta: float) -> void:
	frames += 1
	clock += STEP
	for c: Dictionary in cells:
		var s := _state(c["moment"], clock)
		(c["ties"] as Node3D).position.x = -fposmod(clock * (2.0 + float(s["speed"]) * 0.9), 0.5)
		Nemici.animate(c["foe"], s)
		# Il ragno, quando avanza o indietreggia, si sposta davvero un poco.
		if (c["foe"] as Dictionary).get("kind", "") == "ragno":
			var holder: Node3D = c["holder"]
			holder.position.x = lerpf(holder.position.x, float(s.get("step", 0.0)) * 0.6, minf(1.0, STEP * 2.0))
	canvas.queue_redraw()
	if film:
		if frames > 10:
			await RenderingServer.frame_post_draw
			_save(out_path.get_basename() + "-%04d.png" % (frames - 11))
		if frames >= 10 + 180:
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


func _draw_notes() -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), UI.BLACK)
	for r in rows.size():
		var columns: Array = rows[r][1]
		var y := TOP + r * (cell.y + LABEL)
		if film:
			_note(NAMES[rows[r][0]], r * cell.x + cell.x / 2.0, TOP + cell.y + LABEL - 3.0, UI.AMBER)
			continue
		for c in columns.size():
			_note(String(columns[c][0]), c * cell.x + cell.x / 2.0, y - 4.0, UI.BONE)
		_note(NAMES[rows[r][0]], cell.x * columns.size() / 2.0, y + cell.y + LABEL - 3.0, UI.AMBER)


func _note(value: String, x: float, y: float, color: Color) -> void:
	var w := UI.width(UI.small(), value, UI.SMALL)
	canvas.draw_string(UI.small(), Vector2(roundf(x - w / 2.0), y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL, color)
