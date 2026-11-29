extends Node3D
## La scena 3D di un luogo della mappa: infermeria, banco da lavoro, deposito
## o rimessa. Personaggio e mezzo ci stanno dentro, fermi. Stessa resa degli
## scontri; va messa dentro un SubViewport suo.

const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")
const ModelsAtc := preload("res://scripts/models_atc.gd")

## Colore dell'aria e delle due luci di ogni luogo.
const MOOD := {
	"rest": {"sky": Color("1a2436"), "key": Color("ffd9a8"), "fill": Color("35e0b0")},
	"forge": {"sky": Color("2a1810"), "key": Color("ff8a3a"), "fill": Color("ffb347")},
	"relic": {"sky": Color("1c1436"), "key": Color("c9a0ff"), "fill": Color("35e0b0")},
	"garage": {"sky": Color("141c34"), "key": Color("8fb8ff"), "fill": Color("f2b01e")},
}

const CHARACTER_AT := Vector3(-2.3, 0.0, 1.1)
const VEHICLE_AT := Vector3(1.5, 0.0, -0.2)

var k := Kit.new()
var camera: Camera3D
var time := 0.0
var site := "rest"
var character := ""
var vehicle := ""
## Altezza dell'immagine in pixel: la telecamera si sposta a pixel interi.
var pixel_height := 212.0

var _character: Dictionary = {}
var _vehicle: Dictionary = {}
var _floaters: Array[Node3D] = []
var _flash: MeshInstance3D
var _flash_power := 0.0
var _cheer := 0.0


func _ready() -> void:
	var mood: Dictionary = MOOD[site]
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 120.0
	add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = mood["sky"]
	camera.environment = env
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.light_energy = 0.7
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	sun.look_at_from_position(Vector3(-5.5, 10, 7), Vector3.ZERO)
	_add_outline_pass()
	_build_room(mood)
	match site:
		"rest":
			_build_infirmary()
		"forge":
			_build_bench()
		"relic":
			_build_depot()
		"garage":
			_build_garage()
	# Il mezzo è parcheggiato su uno spezzone di binario, il personaggio accanto.
	var park := k.group(self, VEHICLE_AT, Vector3(0, 0.25, 0))
	for z: float in [-0.5, 0.5]:
		k.box(park, Vector3(4.6, 0.12, 0.08), Vector3(0, 0.16, z), Kit.STEEL_DARK, 0.6)
	for i in 9:
		k.box(park, Vector3(0.22, 0.1, 1.5), Vector3(-2.0 + i * 0.5, 0.05, 0), Kit.WOOD, 0.4, Vector3.ZERO, 0.0, Kit.WOOD_DARK)
	_vehicle = ModelsAtc.vehicle(k, park, vehicle)
	var stand := k.group(self, CHARACTER_AT, Vector3(0, -1.1, 0))
	_character = ModelsAtc.character(k, stand, character)
	# Personaggio e mezzo a piena luce, come negli scontri.
	k.make_unique(_vehicle["root"])
	k.make_unique(_character["root"])
	_flash = k.glow(self, Vector3(0, 1.6, 1.0), 9.0, mood["fill"], 0.0)


## Rettangolo a tutto schermo che disegna il contorno (vedi outline.gdshader).
func _add_outline_pass() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.custom_aabb = AABB(Vector3.ONE * -10000.0, Vector3.ONE * 20000.0)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/outline.gdshader")
	material.render_priority = -100
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 16384.0
	camera.add_child(node)
	node.position = Vector3(0, 0, -1)


## Pavimento, parete di roccia sul fondo e le due luci del luogo.
func _build_room(mood: Dictionary) -> void:
	k.box(self, Vector3(30, 0.1, 30), Vector3(0, -0.05, 0), Kit.FLOOR, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
	k.box(self, Vector3(16, 6, 0.4), Vector3(0, 3.0, -3.6), Kit.ROCK, 0.5, Vector3.ZERO, 0.0, Kit.ROCK_LIGHT)
	# Travi di legno che reggono la volta.
	for x: float in [-5.2, -1.6, 2.0, 5.6]:
		k.box(self, Vector3(0.3, 4.6, 0.3), Vector3(x, 2.3, -3.3), Kit.WOOD_DARK, 0.4)
	k.box(self, Vector3(12.0, 0.3, 0.3), Vector3(0.2, 4.5, -3.3), Kit.WOOD, 0.4)
	k.light(self, Vector3(-3.4, 2.8, 1.8), mood["key"], 5.5, 10.0)
	k.light(self, Vector3(3.6, 2.6, -1.6), mood["fill"], 4.5, 9.0)
	k.glow(self, Vector3(0, 1.8, -3.2), 10.0, mood["fill"], 0.1)


## Infermeria: brandina, flebo, armadietto con la croce.
func _build_infirmary() -> void:
	var bed := k.group(self, Vector3(-3.6, 0, -1.9), Vector3(0, 0.2, 0))
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.4, 0.4]:
			k.cyl(bed, 0.05, 0.5, Vector3(x, 0.25, z), Kit.STEEL_DARK, 0.4)
	k.box(bed, Vector3(2.0, 0.1, 1.0), Vector3(0, 0.5, 0), Kit.STEEL_DARK, 0.4)
	k.box(bed, Vector3(1.9, 0.18, 0.9), Vector3(0, 0.64, 0), Kit.CREAM, 0.3)
	k.box(bed, Vector3(1.1, 0.08, 0.94), Vector3(0.38, 0.76, 0), Kit.TEAL, 0.2)
	k.box(bed, Vector3(0.45, 0.14, 0.6), Vector3(-0.66, 0.8, 0), Kit.BONE, 0.1)
	k.box(bed, Vector3(0.08, 0.7, 1.0), Vector3(-0.98, 0.85, 0), Kit.STEEL_DARK, 0.4)
	# Flebo.
	k.cyl(self, 0.22, 0.06, Vector3(-2.2, 0.03, -2.4), Kit.IRON, 0.3)
	k.cyl(self, 0.035, 2.3, Vector3(-2.2, 1.15, -2.4), Kit.STEEL, 0.2)
	k.box(self, Vector3(0.5, 0.04, 0.04), Vector3(-2.2, 2.3, -2.4), Kit.STEEL, 0.2)
	_floaters.append(k.ball(self, 0.16, Vector3(-2.0, 2.05, -2.4), Kit.CORAL, 0.0, 0.6, 0.44))
	# Armadietto a muro con la croce.
	k.box(self, Vector3(1.5, 1.2, 0.35), Vector3(0.2, 2.5, -3.25), Kit.CREAM, 0.35)
	k.box(self, Vector3(0.2, 0.7, 0.05), Vector3(0.2, 2.5, -3.05), Kit.CORAL, 0.0, Vector3.ZERO, 0.4)
	k.box(self, Vector3(0.7, 0.2, 0.05), Vector3(0.2, 2.5, -3.04), Kit.CORAL, 0.0, Vector3.ZERO, 0.4)
	# Cassa di bende e una lanterna.
	Models.crate(k, self, Vector3(4.6, 0.0, -2.4), 0.8, 0.3)
	k.box(self, Vector3(0.5, 0.12, 0.5), Vector3(4.6, 0.86, -2.4), Kit.CREAM, 0.2)
	Models.barrel(k, self, Vector3(5.4, 0.0, -1.2), Kit.TEAL)
	k.light(self, Vector3(-3.4, 1.8, -1.6), Kit.TEAL, 2.5, 4.0)


## Banco da lavoro: banco con morsa, incudine, ingranaggio a muro, braciere.
func _build_bench() -> void:
	var bench := k.group(self, Vector3(-3.7, 0, -2.0), Vector3(0, 0.15, 0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.4, 0.4]:
			k.box(bench, Vector3(0.14, 0.95, 0.14), Vector3(x, 0.47, z), Kit.WOOD_DARK, 0.4)
	k.box(bench, Vector3(2.4, 0.16, 1.1), Vector3(0, 1.02, 0), Kit.WOOD, 0.4, Vector3.ZERO, 0.0, Kit.WOOD_DARK)
	k.box(bench, Vector3(0.3, 0.3, 0.4), Vector3(-0.8, 1.25, 0.2), Kit.IRON, 0.4)
	k.box(bench, Vector3(0.5, 0.12, 0.12), Vector3(-0.8, 1.42, 0.2), Kit.STEEL, 0.3)
	# Una carta appoggiata sul banco, che brilla.
	_floaters.append(k.box(bench, Vector3(0.42, 0.03, 0.6), Vector3(0.3, 1.32, 0.0), Kit.CREAM, 0.0, Vector3(0, 0.3, 0), 0.5))
	k.box(bench, Vector3(0.08, 0.08, 0.5), Vector3(0.9, 1.14, -0.1), Kit.WOOD_DARK, 0.2, Vector3(0, 0.6, 0))
	k.box(bench, Vector3(0.22, 0.16, 0.16), Vector3(1.04, 1.16, -0.3), Kit.STEEL, 0.3, Vector3(0, 0.6, 0))
	# Incudine su un ceppo.
	k.cyl(self, 0.4, 0.6, Vector3(-1.4, 0.3, -2.3), Kit.WOOD_DARK, 0.4)
	k.box(self, Vector3(0.9, 0.22, 0.4), Vector3(-1.4, 0.82, -2.3), Kit.IRON, 0.4)
	k.box(self, Vector3(0.5, 0.2, 0.3), Vector3(-1.4, 0.66, -2.3), Kit.IRON, 0.4)
	# Ingranaggi a muro.
	var gear := k.extrude(self, Kit.gear_outline(0.85, 10, 0.18), 0.16, Vector3(0.6, 2.9, -3.3), Kit.GOLD, 0.5, Kit.Z_AXIS)
	gear.set_meta("spin", 0.25)
	_floaters.append(gear)
	var small_gear := k.extrude(self, Kit.gear_outline(0.5, 8, 0.14), 0.16, Vector3(1.78, 2.2, -3.3), Kit.RUST, 0.5, Kit.Z_AXIS)
	small_gear.set_meta("spin", -0.42)
	_floaters.append(small_gear)
	# Braciere: un barile con le braci e le scintille.
	Models.barrel(k, self, Vector3(4.8, 0.0, -2.0), Kit.RUST_DARK)
	k.cyl(self, 0.36, 0.08, Vector3(4.8, 1.02, -2.0), Kit.LAMP, 0.0, Vector3.ZERO, -1.0, 10, 1.0)
	k.light(self, Vector3(4.8, 1.6, -1.8), Kit.LAMP, 4.0, 5.0)
	var sparks := k.particles(self, Vector3(4.8, 1.1, -2.0), Kit.LAMP, 0.06)
	sparks.amount = 14
	sparks.lifetime = 0.9
	sparks.direction = Vector3.UP
	sparks.spread = 25.0
	sparks.initial_velocity_min = 1.2
	sparks.initial_velocity_max = 2.4
	sparks.gravity = Vector3(0, -1.5, 0)


## Deposito: scaffali di casse e, su un piedistallo, la reliquia.
func _build_depot() -> void:
	# Scaffale sul fondo.
	for x: float in [-1.2, 1.6, 4.4]:
		k.box(self, Vector3(0.14, 3.2, 0.5), Vector3(x, 1.6, -3.1), Kit.STEEL_DARK, 0.5)
	for y: float in [1.0, 2.1, 3.1]:
		k.box(self, Vector3(5.8, 0.1, 0.6), Vector3(1.6, y, -3.1), Kit.WOOD, 0.4, Vector3.ZERO, 0.0, Kit.WOOD_DARK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for shelf: float in [0.0, 1.05, 2.15]:
		for i in 4:
			var x := -0.6 + i * 1.3 + rng.randf_range(-0.2, 0.2)
			if rng.randf() < 0.3:
				k.crystal(self, 0.14, 0.5, Vector3(x, shelf + 0.35, -3.05), Vector3(0, 0, rng.randf_range(-0.3, 0.3)))
			else:
				Models.crate(k, self, Vector3(x, shelf + 0.05, -3.05), rng.randf_range(0.4, 0.6), rng.randf_range(-0.3, 0.3))
	# Piedistallo con la reliquia che gira.
	k.cyl(self, 0.55, 0.3, Vector3(-3.8, 0.15, -1.6), Kit.CONCRETE, 0.4, Vector3.ZERO, -1.0, 8)
	k.cyl(self, 0.38, 0.9, Vector3(-3.8, 0.75, -1.6), Kit.CONCRETE, 0.4, Vector3.ZERO, 0.3, 8)
	var relic := k.crystal(self, 0.3, 0.9, Vector3(-3.8, 1.9, -1.6), Vector3.ZERO, Color("c9a0ff"))
	relic.set_meta("spin", 0.9)
	relic.set_meta("bob", 0.12)
	_floaters.append(relic)
	k.glow(self, Vector3(-3.8, 1.9, -1.5), 3.2, Color("c9a0ff"), 0.35)
	k.light(self, Vector3(-3.8, 2.2, -1.0), Color("c9a0ff"), 3.5, 4.5)
	Models.barrel(k, self, Vector3(5.4, 0.0, -1.4), Kit.FLESH_DARK, true)
	Models.crate(k, self, Vector3(-5.2, 0.0, -2.6), 0.9, 0.5)
	Models.crate(k, self, Vector3(-5.1, 0.9, -2.6), 0.6, -0.2)


## Rimessa: paranco sopra il mezzo, parete degli attrezzi, pila di ruote.
func _build_garage() -> void:
	# Paranco: due colonne, una trave, catena e gancio.
	for x: float in [-0.9, 4.2]:
		k.box(self, Vector3(0.3, 4.2, 0.3), Vector3(x, 2.1, -1.9), Kit.YELLOW, 0.5)
		k.box(self, Vector3(0.6, 0.12, 0.6), Vector3(x, 0.06, -1.9), Kit.IRON, 0.4)
	k.box(self, Vector3(5.6, 0.34, 0.34), Vector3(1.65, 4.2, -1.9), Kit.YELLOW, 0.5)
	k.box(self, Vector3(0.5, 0.3, 0.5), Vector3(1.6, 3.95, -1.9), Kit.IRON, 0.4)
	var chain := k.cyl(self, 0.04, 0.9, Vector3(1.6, 3.35, -1.9), Kit.STEEL, 0.3)
	chain.set_meta("bob", 0.05)
	_floaters.append(chain)
	var hook := k.ring(self, 0.18, 0.05, Vector3(1.6, 2.8, -1.9), Kit.STEEL, Kit.Z_AXIS)
	hook.set_meta("bob", 0.05)
	_floaters.append(hook)
	# Parete degli attrezzi.
	k.box(self, Vector3(2.6, 1.5, 0.1), Vector3(-3.4, 2.4, -3.3), Kit.STEEL_DARK, 0.5)
	for i in 5:
		k.box(self, Vector3(0.1, 0.5 + (i % 3) * 0.2, 0.06), Vector3(-4.4 + i * 0.5, 2.5, -3.22), Kit.STEEL if i % 2 == 0 else Kit.CORAL, 0.3,
			Vector3(0, 0, (i - 2) * 0.12))
	# Pila di ruote e una tanica.
	for i in 3:
		k.cyl(self, 0.5, 0.26, Vector3(-4.6, 0.13 + i * 0.27, -1.9), Kit.RUBBER, 0.3, Vector3.ZERO, -1.0, 12)
		k.cyl(self, 0.2, 0.28, Vector3(-4.6, 0.13 + i * 0.27, -1.9), Kit.STEEL_DARK, 0.3, Vector3.ZERO, -1.0, 8)
	Models.barrel(k, self, Vector3(-3.3, 0.0, -2.4), Kit.YELLOW)
	Models.crate(k, self, Vector3(5.6, 0.0, -2.2), 0.8, 0.4)
	# Strisce di pericolo a terra, attorno al binario.
	for i in 12:
		k.box(self, Vector3(0.36, 0.02, 0.16), Vector3(-1.0 + i * 0.46, 0.01, 1.25), Kit.YELLOW if i % 2 == 0 else Kit.NAVY, 0.5)
	k.light(self, Vector3(1.6, 3.4, -0.6), Kit.YELLOW, 3.0, 6.0)


## Un lampo e un sobbalzo quando si sceglie qualcosa.
func cheer() -> void:
	_flash_power = 1.0
	_cheer = 1.0


func _process(delta: float) -> void:
	time += delta
	_flash_power = maxf(0.0, _flash_power - delta * 1.6)
	_cheer = maxf(0.0, _cheer - delta * 1.8)
	if _flash != null:
		(_flash.material_override as ShaderMaterial).set_shader_parameter("strength", _flash_power * 0.5)
	for node in _floaters:
		if node.has_meta("spin"):
			node.rotate_object_local(Vector3.UP, delta * float(node.get_meta("spin")))
		if node.has_meta("bob"):
			if not node.has_meta("home"):
				node.set_meta("home", node.position.y)
			node.position.y = float(node.get_meta("home")) + sin(time * 1.6) * float(node.get_meta("bob"))
	if not _character.is_empty():
		ModelsAtc.pose(_character, sin(_cheer * PI) * 1.2, time)
		(_character["root"] as Node3D).position.y = sin(_cheer * PI) * 0.25
	if not _vehicle.is_empty():
		var body: Node3D = _vehicle["body"]
		body.position.y = sin(time * 11.0) * 0.008
		ModelsAtc.animate_vehicle(_vehicle, time, delta)

	var pitch := 0.42
	var yaw := -0.3
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.size = 6.6
	var target := Vector3(0.2, 1.75, 0)
	camera.position = target + dir * 30.0
	camera.look_at(target)
	# Scatti di un pixel esatto, come negli scontri.
	var texel := camera.size / pixel_height
	var right := camera.basis.x
	var up := camera.basis.y
	var x := camera.position.dot(right) / texel
	var y := camera.position.dot(up) / texel
	camera.position -= right * (x - roundf(x)) * texel + up * (y - roundf(y)) * texel
