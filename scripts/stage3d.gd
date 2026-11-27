extends Node3D
## La scena 3D dello scontro, costruita a codice con solidi semplici.
## Viene resa a bassa risoluzione e ingrandita (vedi main.gd): è questo, con le
## ombre a fasce e il contorno scuro, a darle l'aspetto da pixel art.

const TOON := preload("res://shaders/toon.gdshader")
const GLOW := preload("res://shaders/glow.gdshader")

# Tavolozza.
const NAVY := Color("0b0e2a")
const YELLOW := Color("f6b815")
const GOLD := Color("c98a12")
const CORAL := Color("ea5139")
const STEEL := Color("7c95d8")
const STEEL_DARK := Color("36406e")
const IRON := Color("232846")
const CREAM := Color("f4e6c2")
const WOOD := Color("9a5a22")
const WOOD_DARK := Color("6b3a17")
const ROCK := Color("4a2c3a")
const ROCK_WARM := Color("7a4226")
const TEAL := Color("35e0b0")
const LAMP := Color("ffb347")
const SHIELD := Color("7fd4ff")

const CART_X := -3.3
const ENEMY_X := 3.5
const RAIL_TOP := 0.22

var camera: Camera3D
var scroll := 0.0
var time := 0.0
var speed_visual := 0.0
var segment := "Rettilineo"
var player_block := 0
var enemy_block := 0
var enemy_attacking := true
var enemy_dead := false
var player_dead := false
var shake := 0.0

var _loops: Array[Dictionary] = []
var _collect: Array = []
var _cart: Node3D
var _cart_body: Node3D
var _cart_mats: Array = []
var _cart_wheels: Array[Node3D] = []
var _arm: Node3D
var _cart_shield: Node3D
var _sparks: CPUParticles3D
var _enemy: Node3D
var _enemy_mats: Array = []
var _enemy_wheels: Array[Node3D] = []
var _drill: Node3D
var _eye_mat: ShaderMaterial
var _eye_glow: ShaderMaterial
var _enemy_shield: Node3D
var _smoke: CPUParticles3D
var _ground: Node3D
var _bridge: Node3D
var _tunnel: Node3D
var _curve: Node3D
var _streaks: Node3D
var _swing := 0.0
var _lunge := 0.0
var _cart_flash := 0.0
var _enemy_flash := 0.0
var _death := 0.0
var _bank := 0.0
var _cam_base := Vector3(-5.0, 5.0, 13.6)
var _cam_target := Vector3(0.4, 0.75, 0.0)


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 30.0
	camera.far = 80.0
	add_child(camera)
	camera.position = _cam_base
	camera.look_at(_cam_target)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = NAVY
	camera.environment = env

	_build_track()
	_build_ground()
	_build_bridge()
	_build_tunnel()
	_build_curve()
	_build_streaks()
	_build_cart()
	_build_enemy()


func reset() -> void:
	enemy_dead = false
	player_dead = false
	_death = 0.0
	_enemy.position = Vector3(ENEMY_X, 0, 0)
	_enemy.rotation = Vector3.ZERO
	_smoke.emitting = true


func screen_position(world: Vector3) -> Vector2:
	return camera.unproject_position(world)


func play_swing() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_swing", 1.9, 0.08)
	tween.tween_property(self, "_swing", -0.7, 0.09)
	tween.tween_property(self, "_swing", 0.0, 0.25)


func play_cart_hit() -> void:
	_cart_flash = 1.0


func play_enemy_hit() -> void:
	_enemy_flash = 1.0


func play_lunge() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_lunge", -3.0, 0.12).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "_lunge", 0.0, 0.32).set_trans(Tween.TRANS_QUAD)


func _process(delta: float) -> void:
	time += delta
	var moving := 0.0 if player_dead else 1.0
	var wheel_spin := (4.0 + speed_visual * 2.5) * delta * moving

	for loop in _loops:
		var node: Node3D = loop["node"]
		node.position.x = -fposmod(scroll * float(loop["factor"]), float(loop["period"]))

	var bridge := segment == "Ponte"
	_ground.visible = not bridge
	_bridge.visible = bridge
	_tunnel.visible = segment == "Galleria"
	_curve.visible = segment == "Curva"
	_streaks.visible = speed_visual > 2.5

	# Carrello.
	var bob := sin(time * (9.0 + speed_visual * 2.0)) * (0.012 + speed_visual * 0.004)
	_cart_body.position.y = bob
	_cart_body.rotation.z = sin(time * 3.3) * 0.01 * (1.0 + speed_visual * 0.4)
	for wheel in _cart_wheels:
		wheel.rotate_object_local(Vector3.UP, -wheel_spin)
	_arm.rotation.z = -0.5 - _swing
	_cart_shield.visible = player_block > 0
	_cart_shield.rotate_object_local(Vector3.UP, delta * 2.0)
	_sparks.emitting = speed_visual > 1.5 and not player_dead
	_cart_flash = maxf(0.0, _cart_flash - delta * 3.5)
	for mat: ShaderMaterial in _cart_mats:
		mat.set_shader_parameter("flash", _cart_flash * 0.8)

	# Nemico.
	if enemy_dead:
		_death = minf(1.0, _death + delta * 0.7)
		_enemy.position = Vector3(ENEMY_X + _death * 9.0, -_death * _death * 2.0, -_death * 2.0)
		_enemy.rotation = Vector3(_death * 0.8, 0, -_death * 0.9)
		_smoke.emitting = false
	else:
		_enemy.position = Vector3(ENEMY_X + _lunge, sin(time * 8.0 + 1.0) * 0.012, 0)
		for wheel in _enemy_wheels:
			wheel.rotate_object_local(Vector3.UP, -wheel_spin)
		_drill.rotate_object_local(Vector3.UP, delta * (5.0 + speed_visual * 1.2))
	_enemy_shield.visible = enemy_block > 0 and not enemy_dead
	_enemy_shield.rotate_object_local(Vector3.UP, delta * 2.0)
	_enemy_flash = maxf(0.0, _enemy_flash - delta * 6.0)
	for mat: ShaderMaterial in _enemy_mats:
		mat.set_shader_parameter("flash", _enemy_flash * 0.75)
	var eye := CORAL if enemy_attacking else SHIELD
	var eye_pulse := 0.75 + 0.25 * sin(time * 5.0)
	_eye_mat.set_shader_parameter("base", eye.lightened(0.25 * eye_pulse))
	_eye_glow.set_shader_parameter("color", eye)

	# Camera: inclinazione in curva, tremolio sui colpi.
	_bank = lerpf(_bank, 0.07 if segment == "Curva" else 0.0, minf(1.0, delta * 2.5))
	shake = maxf(0.0, shake - delta * 2.2)
	camera.position = _cam_base + Vector3(randf_range(-shake, shake), randf_range(-shake, shake), 0) * 0.25
	camera.look_at(_cam_target)
	camera.rotate_object_local(Vector3.FORWARD, _bank)
	camera.fov = 30.0 + minf(speed_visual, 10.0) * 0.5


# --- Costruzione: ambiente -------------------------------------------------

func _build_track() -> void:
	for z: float in [-0.5, 0.5]:
		_box(self, Vector3(60, 0.12, 0.1), Vector3(0, RAIL_TOP - 0.06, z), STEEL)
	var sleepers := _loop(1.0, 1.0)
	for i in range(-24, 26):
		_box(sleepers, Vector3(0.26, 0.1, 1.5), Vector3(i, 0.06, 0), WOOD)


func _build_ground() -> void:
	_ground = Node3D.new()
	add_child(_ground)
	_box(_ground, Vector3(60, 1.0, 16), Vector3(0, -0.5, 0), Color("2a1c30"))
	_box(_ground, Vector3(60, 0.06, 2.3), Vector3(0, 0.02, 0), Color("4d3340"))
	_box(_ground, Vector3(60, 10, 1), Vector3(0, 4.5, -4.2), Color("241634"))

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Lastre di roccia sulla parete e sassi a terra.
	var wall := _loop(16.0, 1.0, _ground)
	for copy in 4:
		rng.seed = 11
		for i in 14:
			var size := Vector3(rng.randf_range(0.8, 2.6), rng.randf_range(0.6, 2.4), rng.randf_range(0.3, 0.9))
			var pos := Vector3(rng.randf_range(0, 16) + (copy - 2) * 16.0, rng.randf_range(0.2, 6.5), -3.75)
			_box(wall, size, pos, Color("3a2140") if rng.randf() < 0.6 else Color("54303a"))
		for i in 12:
			var s := rng.randf_range(0.2, 0.6)
			var z := rng.randf_range(1.3, 3.2) * (1.0 if rng.randf() < 0.35 else -1.0)
			_box(wall, Vector3(s * 1.4, s, s), Vector3(rng.randf_range(0, 16) + (copy - 2) * 16.0, s * 0.35, z),
				Color("5a3c48"), Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0, 3), 0))

	# Armature di legno con lanterna.
	var frames := _loop(7.0, 1.0, _ground)
	for i in range(-4, 6):
		var x := i * 7.0
		_box(frames, Vector3(0.36, 4.4, 0.36), Vector3(x, 2.2, -3.0), WOOD)
		_box(frames, Vector3(0.36, 0.36, 5.2), Vector3(x, 4.4, -0.6), WOOD_DARK)
		_box(frames, Vector3(0.2, 0.2, 1.6), Vector3(x, 3.75, -2.35), WOOD_DARK, Vector3(-0.8, 0, 0))
		_box(frames, Vector3(0.04, 0.7, 0.04), Vector3(x, 3.9, -1.4), IRON)
		_box(frames, Vector3(0.3, 0.4, 0.3), Vector3(x, 3.4, -1.4), LAMP, Vector3.ZERO, 1.0)
		_box(frames, Vector3(0.38, 0.08, 0.38), Vector3(x, 3.64, -1.4), IRON)
		_glow(frames, Vector3(x, 3.2, -3.4), 7.0, LAMP, 0.22)
		_glow(frames, Vector3(x, 3.4, -1.4), 1.6, LAMP, 0.5)


func _build_bridge() -> void:
	_bridge = Node3D.new()
	add_child(_bridge)
	_box(_bridge, Vector3(60, 0.22, 2.2), Vector3(0, -0.1, 0), WOOD_DARK)
	var trestle := _loop(3.0, 1.0, _bridge)
	for i in range(-9, 11):
		var x := i * 3.0
		for z: float in [-0.95, 0.95]:
			_box(trestle, Vector3(0.28, 12, 0.28), Vector3(x, -6.2, z), WOOD)
			_box(trestle, Vector3(3.4, 0.16, 0.16), Vector3(x + 1.5, -1.8, z), WOOD_DARK, Vector3(0, 0, 0.75))
			_box(trestle, Vector3(3.4, 0.16, 0.16), Vector3(x + 1.5, -1.8, z), WOOD_DARK, Vector3(0, 0, -0.75))
		_box(trestle, Vector3(0.2, 0.2, 2.2), Vector3(x, -3.2, 0), WOOD_DARK)
	# Pilastri di roccia lontani e il bagliore che sale dal fondo.
	var pillars := _loop(18.0, 0.35, _bridge)
	var rng := RandomNumberGenerator.new()
	for copy in 4:
		rng.seed = 5
		for i in 4:
			_box(pillars, Vector3(rng.randf_range(2, 4), 26, rng.randf_range(2, 4)),
				Vector3(rng.randf_range(0, 18) + (copy - 2) * 18.0, rng.randf_range(-6, 0), rng.randf_range(-16, -8)),
				ROCK.darkened(0.2))
	_glow(_bridge, Vector3(2, -9, -6), 30.0, TEAL, 0.35)
	_glow(_bridge, Vector3(-6, -7, -3), 14.0, TEAL, 0.25)


func _build_tunnel() -> void:
	_tunnel = Node3D.new()
	add_child(_tunnel)
	var stone := Color("3b4270")
	_box(_tunnel, Vector3(60, 0.5, 6.6), Vector3(0, 4.05, -0.6), stone.darkened(0.3))
	var ribs := _loop(2.4, 1.0, _tunnel)
	for i in range(-11, 13):
		var x := i * 2.4
		_box(ribs, Vector3(0.5, 3.9, 0.5), Vector3(x, 1.95, -2.6), stone)
		_box(ribs, Vector3(0.5, 0.5, 5.6), Vector3(x, 3.7, -0.3), stone.lightened(0.1))


func _build_curve() -> void:
	_curve = Node3D.new()
	add_child(_curve)
	var signs := _loop(5.0, 1.0, _curve)
	for i in range(-5, 7):
		var x := i * 5.0
		_box(signs, Vector3(0.14, 2.0, 0.14), Vector3(x, 1.0, -2.2), IRON)
		_box(signs, Vector3(1.3, 0.85, 0.1), Vector3(x, 2.2, -2.2), YELLOW)
		for c: float in [-0.25, 0.25]:
			_box(signs, Vector3(0.46, 0.13, 0.12), Vector3(x + c, 2.36, -2.14), NAVY, Vector3(0, 0, -0.8))
			_box(signs, Vector3(0.46, 0.13, 0.12), Vector3(x + c, 2.04, -2.14), NAVY, Vector3(0, 0, 0.8))


func _build_streaks() -> void:
	_streaks = Node3D.new()
	add_child(_streaks)
	var lines := _loop(20.0, 2.6, _streaks)
	var rng := RandomNumberGenerator.new()
	for copy in 4:
		rng.seed = 3
		for i in 7:
			_box(lines, Vector3(rng.randf_range(1.5, 4.0), 0.03, 0.03),
				Vector3(rng.randf_range(0, 20) + (copy - 2) * 20.0, rng.randf_range(0.6, 3.8), rng.randf_range(-2.0, 2.6)),
				CREAM, Vector3.ZERO, 1.0)


# --- Costruzione: carrello e lavoratore ------------------------------------

func _build_cart() -> void:
	_cart = Node3D.new()
	_cart.position = Vector3(CART_X, 0, 0)
	add_child(_cart)
	_collect = _cart_mats
	_cart_wheels = _wheels(_cart, 0.66)
	_box(_cart, Vector3(3.2, 0.02, 1.7), Vector3(0, 0.035, 0), NAVY)  # ombra a terra

	_cart_body = Node3D.new()
	_cart.add_child(_cart_body)
	var b := _cart_body
	_box(b, Vector3(2.1, 0.16, 0.9), Vector3(0, 0.66, 0), IRON)
	_box(b, Vector3(2.0, 0.95, 1.25), Vector3(0, 1.22, 0), YELLOW)
	_box(b, Vector3(2.04, 0.18, 1.29), Vector3(0, 0.98, 0), CORAL)
	_box(b, Vector3(2.16, 0.14, 1.41), Vector3(0, 1.72, 0), GOLD)
	_box(b, Vector3(1.84, 0.03, 1.09), Vector3(0, 1.79, 0), NAVY)
	for sx: float in [-0.98, 0.98]:
		_box(b, Vector3(0.1, 0.9, 0.2), Vector3(sx, 1.22, 0.56), GOLD)
		_box(b, Vector3(0.1, 0.9, 0.2), Vector3(sx, 1.22, -0.56), GOLD)
	# Respingente e gancio.
	_box(b, Vector3(0.3, 0.2, 0.5), Vector3(1.15, 0.72, 0), STEEL_DARK)
	# Il bottino: cristalli che brillano.
	for c: Array in [[-0.7, 0.34, 0.2, 0.3], [-0.38, 0.5, -0.15, -0.25], [-0.62, 0.26, -0.3, 0.5], [-0.2, 0.3, 0.3, -0.5]]:
		_box(b, Vector3(0.22, c[1], 0.22), Vector3(c[0], 1.8 + c[1] * 0.4, c[2]), TEAL,
			Vector3(c[3], 0.6, c[3] * 0.5), 0.75)
	_glow(b, Vector3(-0.5, 2.0, 0.0), 1.8, TEAL, 0.35)

	# Lavoratore.
	_box(b, Vector3(0.46, 0.66, 0.38), Vector3(0.45, 2.1, 0), STEEL)
	_box(b, Vector3(0.5, 0.12, 0.42), Vector3(0.45, 1.92, 0), IRON)
	_sphere(b, 0.21, Vector3(0.47, 2.6, 0), CREAM)
	_cyl(b, 0.25, 0.16, Vector3(0.47, 2.74, 0), YELLOW)
	_box(b, Vector3(0.6, 0.05, 0.5), Vector3(0.52, 2.67, 0), YELLOW)
	_box(b, Vector3(0.1, 0.1, 0.12), Vector3(0.74, 2.76, 0), CREAM, Vector3.ZERO, 1.0)
	_glow(b, Vector3(0.9, 2.76, 0), 0.9, LAMP, 0.55)
	_box(b, Vector3(0.14, 0.5, 0.14), Vector3(0.42, 2.12, -0.27), STEEL.darkened(0.15))
	_arm = Node3D.new()
	_arm.position = Vector3(0.5, 2.32, 0.27)
	b.add_child(_arm)
	_box(_arm, Vector3(0.14, 0.5, 0.14), Vector3(0, 0.2, 0), STEEL.lightened(0.1))
	_cyl(_arm, 0.045, 1.0, Vector3(0, 0.75, 0.02), WOOD)
	_box(_arm, Vector3(0.75, 0.1, 0.1), Vector3(0, 1.22, 0.02), CREAM)
	_box(_arm, Vector3(0.14, 0.14, 0.12), Vector3(0.4, 1.17, 0.02), CREAM, Vector3(0, 0, -0.5))
	_box(_arm, Vector3(0.14, 0.14, 0.12), Vector3(-0.4, 1.17, 0.02), CREAM, Vector3(0, 0, 0.5))

	_collect = []
	_cart_shield = _ring(_cart, Vector3(1.5, 1.35, 0), 1.15)
	_sparks = _particles(_cart, Vector3(-0.66, RAIL_TOP, 0.5), YELLOW, 0.07)
	_sparks.direction = Vector3(-1, 0.5, 0.15)
	_sparks.spread = 22.0
	_sparks.initial_velocity_min = 3.0
	_sparks.initial_velocity_max = 6.0
	_sparks.gravity = Vector3(0, -9, 0)
	_sparks.lifetime = 0.35
	_sparks.amount = 14


# --- Costruzione: nemico segnaposto ----------------------------------------

func _build_enemy() -> void:
	_enemy = Node3D.new()
	_enemy.position = Vector3(ENEMY_X, 0, 0)
	add_child(_enemy)
	_collect = _enemy_mats
	var e := _enemy
	_enemy_wheels = _wheels(e, 0.75)
	_box(e, Vector3(3.4, 0.02, 1.8), Vector3(-0.3, 0.035, 0), NAVY)
	_box(e, Vector3(2.4, 0.18, 0.95), Vector3(0, 0.68, 0), IRON)
	_box(e, Vector3(2.2, 1.35, 1.35), Vector3(0.1, 1.44, 0), STEEL_DARK)
	_box(e, Vector3(2.3, 0.16, 1.45), Vector3(0.1, 2.16, 0), STEEL)
	_box(e, Vector3(2.24, 0.2, 1.39), Vector3(0.1, 1.0, 0), CORAL)
	_box(e, Vector3(0.5, 0.5, 1.39), Vector3(0.95, 1.6, 0), YELLOW)
	_cyl(e, 0.2, 0.9, Vector3(0.75, 2.6, -0.2), IRON)
	_cyl(e, 0.26, 0.12, Vector3(0.75, 3.05, -0.2), YELLOW)
	# Vene luminose sul fianco.
	for v: Array in [[0.5, 1.9, 0.5, 0.5], [0.2, 1.7, 0.4, -0.6], [0.72, 1.35, 0.35, 0.9], [-0.55, 1.25, 0.3, -0.4]]:
		_box(e, Vector3(v[2], 0.05, 0.03), Vector3(v[0], v[1], 0.69), TEAL, Vector3(0, 0, v[3]), 1.0)
	# Occhio.
	_cyl(e, 0.4, 0.08, Vector3(-0.35, 1.55, 0.69), IRON, Vector3(PI / 2.0, 0, 0))
	var eye := _sphere(e, 0.27, Vector3(-0.35, 1.55, 0.72), CORAL, 1.0)
	_eye_mat = eye.material_override
	_box(e, Vector3(0.12, 0.3, 0.06), Vector3(-0.42, 1.55, 0.98), NAVY)
	var eye_glow := _glow(e, Vector3(-0.35, 1.55, 1.1), 1.9, CORAL, 0.4)
	_eye_glow = eye_glow.material_override
	# Trivella: collare e cono che gira.
	_cyl(e, 0.66, 0.3, Vector3(-1.15, 1.42, 0), IRON, Vector3(0, 0, PI / 2.0))
	_cyl(e, 0.7, 0.1, Vector3(-1.32, 1.42, 0), YELLOW, Vector3(0, 0, PI / 2.0))
	var pivot := Node3D.new()
	pivot.position = Vector3(-2.25, 1.42, 0)
	pivot.rotation = Vector3(0, 0, PI / 2.0)
	e.add_child(pivot)
	_drill = _cyl(pivot, 0.6, 1.8, Vector3.ZERO, Color("c9d2f0"), Vector3.ZERO, 0.0, 6)
	for k in 3:
		var t := 0.25 + k * 0.25
		_cyl(_drill, 0.6 * (1.0 - t) + 0.05, 0.07, Vector3(0, -0.9 + 1.8 * t, 0), STEEL_DARK, Vector3.ZERO, -1.0, 6)

	_collect = []
	_enemy_shield = _ring(e, Vector3(-2.4, 1.4, 0), 1.25)
	_smoke = _particles(e, Vector3(0.75, 3.15, -0.2), Color("8d93b8"), 0.22)
	_smoke.direction = Vector3(1, 1, 0)
	_smoke.spread = 15.0
	_smoke.initial_velocity_min = 1.2
	_smoke.initial_velocity_max = 2.0
	_smoke.gravity = Vector3(2.5, 0.6, 0)
	_smoke.lifetime = 1.1
	_smoke.amount = 7
	_smoke.emitting = true


# --- Mattoni ---------------------------------------------------------------

func _mat(color: Color, emissive: float = 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("base", color)
	mat.set_shader_parameter("emissive", emissive)
	_collect.append(mat)
	return mat


func _add(parent: Node3D, mesh: Mesh, pos: Vector3, rot: Vector3, color: Color, emissive: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat(color, emissive)
	node.position = pos
	node.rotation = rot
	parent.add_child(node)
	return node


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO,
		emissive: float = 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(parent, mesh, pos, rot, color, emissive)


func _cyl(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color,
		rot: Vector3 = Vector3.ZERO, top_radius: float = -1.0, segments: int = 12) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	return _add(parent, mesh, pos, rot, color, 0.0)


func _sphere(parent: Node3D, radius: float, pos: Vector3, color: Color, emissive: float = 0.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return _add(parent, mesh, pos, Vector3.ZERO, color, emissive)


func _glow(parent: Node3D, pos: Vector3, diameter: float, color: Color, strength: float) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = GLOW
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("strength", strength)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	node.scale = Vector3(diameter, diameter, 1.0)
	parent.add_child(node)
	return node


func _wheels(parent: Node3D, half_base: float) -> Array[Node3D]:
	var wheels: Array[Node3D] = []
	for wx: float in [-half_base, half_base]:
		_cyl(parent, 0.07, 1.1, Vector3(wx, RAIL_TOP + 0.3, 0), IRON, Vector3(PI / 2.0, 0, 0))
		for wz: float in [-0.5, 0.5]:
			var wheel := _cyl(parent, 0.3, 0.14, Vector3(wx, RAIL_TOP + 0.3, wz), STEEL, Vector3(PI / 2.0, 0, 0), -1.0, 8)
			_box(wheel, Vector3(0.5, 0.16, 0.1), Vector3.ZERO, IRON)
			_box(wheel, Vector3(0.1, 0.16, 0.5), Vector3.ZERO, IRON)
			wheels.append(wheel)
	return wheels


func _ring(parent: Node3D, pos: Vector3, radius: float) -> Node3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - 0.07
	mesh.outer_radius = radius
	mesh.rings = 20
	mesh.ring_segments = 6
	var ring := _add(parent, mesh, pos, Vector3(0, 0, PI / 2.0), SHIELD, 1.0)
	for a in 6:
		var dir := Vector3(cos(a * TAU / 6.0), 0, sin(a * TAU / 6.0))
		_box(ring, Vector3(0.16, 0.16, 0.16), dir * (radius - 0.03), CREAM, Vector3.ZERO, 1.0)
	return ring


func _particles(parent: Node3D, pos: Vector3, color: Color, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	p.mesh = mesh
	p.material_override = _mat(color, 1.0)
	p.position = pos
	parent.add_child(p)
	return p


## Gruppo di oggetti che scorre e si ripete ogni "period" unità.
func _loop(period: float, factor: float, parent: Node3D = self) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	_loops.append({"node": node, "period": period, "factor": factor})
	return node
