extends Node3D
## Proposta B: diorama 3D. La rete di binari come plastico a gradoni che
## scende nel buio, nello stesso stile delle scene di scontro.

const MapData := preload("res://scripts/map_data.gd")
const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")

const STRATA := [Color("4a2e22"), Color("3c2850"), Color("272548"), Color("141936")]
const ROW_DROP := 1.15
const ROW_DEPTH := 2.7

var data: MapData
var k := Kit.new()
var camera: Camera3D
var time := 0.0
var _cart: Dictionary
var _pulse: Array = []


func node_world(id: int) -> Vector3:
	var node: Dictionary = data.nodes[id]
	var row: int = node["row"]
	return Vector3((float(node["x"]) - 0.5) * 13.0, -row * ROW_DROP, row * ROW_DEPTH)


func screen_position(id: int) -> Vector2:
	return camera.unproject_position(node_world(id) + Vector3(0, 1.5, 0))


func build() -> void:
	camera = Camera3D.new()
	camera.fov = 19.5
	camera.far = 160.0
	add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Kit.NAVY
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Kit.NAVY
	env.fog_depth_begin = 52.0
	env.fog_depth_end = 80.0
	env.fog_density = 1.0
	camera.environment = env
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)
	sun.look_at_from_position(Vector3(-6, 10, 5), Vector3.ZERO)

	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	# Gradoni: ogni riga è uno scalino che scende verso chi guarda.
	for row in MapData.ROWS + 2:
		var color: Color = STRATA[mini(row / 2, STRATA.size() - 1)]
		var top := -row * ROW_DROP
		k.box(self, Vector3(22, 14, ROW_DEPTH), Vector3(0, top - 7.0, row * ROW_DEPTH), color, 0.25, Vector3.ZERO, 0.0, color.darkened(0.3))
		k.box(self, Vector3(22, 0.12, 0.16), Vector3(0, top - 0.02, row * ROW_DEPTH + ROW_DEPTH / 2.0 - 0.06), color.lightened(0.18))
		for i in 3:
			var s := rng.randf_range(0.15, 0.4)
			k.box(self, Vector3(s * 1.4, s, s), Vector3(rng.randf_range(-10, 10), top + s * 0.3, row * ROW_DEPTH + rng.randf_range(-1.1, 1.1)),
				color.lightened(0.1), 0.4, Vector3(0, rng.randf_range(0, 3), 0), 0.0, color.darkened(0.3))
	# Parete di fondo e il bagliore che sale da sotto.
	k.box(self, Vector3(22, 20, 1), Vector3(0, 6, -ROW_DEPTH / 2.0 - 0.5), STRATA[0].darkened(0.35), 0.4, Vector3.ZERO, 0.0, Kit.NAVY)
	var deep := node_world(data.nodes.size() - 1)
	k.glow(self, deep + Vector3(0, -2.0, 2.5), 26.0, Kit.TEAL, 0.28)
	k.light(self, deep + Vector3(0, 1.6, 1.2), Kit.TEAL, 7.0, 9.0)

	# Binari fra i nodi.
	for e: Array in data.edges:
		var a := node_world(e[0])
		var b := node_world(e[1])
		var visited := data.is_visited_edge(e)
		var open: bool = e[0] == data.current
		var color := Kit.YELLOW if visited else (Kit.CREAM if open else Kit.STEEL)
		# Il binario corre sul gradone fino al bordo, scende lungo la parete
		# su una rampa e riparte sul gradone sotto: così resta sempre in vista.
		var glow := 1.0 if visited or open else 0.55
		var edge_z := a.z + ROW_DEPTH / 2.0 + 0.1
		var mid_x := lerpf(a.x, b.x, 0.5)
		var top := Vector3(mid_x, a.y, edge_z)
		var foot := Vector3(mid_x, b.y, edge_z + 0.55)
		_track(a, top, color, glow)
		_track(top, foot, color, glow)
		_track(foot, b, color, glow)

	# Nodi: una piazzola e un oggetto che dice di che tipo è.
	for node in data.nodes:
		var id: int = node["id"]
		var p := node_world(id)
		var done := id in data.visited and id != data.current
		var open := data.is_reachable(id)
		var pad_color := Kit.CREAM if open else (Kit.GOLD if id == data.current else Kit.STEEL_DARK)
		var pad := k.cyl(self, 0.95 if node["type"] != "boss" else 1.5, 0.14, p + Vector3(0, 0.07, 0), pad_color, 0.0,
			Vector3.ZERO, -1.0, 10, 1.0 if open else 0.0)
		if open:
			pad.material_override = pad.material_override.duplicate()
			_pulse.append(pad.material_override)
		_prop(str(node["type"]), p, done)

	# Il carrello sul nodo attuale.
	_cart = Models.cart(k, self)
	var worker := Models.worker(k, _cart["body"])
	worker["root"].position = Vector3(0.42, 1.0, 0.05)
	_cart["root"].scale = Vector3.ONE * 0.55
	_cart["root"].position = node_world(data.current) + Vector3(0, 0.1, 0)
	_cart["root"].rotation.y = -PI / 2.0
	for m: ShaderMaterial in k.make_unique(_cart["root"]):
		m.set_shader_parameter("tone", 1.0)
	k.light(self, node_world(data.current) + Vector3(0.5, 1.6, 0.8), Kit.LAMP, 5.0, 5.0)

	var focus := Vector3(0, -(MapData.ROWS + 1) * ROW_DROP * 0.5, (MapData.ROWS + 1) * ROW_DEPTH * 0.5)
	camera.position = focus + Vector3(-9, 27, 40)
	camera.look_at(focus)


func _process(delta: float) -> void:
	time += delta
	var body: Node3D = _cart["body"]
	body.position.y = sin(time * 6.0) * 0.02
	for m: ShaderMaterial in _pulse:
		m.set_shader_parameter("base", Kit.CREAM.lerp(Color.WHITE, 0.5 + 0.5 * sin(time * 6.0)))


func _track(a: Vector3, b: Vector3, color: Color, emissive: float) -> void:
	var dir := b - a
	var length := dir.length()
	if length < 0.05:
		return
	var basis := Basis.looking_at(dir.normalized(), Vector3.UP)
	var mid := (a + b) / 2.0 + Vector3(0, 0.1, 0)
	for side: float in [-0.24, 0.24]:
		var rail := k.box(self, Vector3(0.13, 0.1, length), mid, color, 0.0, Vector3.ZERO, emissive)
		rail.transform = Transform3D(basis, mid + basis.x * side)
	var count := int(length / 0.55)
	for i in range(1, count):
		var sleeper := k.box(self, Vector3(0.74, 0.06, 0.16), Vector3.ZERO, Kit.WOOD)
		sleeper.transform = Transform3D(basis, a.lerp(b, float(i) / count) + Vector3(0, 0.06, 0))


func _prop(type: String, p: Vector3, done: bool) -> void:
	var g := k.group(self, p + Vector3(0, 0.14, 0))
	match type:
		"start":
			# Castelletto del pozzo.
			for sx: float in [-0.5, 0.5]:
				k.box(g, Vector3(0.12, 2.6, 0.12), Vector3(sx * 0.7, 1.3, 0), Kit.WOOD, 0.3, Vector3(0, 0, -sx * 0.3))
			k.box(g, Vector3(0.9, 0.3, 0.5), Vector3(0, 2.5, 0), Kit.IRON, 0.3)
			k.cyl(g, 0.3, 0.1, Vector3(0, 2.8, 0), Kit.YELLOW, 0.4, Kit.Z_AXIS)
		"rail":
			# Una trivella in miniatura, di guardia sul binario.
			k.box(g, Vector3(0.9, 0.5, 0.6), Vector3(-0.5, 0.5, -0.5), Kit.STEEL_DARK, 0.6)
			k.cyl(g, 0.3, 0.8, Vector3(0.3, 0.5, -0.5), Color("9aa6cf"), 0.3, Vector3(0, 0, -PI / 2.0), 0.02, 8)
			k.ball(g, 0.14, Vector3(-0.4, 0.62, -0.18), Kit.IRON if done else Kit.CORAL, 0.0, 0.0 if done else 1.0)
			k.cyl(g, 0.07, 0.4, Vector3(-0.8, 0.95, -0.5), Kit.IRON)
		"foot":
			# Una tana: teschio cornuto e artigli.
			k.blob(g, [[0.0, 0.3, 0.34, 0.0, 0.0], [0.3, 0.42, 0.44, 0.0, 0.0], [0.62, 0.3, 0.3, 0.0, 0.0], [0.86, 0.1, 0.14, 0.0, 0.0]],
				Vector3(-0.5, 0.5, -0.4), Kit.BONE, 0.4, Vector3(0, 0, -PI / 2.0), 8, 0.0, Kit.FLESH_DARK)
			for z: float in [-1.0, 1.0]:
				k.tube(g, Models.arc(Vector3(-0.3, 0.8, -0.4 + z * 0.2), Vector3(-0.9, 1.3, -0.4 + z * 0.5), Vector3(-0.2, 0.3, 0), 4),
					Models.taper(0.09, 0.01, 5), Vector3.ZERO, Kit.BONE, 0.3, 5)
			k.ball(g, 0.09, Vector3(-0.1, 0.62, -0.1), Kit.IRON if done else Color("ffd24a"), 0.0, 0.0 if done else 1.0)
			k.crystal(g, 0.14, 0.7, Vector3(-0.9, 0.4, 0.1), Vector3(0.3, 0, 0.5), Kit.FLESH)
		"event":
			# Un grappolo di cristalli: qualcosa da scavare.
			for c: Array in [[0.0, 1.3, 0.0, 0.0], [0.34, 0.8, 0.2, -0.5], [-0.3, 0.9, -0.15, 0.5], [0.1, 0.6, -0.4, 0.3]]:
				k.crystal(g, 0.22, c[1], Vector3(float(c[0]) - 0.4, float(c[1]) * 0.42, float(c[2]) - 0.4), Vector3(float(c[3]) * 0.5, 0, float(c[3])),
					Kit.STEEL_DARK if done else Kit.TEAL)
			if not done:
				k.light(g, Vector3(-0.3, 1.0, 0.2), Kit.TEAL, 2.5, 3.0)
		"rest":
			# Una tenda e una lanterna.
			k.loft(g, [[Kit.rrect(1.3, 1.1, 0.1, 2), 0.0], [Kit.rrect(0.2, 1.0, 0.05, 2), 0.9]], Vector3(-0.5, 0, -0.4), Kit.CLOTH, 0.4,
				Vector3.ZERO, false, 0.0, Kit.CLOTH_DARK)
			k.cyl(g, 0.03, 1.2, Vector3(0.4, 0.6, -0.1), Kit.IRON)
			k.box(g, Vector3(0.2, 0.26, 0.2), Vector3(0.4, 1.25, -0.1), Kit.IRON if done else Kit.LAMP, 0.0, Vector3.ZERO, 0.0 if done else 1.0)
			if not done:
				k.glow(g, Vector3(0.4, 1.25, 0.1), 1.8, Kit.LAMP, 0.5)
				k.light(g, Vector3(0.4, 1.3, 0.3), Kit.LAMP, 4.0, 4.5)
		"boss":
			# Il portale con l'occhio.
			for sx: float in [-1.0, 1.0]:
				k.box(g, Vector3(0.5, 3.2, 0.6), Vector3(sx * 1.3, 1.6, -0.9), Kit.CONCRETE, 0.6, Vector3.ZERO, 0.0, Kit.ROCK)
			k.box(g, Vector3(3.4, 0.5, 0.7), Vector3(0, 3.3, -0.9), Kit.CONCRETE, 0.6, Vector3.ZERO, 0.0, Kit.ROCK)
			k.box(g, Vector3(2.2, 3.0, 0.3), Vector3(0, 1.5, -1.0), Color("1b1636"))
			k.ring(g, 0.8, 0.1, Vector3(0, 1.8, -0.82), Kit.TEAL, Kit.Z_AXIS, 1.0)
			k.ball(g, 0.34, Vector3(0, 1.8, -0.8), Kit.CORAL, 0.0, 1.0)
