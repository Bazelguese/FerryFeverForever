extends Node3D
## La scena 3D di un luogo della mappa: infermeria, banco da lavoro, deposito
## o rimessa. Personaggio e mezzo ci stanno dentro, fermi. Stessa resa degli
## scontri; va messa dentro un SubViewport suo.

const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")
const ModelsAtc := preload("res://scripts/models_atc.gd")

## Aria e bagliore di ogni luogo, e dove stanno personaggio e mezzo.
const MOOD := {
	"rest": {"sky": Color("141e2c"), "fill": Color("35e0b0"),
		"char": Vector3(-2.0, 0.08, 0.9), "veh": Vector3(1.9, 0.08, 1.2), "veh_yaw": 0.0},
	"forge": {"sky": Color("20120c"), "fill": Color("ffb347"),
		"char": Vector3(-2.1, 0.0, 1.0), "veh": Vector3(1.8, 0.0, 1.5), "veh_yaw": 0.0},
	"relic": {"sky": Color("120e28"), "fill": Color("c9a0ff"),
		"char": Vector3(-1.5, 0.0, 1.1), "veh": Vector3(2.0, 0.0, 1.4), "veh_yaw": 0.05},
	"garage": {"sky": Color("0e1424"), "fill": Color("f2b01e"),
		"char": Vector3(-2.4, 0.0, 1.5), "veh": Vector3(1.6, 0.2, 0.3), "veh_yaw": -0.3},
}

const VIOLET := Color("c9a0ff")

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
## Oggetti che si muovono da soli (vedi _animate): il come sta nei loro "meta".
var _floaters: Array[Node3D] = []
## Luci che tremolano: [luce, energia di base, velocità, ampiezza].
var _flickers: Array = []
var _flash: MeshInstance3D
var _flash_power := 0.0
var _cheer := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var mood: Dictionary = MOOD[site]
	_rng.seed = 23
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
	sun.light_energy = 0.55
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	sun.look_at_from_position(Vector3(-5.5, 10, 7), Vector3.ZERO)
	_add_outline_pass()
	match site:
		"rest":
			_build_infirmary()
		"forge":
			_build_forge()
		"relic":
			_build_vault()
		"garage":
			_build_garage()
	# Il mezzo è parcheggiato su uno spezzone di binario, il personaggio accanto.
	var park := k.group(self, mood["veh"], Vector3(0, float(mood["veh_yaw"]) + 0.3, 0))
	for z: float in [-0.5, 0.5]:
		k.box(park, Vector3(4.6, 0.12, 0.08), Vector3(0, 0.16, z), Kit.STEEL_DARK, 0.6)
	for i in 9:
		k.box(park, Vector3(0.22, 0.1, 1.5), Vector3(-2.0 + i * 0.5, 0.05, 0), Kit.WOOD, 0.4, Vector3.ZERO, 0.0, Kit.WOOD_DARK)
	_vehicle = ModelsAtc.vehicle(k, park, vehicle)
	var stand := k.group(self, mood["char"], Vector3(0, -0.8, 0))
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


# --- Pezzi che tornano in più luoghi -----------------------------------------

func _moving(node: Node3D, key: String, value: Variant) -> Node3D:
	node.set_meta(key, value)
	if not _floaters.has(node):
		_floaters.append(node)
	return node


## Luce vera che tremola un poco.
func _flame(pos: Vector3, color: Color, energy: float, radius: float, speed: float = 9.0, amount: float = 0.15) -> void:
	_flickers.append([k.light(self, pos, color, energy, radius), energy, speed, amount])


## Lampada appesa a un cavo: paralume, lampadina e alone. "lit" le dà una luce vera.
func _hanging_lamp(top: Vector3, drop: float, color: Color, lit: float = 0.0) -> void:
	var bulb := top - Vector3(0, drop, 0)
	k.cyl(self, 0.02, drop, top - Vector3(0, drop / 2.0, 0), Kit.RUBBER)
	k.cyl(self, 0.34, 0.24, bulb + Vector3(0, 0.14, 0), Kit.IRON, 0.4, Vector3.ZERO, 0.08, 8)
	k.ball(self, 0.13, bulb, color, 0.0, 1.0)
	k.glow(self, bulb, 2.0, color, 0.3)
	if lit > 0.0:
		_flame(bulb - Vector3(0, 0.3, 0), color, lit, 6.5, 5.0, 0.06)


## Fila di lanternine colorate appese a un filo che fa la pancia.
func _lantern_string(from: Vector3, to: Vector3, sag: float, count: int, colors: Array) -> void:
	var path := Models.arc(from, to, Vector3(0, -sag, 0), 10)
	k.tube(self, path, 0.015, Vector3.ZERO, Kit.RUBBER)
	for i in count:
		var t := (i + 0.5) / count
		var control := (from + to) / 2.0 + Vector3(0, -sag, 0)
		var at := from.lerp(control, t).lerp(control.lerp(to, t), t)
		var color: Color = colors[i % colors.size()]
		k.box(self, Vector3(0.14, 0.2, 0.14), at - Vector3(0, 0.14, 0), color, 0.0, Vector3.ZERO, 1.0)
		k.box(self, Vector3(0.18, 0.04, 0.18), at - Vector3(0, 0.02, 0), Kit.IRON)


## Fila di boccette luminose su una mensola.
func _bottles(from: Vector3, count: int, step: float) -> void:
	var colors := [Kit.TEAL, Kit.LAMP, Kit.CORAL, Kit.SHIELD, VIOLET, Kit.CREAM]
	for i in count:
		var h := _rng.randf_range(0.16, 0.34)
		var color: Color = colors[_rng.randi() % colors.size()]
		k.cyl(self, _rng.randf_range(0.05, 0.08), h, from + Vector3(i * step, h / 2.0, 0), color, 0.0, Vector3.ZERO, -1.0, 6, 0.7)
		k.cyl(self, 0.03, 0.06, from + Vector3(i * step, h + 0.03, 0), Kit.WOOD_DARK, 0.0, Vector3.ZERO, -1.0, 5)


## Cavo che pende fra due punti.
func _cable(from: Vector3, to: Vector3, sag: float, color: Color, radius: float = 0.03) -> void:
	k.tube(self, Models.arc(from, to, Vector3(0, -sag, 0), 10), radius, Vector3.ZERO, color, 0.2)


## Attrezzi appesi a un pannello: sagome semplici, ognuna diversa.
func _tool_board(center: Vector3, width: float, height: float) -> void:
	k.box(self, Vector3(width, height, 0.08), center, Kit.STEEL_DARK, 0.5)
	k.box(self, Vector3(width + 0.14, 0.08, 0.12), center + Vector3(0, height / 2.0, 0), Kit.IRON)
	var slots := int(width / 0.42)
	for i in slots:
		var x := center.x - width / 2.0 + 0.3 + i * 0.42
		var z := center.z + 0.07
		var tilt := Vector3(0, 0, _rng.randf_range(-0.15, 0.15))
		match i % 4:
			0:  # martello
				k.box(self, Vector3(0.07, 0.62, 0.05), Vector3(x, center.y - 0.08, z), Kit.WOOD, 0.3, tilt)
				k.box(self, Vector3(0.28, 0.14, 0.08), Vector3(x, center.y + 0.24, z), Kit.STEEL, 0.3, tilt)
			1:  # chiave
				k.box(self, Vector3(0.07, 0.7, 0.04), Vector3(x, center.y, z), Kit.STEEL, 0.3, tilt)
				k.ring(self, 0.1, 0.035, Vector3(x, center.y + 0.36, z), Kit.STEEL, Kit.Z_AXIS)
			2:  # cacciavite
				k.box(self, Vector3(0.1, 0.26, 0.06), Vector3(x, center.y + 0.2, z), Kit.CORAL, 0.2, tilt)
				k.box(self, Vector3(0.03, 0.44, 0.03), Vector3(x, center.y - 0.14, z), Kit.STEEL, 0.0, tilt)
			3:  # sega
				k.box(self, Vector3(0.2, 0.2, 0.05), Vector3(x, center.y + 0.24, z), Kit.YELLOW, 0.3, tilt)
				k.box(self, Vector3(0.14, 0.5, 0.02), Vector3(x, center.y - 0.1, z), Kit.BONE, 0.3, tilt)


## Pila di ruote.
func _tyres(at: Vector3, count: int) -> void:
	for i in count:
		var shift := Vector3(_rng.randf_range(-0.06, 0.06), 0.14 + i * 0.28, _rng.randf_range(-0.06, 0.06))
		k.cyl(self, 0.5, 0.27, at + shift, Kit.RUBBER, 0.3, Vector3.ZERO, -1.0, 12)
		k.cyl(self, 0.22, 0.29, at + shift, Kit.STEEL_DARK, 0.4, Vector3.ZERO, -1.0, 8)


# --- Infermeria: una tenda da campo abusiva ----------------------------------

func _build_infirmary() -> void:
	# Roccia attorno, e dentro un tavolato di assi.
	k.box(self, Vector3(30, 0.1, 30), Vector3(0, -0.05, 0), Kit.FLOOR, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
	k.box(self, Vector3(16, 7, 0.4), Vector3(0, 3.5, -4.1), Kit.ROCK, 0.5, Vector3.ZERO, 0.0, Kit.ROCK_LIGHT)
	for i in 9:
		k.box(self, Vector3(10.6, 0.08, 0.62), Vector3(_rng.randf_range(-0.15, 0.15), 0.04, -3.3 + i * 0.66),
			Kit.WOOD if i % 2 == 0 else Kit.WOOD_DARK, 0.5, Vector3.ZERO, 0.0, Kit.WOOD_DARK)
	# Tappeto rattoppato.
	k.box(self, Vector3(3.4, 0.03, 2.1), Vector3(-2.1, 0.1, 0.9), Kit.CORAL, 0.6, Vector3(0, 0.08, 0), 0.0, Kit.RUST_DARK)
	k.box(self, Vector3(2.8, 0.035, 1.5), Vector3(-2.1, 0.1, 0.9), Kit.CREAM, 0.6, Vector3(0, 0.08, 0), 0.0, Kit.RUST)
	k.box(self, Vector3(0.7, 0.04, 0.6), Vector3(-1.4, 0.1, 1.2), Kit.TEAL, 0.5, Vector3(0, 0.5, 0))
	# Parete della tenda: teli a strisce, ognuno un po' storto.
	for i in 15:
		k.box(self, Vector3(0.74, 3.5, 0.06), Vector3(-5.2 + i * 0.75, 1.75, -3.45 + (i % 2) * 0.05),
			[Kit.CLOTH, Kit.CLOTH_DARK, Kit.CLOTH, Kit.LEATHER][i % 4], 0.5, Vector3(0, 0, _rng.randf_range(-0.03, 0.03)), 0.0, Kit.CLOTH_DARK)
	# Tetto di telo, con la mantovana a punte rosse e bianche.
	for i in 12:
		k.box(self, Vector3(0.9, 0.06, 2.9), Vector3(-4.95 + i * 0.9, 3.95, -2.2), Kit.MAW if i % 2 == 0 else Kit.BONE, 0.5, Vector3(0.36, 0, 0),
			0.0, Kit.CLOTH_DARK)
	for i in 13:
		k.box(self, Vector3(0.82, 0.42, 0.05), Vector3(-5.0 + i * 0.84, 3.24, -0.86), Kit.CORAL if i % 2 == 0 else Kit.CREAM, 0.4)
	for x: float in [-4.55, 4.55]:
		k.cyl(self, 0.09, 3.5, Vector3(x, 1.75, -0.86), Kit.WOOD, 0.4)
	_lantern_string(Vector3(-4.55, 3.0, -0.8), Vector3(4.55, 3.0, -0.8), 0.5, 11, [Kit.LAMP, Kit.TEAL, Kit.CORAL])
	# Croce al neon, storta, appesa in mezzo.
	var sign := k.group(self, Vector3(0.3, 1.7, -3.3), Vector3(0, 0, 0.07))
	k.box(sign, Vector3(1.5, 1.5, 0.1), Vector3.ZERO, Kit.IRON, 0.5)
	k.box(sign, Vector3(0.3, 1.1, 0.06), Vector3(0, 0, 0.08), Kit.CORAL, 0.0, Vector3.ZERO, 1.0)
	k.box(sign, Vector3(1.1, 0.3, 0.06), Vector3(0, 0, 0.09), Kit.CORAL, 0.0, Vector3.ZERO, 1.0)
	k.glow(self, Vector3(0.3, 1.7, -3.1), 3.4, Kit.CORAL, 0.3)
	_flame(Vector3(0.3, 1.7, -2.5), Kit.CORAL, 3.0, 5.0, 17.0, 0.3)
	_cable(Vector3(-0.4, 2.6, -3.3), Vector3(-3.0, 3.4, -3.3), 0.4, Kit.RUBBER)
	# Brandina fatta con la portiera di un carrello, e la flebo.
	var bed := k.group(self, Vector3(-3.1, 0.08, -2.1), Vector3(0, 0.18, 0))
	for x: float in [-0.8, 0.8]:
		k.cyl(bed, 0.3, 0.44, Vector3(x, 0.22, 0), Kit.RUST, 0.7, Kit.Z_AXIS)
	k.box(bed, Vector3(2.2, 0.1, 1.05), Vector3(0, 0.5, 0), Kit.YELLOW, 0.7)
	k.box(bed, Vector3(2.0, 0.2, 0.95), Vector3(0, 0.65, 0), Kit.CREAM, 0.4)
	k.box(bed, Vector3(1.2, 0.09, 1.0), Vector3(0.4, 0.78, 0), Kit.TEAL, 0.3)
	k.box(bed, Vector3(0.45, 0.14, 0.62), Vector3(-0.7, 0.82, 0), Kit.BONE, 0.2)
	k.box(bed, Vector3(0.1, 1.1, 1.15), Vector3(-1.1, 0.95, 0), Kit.YELLOW, 0.7)
	k.box(bed, Vector3(0.12, 0.4, 0.6), Vector3(-1.1, 1.15, 0), Kit.NAVY)
	k.cyl(self, 0.22, 0.06, Vector3(-1.6, 0.11, -2.7), Kit.IRON, 0.3)
	k.cyl(self, 0.035, 2.3, Vector3(-1.6, 1.23, -2.7), Kit.STEEL, 0.2)
	k.box(self, Vector3(0.5, 0.04, 0.04), Vector3(-1.6, 2.38, -2.7), Kit.STEEL, 0.2)
	_moving(k.ball(self, 0.16, Vector3(-1.4, 2.13, -2.7), Kit.CORAL, 0.0, 0.7, 0.44), "bob", 0.02)
	_cable(Vector3(-1.4, 1.95, -2.7), Vector3(-2.5, 0.95, -2.2), 0.5, Kit.CREAM, 0.012)
	# Seconda brandina, occupata: qualcuno dorme sotto la coperta.
	var cot := k.group(self, Vector3(3.5, 0.08, -2.5), Vector3(0, -0.12, 0))
	for x: float in [-0.9, 0.9]:
		k.box(cot, Vector3(0.08, 0.5, 0.9), Vector3(x, 0.25, 0), Kit.STEEL_DARK, 0.4)
	k.box(cot, Vector3(2.0, 0.14, 0.9), Vector3(0, 0.52, 0), Kit.CREAM, 0.4)
	_moving(k.ball(cot, 0.42, Vector3(0.1, 0.7, 0), Kit.CLOTH, 0.3, 0.0, 0.5), "breathe", 0.06)
	k.ball(cot, 0.17, Vector3(-0.7, 0.72, 0), Kit.SKIN, 0.2)
	# Paravento a tre ante.
	for i in 3:
		k.box(self, Vector3(0.8, 1.9, 0.05), Vector3(1.3 + i * 0.72, 1.05, -2.7), Kit.CREAM, 0.4, Vector3(0, 0.5 if i % 2 == 0 else -0.5, 0))
		k.box(self, Vector3(0.84, 0.08, 0.08), Vector3(1.3 + i * 0.72, 2.0, -2.7), Kit.WOOD_DARK, 0.0, Vector3(0, 0.5 if i % 2 == 0 else -0.5, 0))
	# Mensole di boccette.
	for shelf: Array in [[-4.3, 2.4, 6], [-4.3, 1.75, 5], [2.3, 2.3, 6]]:
		k.box(self, Vector3(shelf[2] * 0.3 + 0.2, 0.07, 0.3), Vector3(shelf[0] + shelf[2] * 0.15 - 0.1, shelf[1], -3.25), Kit.WOOD, 0.4)
		_bottles(Vector3(shelf[0], shelf[1] + 0.04, -3.2), shelf[2], 0.3)
	# Bidone dell'acqua, casse di bende, secchio.
	Models.barrel(k, self, Vector3(4.3, 0.08, -1.5), Kit.TEAL)
	k.cyl(self, 0.27, 0.04, Vector3(4.3, 1.0, -1.5), Kit.SHIELD, 0.0, Vector3.ZERO, -1.0, 10, 0.8)
	Models.crate(k, self, Vector3(-4.2, 0.08, -0.4), 0.8, 0.3)
	k.box(self, Vector3(0.5, 0.14, 0.5), Vector3(-4.2, 0.95, -0.4), Kit.CREAM, 0.2, Vector3(0, 0.3, 0))
	k.box(self, Vector3(0.12, 0.3, 0.04), Vector3(-4.2, 0.5, 0.02), Kit.CORAL, 0.0, Vector3(0, 0.3, 0), 0.6)
	k.box(self, Vector3(0.3, 0.12, 0.04), Vector3(-4.2, 0.5, 0.03), Kit.CORAL, 0.0, Vector3(0, 0.3, 0), 0.6)
	# In primo piano: una barella appoggiata e qualche cassa.
	Models.crate(k, self, Vector3(-4.2, 0.0, 3.0), 1.0, 0.5)
	Models.crate(k, self, Vector3(-3.2, 0.0, 3.3), 0.6, -0.3)
	k.cyl(self, 0.3, 0.4, Vector3(4.3, 0.2, 2.9), Kit.STEEL, 0.5, Vector3.ZERO, 0.24, 8)
	_hanging_lamp(Vector3(-2.2, 4.6, 0.9), 1.7, Kit.LAMP, 5.0)
	k.light(self, Vector3(-3.4, 1.9, -1.4), Kit.TEAL, 2.6, 4.5)
	k.light(self, Vector3(3.6, 2.0, 2.4), Kit.CREAM, 2.4, 7.0)
	k.glow(self, Vector3(0, 1.6, -3.0), 9.0, Kit.TEAL, 0.07)


# --- Banco da lavoro: una fucina di rottami ----------------------------------

func _build_forge() -> void:
	# Lastre di pietra annerite, e una parete di mattoni.
	k.box(self, Vector3(30, 0.1, 30), Vector3(0, -0.08, 0), Kit.NAVY, 0.3)
	for ix in 9:
		for iz in 6:
			var tone: Color = [Kit.CONCRETE, Kit.ROCK_LIGHT, Kit.ROCK][(ix * 2 + iz) % 3]
			k.box(self, Vector3(1.32, 0.1, 1.32), Vector3(-5.6 + ix * 1.4, _rng.randf_range(-0.03, 0.0), -3.4 + iz * 1.4), tone, 0.6,
				Vector3.ZERO, 0.0, Kit.NAVY)
	k.box(self, Vector3(16, 7, 0.4), Vector3(0, 3.5, -4.0), Kit.RUST_DARK, 0.6, Vector3.ZERO, 0.0, Kit.NAVY)
	for row in 9:
		for col in 10:
			if _rng.randf() < 0.22:
				continue
			k.box(self, Vector3(1.12, 0.46, 0.12), Vector3(-5.9 + col * 1.2 + (row % 2) * 0.6, 0.27 + row * 0.52, -3.78),
				Kit.RUST if (row + col) % 3 != 0 else Kit.WOOD_DARK, 0.6, Vector3.ZERO, 0.0, Kit.NAVY)
	# La fornace: bocca accesa, cappa e camino che sale.
	var furnace := k.group(self, Vector3(3.5, 0, -2.6))
	k.box(furnace, Vector3(2.6, 2.7, 1.7), Vector3(0, 1.35, 0), Kit.IRON, 0.6)
	k.box(furnace, Vector3(2.8, 0.2, 1.9), Vector3(0, 0.1, 0), Kit.RUST_DARK, 0.5)
	k.box(furnace, Vector3(1.5, 1.0, 0.1), Vector3(0, 1.45, 0.86), Kit.LAMP, 0.0, Vector3.ZERO, 1.0)
	k.box(furnace, Vector3(1.0, 0.6, 0.12), Vector3(0, 1.3, 0.88), Kit.CREAM, 0.0, Vector3.ZERO, 1.0)
	for x: float in [-0.85, 0.85]:
		k.box(furnace, Vector3(0.22, 1.3, 0.22), Vector3(x, 1.5, 0.9), Kit.RUST, 0.5)
	k.box(furnace, Vector3(2.0, 0.24, 0.24), Vector3(0, 2.15, 0.9), Kit.RUST, 0.5)
	for i in 5:
		k.box(furnace, Vector3(0.05, 1.0, 0.05), Vector3(-0.6 + i * 0.3, 1.45, 0.94), Kit.NAVY)
	k.cyl(furnace, 1.5, 1.0, Vector3(0, 3.2, 0), Kit.STEEL_DARK, 0.6, Vector3.ZERO, 0.5, 4)
	k.cyl(furnace, 0.45, 3.0, Vector3(0, 5.1, 0), Kit.STEEL_DARK, 0.6, Vector3.ZERO, -1.0, 8)
	k.glow(self, Vector3(3.5, 1.5, -1.5), 5.0, Kit.LAMP, 0.4)
	_flame(Vector3(3.5, 1.5, -1.0), Kit.LAMP, 6.5, 8.0, 11.0, 0.22)
	var embers := k.particles(self, Vector3(3.5, 1.3, -1.7), Kit.LAMP, 0.06)
	embers.amount = 18
	embers.lifetime = 1.4
	embers.direction = Vector3(0, 1, 0.5)
	embers.spread = 35.0
	embers.initial_velocity_min = 0.8
	embers.initial_velocity_max = 2.2
	embers.gravity = Vector3(0, -0.6, 0)
	# Mantice.
	var bellows := k.group(self, Vector3(1.6, 0.5, -2.3), Vector3(0, 0, 0.0))
	k.box(bellows, Vector3(0.9, 0.08, 0.7), Vector3(0, -0.3, 0), Kit.WOOD, 0.4)
	_moving(k.box(bellows, Vector3(0.86, 0.5, 0.66), Vector3.ZERO, Kit.LEATHER, 0.4), "pump", 0.35)
	k.box(bellows, Vector3(0.9, 0.08, 0.7), Vector3(0, 0.3, 0), Kit.WOOD, 0.4)
	k.cyl(bellows, 0.07, 0.6, Vector3(0.7, -0.2, 0), Kit.IRON, 0.3, Kit.X_AXIS)
	# Tubi lungo il soffitto, con le flange e una valvola.
	k.cyl(self, 0.22, 11.0, Vector3(-0.6, 3.72, -3.72), Kit.STEEL_DARK, 0.6, Kit.X_AXIS, -1.0, 8)
	k.cyl(self, 0.1, 11.0, Vector3(-0.6, 3.36, -3.74), Kit.YELLOW, 0.7, Kit.X_AXIS, -1.0, 6)
	for i in 6:
		k.cyl(self, 0.29, 0.12, Vector3(-4.6 + i * 1.5, 3.72, -3.72), Kit.RUST, 0.5, Kit.X_AXIS, -1.0, 8)
	# Ingranaggi a muro, che girano uno contro l'altro.
	_moving(k.extrude(self, Kit.gear_outline(1.05, 12, 0.2), 0.18, Vector3(0.1, 2.5, -3.55), Kit.GOLD, 0.5, Kit.Z_AXIS), "spin", 0.25)
	_moving(k.extrude(self, Kit.gear_outline(0.6, 8, 0.16), 0.18, Vector3(1.45, 1.7, -3.55), Kit.RUST, 0.5, Kit.Z_AXIS), "spin", -0.44)
	_moving(k.extrude(self, Kit.gear_outline(0.42, 6, 0.14), 0.18, Vector3(-1.05, 1.65, -3.55), Kit.STEEL, 0.4, Kit.Z_AXIS), "spin", -0.62)
	# Il banco: un asse spesso su due barili, con la carta che aspetta.
	Models.barrel(k, self, Vector3(-4.2, 0.0, -2.4), Kit.CORAL)
	Models.barrel(k, self, Vector3(-2.3, 0.0, -2.4), Kit.TEAL)
	k.box(self, Vector3(3.0, 0.16, 1.15), Vector3(-3.25, 1.0, -2.4), Kit.WOOD, 0.5, Vector3.ZERO, 0.0, Kit.WOOD_DARK)
	k.box(self, Vector3(0.34, 0.3, 0.4), Vector3(-4.3, 1.23, -2.2), Kit.IRON, 0.4)
	k.box(self, Vector3(0.56, 0.12, 0.12), Vector3(-4.3, 1.42, -2.2), Kit.STEEL, 0.3)
	_moving(k.box(self, Vector3(0.44, 0.03, 0.62), Vector3(-3.5, 1.4, -2.3), Kit.CREAM, 0.0, Vector3(0.5, 0.3, 0), 0.9), "bob", 0.06)
	k.glow(self, Vector3(-3.5, 1.45, -2.2), 1.6, Kit.LAMP, 0.4)
	k.box(self, Vector3(0.6, 0.26, 0.36), Vector3(-2.5, 1.21, -2.5), Kit.CORAL, 0.5, Vector3(0, -0.3, 0))
	k.box(self, Vector3(0.08, 0.08, 0.5), Vector3(-2.9, 1.12, -2.0), Kit.WOOD_DARK, 0.2, Vector3(0, 0.6, 0))
	k.box(self, Vector3(0.22, 0.16, 0.16), Vector3(-2.76, 1.14, -2.2), Kit.STEEL, 0.3, Vector3(0, 0.6, 0))
	_tool_board(Vector3(-3.25, 2.55, -3.6), 2.6, 1.4)
	# Lampada da banco.
	k.cyl(self, 0.03, 0.7, Vector3(-3.9, 1.4, -2.8), Kit.IRON)
	k.cyl(self, 0.22, 0.2, Vector3(-3.8, 1.8, -2.7), Kit.YELLOW, 0.4, Vector3(0.4, 0, -0.4), 0.06, 8)
	k.glow(self, Vector3(-3.7, 1.65, -2.6), 1.6, Kit.LAMP, 0.35)
	k.light(self, Vector3(-3.7, 1.9, -1.9), Kit.LAMP, 3.2, 4.5)
	# Incudine sul ceppo, con un pezzo ancora rovente.
	k.cyl(self, 0.42, 0.6, Vector3(-0.6, 0.3, -2.0), Kit.WOOD_DARK, 0.4)
	k.box(self, Vector3(0.5, 0.2, 0.3), Vector3(-0.6, 0.68, -2.0), Kit.IRON, 0.4)
	k.box(self, Vector3(1.0, 0.22, 0.42), Vector3(-0.6, 0.86, -2.0), Kit.IRON, 0.4)
	k.box(self, Vector3(0.5, 0.06, 0.12), Vector3(-0.5, 1.0, -2.0), Kit.CORAL, 0.0, Vector3(0, 0.4, 0), 1.0)
	k.glow(self, Vector3(-0.5, 1.05, -1.9), 1.2, Kit.CORAL, 0.4)
	# Mola: una ruota di pietra che gira.
	for z: float in [-0.25, 0.25]:
		k.box(self, Vector3(0.1, 0.9, 0.08), Vector3(1.9, 0.45, -1.0 + z), Kit.WOOD_DARK, 0.4, Vector3(0, 0, 0.0))
	_moving(k.cyl(self, 0.5, 0.2, Vector3(1.9, 0.95, -1.0), Kit.CONCRETE, 0.5, Kit.Z_AXIS, -1.0, 12), "spin", 2.2)
	# Catene dal soffitto, una regge un ingranaggio.
	for chain: Array in [[-1.9, 1.5], [2.0, 2.2], [4.4, 1.2]]:
		k.cyl(self, 0.03, chain[1], Vector3(chain[0], 5.4 - chain[1] / 2.0, -1.6), Kit.STEEL, 0.4)
	_moving(k.extrude(self, Kit.gear_outline(0.34, 7, 0.1), 0.1, Vector3(2.0, 3.0, -1.6), Kit.GOLD, 0.5, Kit.Z_AXIS), "bob", 0.05)
	# Barile per la tempra, e in primo piano il mucchio di rottami.
	Models.barrel(k, self, Vector3(0.4, 0.0, -2.9), Kit.STEEL_DARK)
	k.cyl(self, 0.27, 0.04, Vector3(0.4, 0.92, -2.9), Kit.TEAL, 0.0, Vector3.ZERO, -1.0, 10, 0.8)
	Models.rubble(k, self, Vector3(4.1, 0.0, 2.9), _rng, 12, 0.7, Kit.RUST)
	k.extrude(self, Kit.gear_outline(0.6, 9, 0.16), 0.14, Vector3(3.9, 0.45, 2.7), Kit.STEEL_DARK, 0.6, Vector3(1.1, 0.4, 0))
	k.cyl(self, 0.12, 2.0, Vector3(4.3, 0.5, 2.4), Kit.YELLOW, 0.7, Vector3(0.3, 0, 1.2), -1.0, 6)
	Models.crate(k, self, Vector3(-4.2, 0.0, 2.9), 0.9, 0.4)
	Models.barrel(k, self, Vector3(-3.2, 0.0, 3.3), Kit.RUST, true)
	k.light(self, Vector3(-3.0, 3.0, 3.0), Kit.SHIELD, 2.2, 8.0)
	k.light(self, Vector3(-0.5, 1.5, -1.6), Kit.CORAL, 1.6, 3.0)


# --- Deposito: il caveau della vecchia compagnia -----------------------------

func _build_vault() -> void:
	# Pavimento a scacchi, crepato; parete di pietra.
	k.box(self, Vector3(30, 0.1, 30), Vector3(0, -0.08, 0), Kit.NAVY, 0.3)
	for ix in 10:
		for iz in 6:
			var lifted := _rng.randf() < 0.12
			k.box(self, Vector3(1.22, 0.1, 1.22), Vector3(-5.8 + ix * 1.28, 0.04 if lifted else -0.02, -3.4 + iz * 1.28),
				Kit.CONCRETE if (ix + iz) % 2 == 0 else Kit.IRON, 0.5,
				Vector3(_rng.randf_range(-0.06, 0.06), 0, _rng.randf_range(-0.06, 0.06)) if lifted else Vector3.ZERO, 0.0, Kit.NAVY)
	k.box(self, Vector3(16, 7, 0.4), Vector3(0, 3.5, -4.0), Kit.ROCK_LIGHT, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
	for row in 5:
		k.box(self, Vector3(16, 0.08, 0.06), Vector3(0, 0.9 + row * 1.1, -3.78), Kit.ROCK, 0.3)
	# La porta blindata: tonda, socchiusa, con la luce che esce da dietro.
	var door_at := Vector3(2.5, 1.95, -3.7)
	_moving(k.cyl(self, 1.6, 0.06, door_at, VIOLET, 0.0, Kit.Z_AXIS, -1.0, 20, 1.0), "pulse", 0.0)
	k.ring(self, 1.98, 0.38, door_at + Vector3(0, 0, 0.1), Kit.STEEL_DARK, Kit.Z_AXIS, 0.0, 0.5)
	for i in 12:
		var a := i * TAU / 12.0
		k.cyl(self, 0.1, 0.16, door_at + Vector3(cos(a) * 1.8, sin(a) * 1.8, 0.34), Kit.GOLD, 0.4, Kit.Z_AXIS, -1.0, 6)
	var door := k.group(self, door_at + Vector3(1.6, 0, 0.3), Vector3(0, 0.85, 0))
	k.cyl(door, 1.58, 0.4, Vector3(-1.6, 0, 0), Kit.STEEL, 0.6, Kit.Z_AXIS, -1.0, 20)
	k.cyl(door, 1.25, 0.1, Vector3(-1.6, 0, 0.24), Kit.STEEL_DARK, 0.5, Kit.Z_AXIS, -1.0, 20)
	k.ring(door, 1.0, 0.1, Vector3(-1.6, 0, 0.3), Kit.GOLD, Kit.Z_AXIS, 0.0, 0.4)
	var wheel := k.group(door, Vector3(-1.6, 0, 0.42))
	k.ring(wheel, 0.55, 0.09, Vector3.ZERO, Kit.GOLD, Kit.Z_AXIS, 0.0, 0.3)
	for i in 3:
		k.box(wheel, Vector3(1.06, 0.09, 0.07), Vector3.ZERO, Kit.GOLD, 0.3, Vector3(0, 0, i * PI / 3.0))
	k.cyl(wheel, 0.16, 0.2, Vector3.ZERO, Kit.IRON, 0.3, Kit.Z_AXIS, -1.0, 8)
	_moving(wheel, "roll", 0.3)
	for y: float in [-0.9, 0.9]:
		k.box(door, Vector3(0.5, 0.4, 0.5), Vector3(-0.1, y, 0), Kit.IRON, 0.4)
	k.glow(self, door_at + Vector3(-0.5, 0, 0.6), 5.0, VIOLET, 0.3)
	_flame(door_at + Vector3(-0.6, 0, 1.4), VIOLET, 4.5, 7.0, 2.0, 0.2)
	# Colonnato a sinistra, con una colonna spezzata, e l'architrave.
	for column: Array in [[-4.25, 2.9], [-2.05, 2.9], [-0.55, 1.3]]:
		var x: float = column[0]
		var h: float = column[1]
		k.box(self, Vector3(1.2, 0.3, 1.2), Vector3(x, 0.15, -2.9), Kit.CONCRETE, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
		k.cyl(self, 0.44, h, Vector3(x, 0.3 + h / 2.0, -2.9), Kit.BONE, 0.6, Vector3.ZERO, 0.38, 8, 0.0, Kit.ROCK)
		if h > 2.0:
			k.box(self, Vector3(1.1, 0.3, 1.1), Vector3(x, 0.45 + h, -2.9), Kit.CONCRETE, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
	k.box(self, Vector3(3.6, 0.4, 1.0), Vector3(-3.15, 3.7, -2.9), Kit.CONCRETE, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
	k.cyl(self, 0.42, 1.5, Vector3(0.4, 0.42, -1.5), Kit.BONE, 0.6, Vector3(0, 0.5, PI / 2.0), -1.0, 8, 0.0, Kit.ROCK)
	# Fra le colonne: gradini, piedistallo, e la reliquia sotto un fascio di luce.
	var altar := Vector3(-3.15, 0, -2.5)
	k.cyl(self, 1.25, 0.2, altar + Vector3(0, 0.1, 0), Kit.CONCRETE, 0.5, Vector3.ZERO, -1.0, 10, 0.0, Kit.ROCK)
	k.cyl(self, 0.9, 0.2, altar + Vector3(0, 0.3, 0), Kit.CONCRETE, 0.5, Vector3.ZERO, -1.0, 10, 0.0, Kit.ROCK)
	k.cyl(self, 0.4, 0.9, altar + Vector3(0, 0.85, 0), Kit.BONE, 0.5, Vector3.ZERO, 0.3, 8, 0.0, Kit.ROCK)
	k.cyl(self, 0.46, 0.1, altar + Vector3(0, 1.35, 0), Kit.GOLD, 0.4, Vector3.ZERO, -1.0, 8)
	var relic := k.crystal(self, 0.32, 1.0, altar + Vector3(0, 2.1, 0), Vector3.ZERO, VIOLET)
	_moving(relic, "spin", 0.9)
	_moving(relic, "bob", 0.12)
	_moving(k.ring(self, 0.6, 0.03, altar + Vector3(0, 2.1, 0), Kit.GOLD, Vector3(0.4, 0, 0.2), 0.6), "spin", -1.3)
	var shaft := k.glow(self, altar + Vector3(0, 2.4, 0.1), 1.0, VIOLET, 0.16)
	shaft.scale = Vector3(1.9, 5.0, 1.0)
	k.glow(self, altar + Vector3(0, 2.1, 0.2), 2.6, VIOLET, 0.4)
	_flame(altar + Vector3(0, 2.4, 0.9), VIOLET, 4.0, 5.0, 3.0, 0.15)
	var dust := k.particles(self, altar + Vector3(0, 3.6, 0), Kit.CREAM, 0.035)
	dust.amount = 16
	dust.lifetime = 4.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(0.7, 0.1, 0.5)
	dust.direction = Vector3.DOWN
	dust.spread = 8.0
	dust.initial_velocity_min = 0.4
	dust.initial_velocity_max = 0.8
	dust.gravity = Vector3.ZERO
	# Stendardi strappati della compagnia, ai lati della reliquia.
	for banner: Array in [[-3.85, 1.9, 0.03], [-2.45, 1.3, -0.05]]:
		k.box(self, Vector3(0.44, banner[1], 0.04), Vector3(banner[0], 3.5 - banner[1] / 2.0, -2.38), Kit.FLESH_DARK, 0.5, Vector3(0, 0, banner[2]))
		k.ring(self, 0.13, 0.04, Vector3(banner[0], 3.1, -2.34), Kit.GOLD, Kit.Z_AXIS, 0.4)
	# Cassette di sicurezza a muro: qualcuna aperta, che brilla.
	for row in 4:
		for col in 3:
			var at := Vector3(-1.3 + col * 0.5, 1.9 + row * 0.5, -3.72)
			var open := (row * 3 + col) % 5 == 2
			k.box(self, Vector3(0.46, 0.44, 0.5 if open else 0.14), at + Vector3(0, 0, 0.2 if open else 0.0), Kit.STEEL_DARK, 0.5)
			k.box(self, Vector3(0.1, 0.1, 0.05), at + Vector3(0, 0, 0.47 if open else 0.1), Kit.GOLD, 0.2)
			if open:
				k.box(self, Vector3(0.36, 0.06, 0.4), at + Vector3(0, 0.22, 0.2), Kit.TEAL, 0.0, Vector3.ZERO, 1.0)
	# Cristalli cresciuti nelle crepe.
	for crystal: Array in [[4.5, -2.2, 1.5, 0.3, Kit.TEAL], [4.1, -1.7, 0.9, -0.3, Kit.TEAL], [3.7, -1.9, 0.6, 0.5, VIOLET],
			[-4.6, -1.0, 0.8, -0.4, Kit.TEAL], [0.0, -3.3, 0.7, 0.3, VIOLET], [4.4, 2.6, 1.0, 0.2, VIOLET], [3.8, 3.0, 0.6, -0.5, Kit.TEAL]]:
		k.crystal(self, 0.2 + crystal[2] * 0.1, crystal[2], Vector3(crystal[0], crystal[2] * 0.4, crystal[1]),
			Vector3(crystal[3] * 0.5, 0, crystal[3]), crystal[4])
	k.glow(self, Vector3(4.3, 0.8, -1.9), 3.0, Kit.TEAL, 0.25)
	k.light(self, Vector3(4.0, 1.2, -1.2), Kit.TEAL, 2.6, 4.5)
	# Casse della compagnia in primo piano.
	for crate: Array in [[-4.3, 0.0, 2.7, 1.0, 0.4], [-3.4, 0.0, 3.2, 0.7, -0.2], [-4.2, 1.0, 2.75, 0.6, 0.9]]:
		Models.crate(k, self, Vector3(crate[0], crate[1], crate[2]), crate[3], crate[4])
	# Forziere aperto in primo piano, con le monete.
	k.box(self, Vector3(1.1, 0.6, 0.7), Vector3(-0.2, 0.3, 3.0), Kit.WOOD_DARK, 0.5, Vector3(0, 0.3, 0))
	k.box(self, Vector3(1.16, 0.08, 0.76), Vector3(-0.2, 0.6, 3.0), Kit.GOLD, 0.4, Vector3(0, 0.3, 0))
	k.box(self, Vector3(1.1, 0.5, 0.08), Vector3(-0.3, 0.95, 2.65), Kit.WOOD_DARK, 0.5, Vector3(-0.3, 0.3, 0))
	for i in 9:
		k.cyl(self, 0.09, 0.04, Vector3(-0.2 + _rng.randf_range(-0.6, 0.6), 0.66 + _rng.randf_range(0.0, 0.06), 3.0 + _rng.randf_range(-0.3, 0.5)),
			Kit.YELLOW, 0.0, Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.4, 0.4)), -1.0, 8, 0.5)
	k.glow(self, Vector3(-0.2, 0.9, 3.1), 1.8, Kit.YELLOW, 0.25)
	k.light(self, Vector3(1.6, 3.0, 3.2), Kit.LAMP, 2.6, 8.0)


# --- Rimessa: un'officina in lamiera ------------------------------------------

func _build_garage() -> void:
	# Cemento con le strisce dipinte, macchie d'olio e una griglia di scolo.
	k.box(self, Vector3(30, 0.1, 30), Vector3(0, -0.05, 0), Kit.CONCRETE, 0.6, Vector3.ZERO, 0.0, Kit.NAVY)
	for stain: Array in [[-0.9, 2.4, 0.4], [3.6, 2.6, 0.3], [-3.6, 0.3, 0.5], [0.8, 3.0, 0.25]]:
		k.cyl(self, stain[2], 0.02, Vector3(stain[0], 0.01, stain[1]), Kit.IRON, 0.0, Vector3.ZERO, -1.0, 9)
	for z: float in [-1.35, 1.95]:
		for i in 16:
			k.box(self, Vector3(0.34, 0.02, 0.16), Vector3(-1.2 + i * 0.4, 0.012, z), Kit.YELLOW if i % 2 == 0 else Kit.NAVY, 0.5)
	k.box(self, Vector3(1.6, 0.02, 0.7), Vector3(-2.6, 0.01, 2.9), Kit.NAVY)
	for i in 7:
		k.box(self, Vector3(0.06, 0.04, 0.7), Vector3(-3.2 + i * 0.2, 0.03, 2.9), Kit.IRON, 0.4)
	# Parete di lamiera ondulata.
	k.box(self, Vector3(16, 7, 0.3), Vector3(0, 3.5, -4.1), Kit.IRON, 0.5)
	for i in 44:
		k.box(self, Vector3(0.17, 6.4, 0.14), Vector3(-6.2 + i * 0.29, 3.2, -3.9), Kit.STEEL_DARK if i % 2 == 0 else Kit.IRON, 0.6)
	# Saracinesca, con la cornice a strisce di pericolo e il lampeggiante sopra.
	var gate_x := 1.6
	for i in 12:
		k.box(self, Vector3(4.6, 0.2, 0.12), Vector3(gate_x, 0.14 + i * 0.24, -3.78), Kit.RUST if i % 2 == 0 else Kit.RUST_DARK, 0.6)
	for side: float in [-1.0, 1.0]:
		for i in 7:
			k.box(self, Vector3(0.36, 0.4, 0.2), Vector3(gate_x + side * 2.5, 0.2 + i * 0.4, -3.72), Kit.YELLOW if i % 2 == 0 else Kit.NAVY, 0.5)
	for i in 14:
		k.box(self, Vector3(0.4, 0.36, 0.2), Vector3(gate_x - 2.6 + i * 0.4, 3.0, -3.72), Kit.YELLOW if i % 2 == 0 else Kit.NAVY, 0.5)
	k.cyl(self, 0.2, 0.12, Vector3(gate_x, 3.26, -3.6), Kit.IRON, 0.3)
	k.cyl(self, 0.16, 0.26, Vector3(gate_x, 3.44, -3.6), Kit.CORAL, 0.0, Vector3.ZERO, -1.0, 8, 1.0)
	k.glow(self, Vector3(gate_x, 3.45, -3.5), 2.2, Kit.CORAL, 0.35)
	var beacon := k.light(self, Vector3(gate_x, 3.4, -2.6), Kit.CORAL, 3.5, 6.0)
	beacon.set_meta("home", Vector3(gate_x, 3.4, -2.8))
	_moving(beacon, "orbit", 2.6)
	# Pedana di servizio sotto il mezzo, con la rampa.
	k.box(self, Vector3(5.6, 0.2, 2.6), Vector3(1.6, 0.1, 0.3), Kit.IRON, 0.5)
	k.box(self, Vector3(5.6, 0.04, 0.16), Vector3(1.6, 0.21, 1.5), Kit.YELLOW, 0.5)
	k.box(self, Vector3(1.2, 0.06, 2.6), Vector3(-1.75, 0.08, 0.3), Kit.STEEL_DARK, 0.5, Vector3(0, 0, 0.17))
	# Paranco a cavalletto, col motore appeso.
	for x: float in [-1.1, 4.3]:
		k.box(self, Vector3(0.3, 4.4, 0.3), Vector3(x, 2.2, -1.5), Kit.YELLOW, 0.6)
		k.box(self, Vector3(0.7, 0.14, 0.7), Vector3(x, 0.07, -1.5), Kit.IRON, 0.4)
		k.box(self, Vector3(0.16, 1.3, 0.16), Vector3(x + (0.4 if x < 0.0 else -0.4), 3.9, -1.5), Kit.YELLOW, 0.6, Vector3(0, 0, 0.7 if x < 0.0 else -0.7))
	k.box(self, Vector3(5.9, 0.36, 0.36), Vector3(1.6, 4.5, -1.5), Kit.YELLOW, 0.6)
	k.box(self, Vector3(0.6, 0.34, 0.6), Vector3(2.9, 4.22, -1.5), Kit.IRON, 0.4)
	var load := k.group(self, Vector3(2.9, 3.2, -1.5))
	k.cyl(load, 0.035, 0.9, Vector3(0, 0.45, 0), Kit.STEEL, 0.3)
	k.ring(load, 0.16, 0.05, Vector3(0, -0.05, 0), Kit.STEEL, Kit.Z_AXIS)
	k.box(load, Vector3(0.9, 0.6, 0.6), Vector3(0, -0.55, 0), Kit.IRON, 0.5)
	for i in 3:
		k.cyl(load, 0.13, 0.3, Vector3(-0.28 + i * 0.28, -0.14, 0), Kit.STEEL, 0.4, Vector3.ZERO, -1.0, 6)
	k.cyl(load, 0.2, 0.14, Vector3(0.52, -0.55, 0), Kit.GOLD, 0.4, Kit.X_AXIS, -1.0, 8)
	k.cyl(load, 0.06, 0.7, Vector3(-0.2, -0.75, 0.32), Kit.CORAL, 0.3, Kit.X_AXIS, -1.0, 5)
	_moving(load, "sway", 0.05)
	# A sinistra: carrello degli attrezzi, ruote, bidoni, taniche.
	var chest := k.group(self, Vector3(-3.7, 0, -2.6), Vector3(0, 0.15, 0))
	k.box(chest, Vector3(1.5, 1.2, 0.8), Vector3(0, 0.75, 0), Kit.CORAL, 0.5)
	for i in 4:
		k.box(chest, Vector3(1.4, 0.03, 0.02), Vector3(0, 0.3 + i * 0.28, 0.41), Kit.NAVY)
		k.box(chest, Vector3(0.5, 0.05, 0.05), Vector3(0, 0.44 + i * 0.28, 0.42), Kit.STEEL, 0.2)
	for x: float in [-0.6, 0.6]:
		k.cyl(chest, 0.12, 0.1, Vector3(x, 0.1, 0.3), Kit.RUBBER, 0.0, Kit.Z_AXIS, -1.0, 8)
	k.box(chest, Vector3(0.5, 0.2, 0.3), Vector3(-0.3, 1.45, 0), Kit.YELLOW, 0.4, Vector3(0, 0.3, 0))
	_tyres(Vector3(-4.3, 0, -1.0), 4)
	_tyres(Vector3(-3.4, 0, -0.5), 2)
	Models.barrel(k, self, Vector3(-2.4, 0.0, -2.9), Kit.YELLOW)
	Models.barrel(k, self, Vector3(-1.8, 0.0, -3.2), Kit.TEAL)
	for can: Array in [[-2.6, -1.9, 0.3], [-2.2, -1.6, -0.5]]:
		k.box(self, Vector3(0.34, 0.5, 0.22), Vector3(can[0], 0.25, can[1]), Kit.CORAL, 0.5, Vector3(0, can[2], 0))
		k.cyl(self, 0.05, 0.1, Vector3(can[0] + 0.08, 0.54, can[1]), Kit.IRON, 0.0, Vector3.ZERO, -1.0, 6)
	_tool_board(Vector3(-3.5, 2.35, -3.75), 2.2, 1.3)
	k.ring(self, 0.46, 0.14, Vector3(-1.75, 2.3, -3.7), Kit.RUBBER, Kit.Z_AXIS)
	# Frecce al neon che si accendono una dopo l'altra, verso la saracinesca.
	for i in 3:
		var arrow := k.group(self, Vector3(-3.6 + i * 0.6, 3.45, -3.7))
		k.box(arrow, Vector3(0.1, 0.5, 0.06), Vector3(0, 0.15, 0), Kit.TEAL, 0.0, Vector3(0, 0, 0.8), 1.0)
		k.box(arrow, Vector3(0.1, 0.5, 0.06), Vector3(0, -0.15, 0), Kit.TEAL, 0.0, Vector3(0, 0, -0.8), 1.0)
		_moving(arrow, "blink", i)
	k.glow(self, Vector3(-3.0, 3.45, -3.5), 2.6, Kit.TEAL, 0.2)
	# A destra: bombole per saldare, tubi in rastrelliera, un banco di pezzi.
	for tank: Array in [[4.25, Kit.TEAL], [4.7, Kit.CORAL]]:
		k.cyl(self, 0.22, 1.7, Vector3(tank[0], 0.85, -3.0), tank[1], 0.5, Vector3.ZERO, -1.0, 8)
		k.ball(self, 0.22, Vector3(tank[0], 1.7, -3.0), tank[1], 0.5)
		k.cyl(self, 0.06, 0.2, Vector3(tank[0], 1.98, -3.0), Kit.GOLD, 0.3, Vector3.ZERO, -1.0, 6)
	k.box(self, Vector3(0.9, 0.06, 0.1), Vector3(4.48, 1.2, -2.76), Kit.STEEL, 0.3)
	_cable(Vector3(4.25, 2.0, -3.0), Vector3(4.5, 0.1, -1.9), 0.9, Kit.CORAL)
	for i in 4:
		k.cyl(self, 0.09, 3.2, Vector3(4.6, 0.15 + (i / 2) * 0.2, 2.2 + (i % 2) * 0.22), Kit.STEEL if i % 2 == 0 else Kit.YELLOW, 0.6, Kit.Z_AXIS, -1.0, 6)
	# Lampade industriali e cavi che pendono dal soffitto.
	_hanging_lamp(Vector3(-2.6, 5.6, -0.6), 2.2, Kit.CREAM, 4.5)
	_hanging_lamp(Vector3(4.2, 5.6, 0.6), 2.4, Kit.CREAM, 3.5)
	_cable(Vector3(-6.0, 5.2, -3.4), Vector3(-1.1, 4.6, -1.5), 0.9, Kit.CORAL)
	_cable(Vector3(4.3, 4.6, -1.5), Vector3(6.4, 5.0, -3.4), 0.6, Kit.RUBBER)
	_cable(Vector3(-6.0, 4.8, -3.6), Vector3(-0.6, 5.2, -3.6), 0.7, Kit.YELLOW, 0.02)
	# In primo piano: cono, cassetta aperta, una ruota a terra.
	for cone_x: float in [-4.1, -0.4]:
		k.cyl(self, 0.3, 0.06, Vector3(cone_x, 0.03, 3.0), Kit.CORAL, 0.3, Vector3.ZERO, -1.0, 4)
		k.cyl(self, 0.22, 0.7, Vector3(cone_x, 0.38, 3.0), Kit.CORAL, 0.3, Vector3.ZERO, 0.04, 8)
		k.cyl(self, 0.16, 0.14, Vector3(cone_x, 0.44, 3.0), Kit.CREAM, 0.2, Vector3.ZERO, 0.12, 8)
	k.box(self, Vector3(0.9, 0.3, 0.45), Vector3(2.6, 0.15, 3.1), Kit.CORAL, 0.5, Vector3(0, -0.4, 0))
	k.box(self, Vector3(0.9, 0.05, 0.45), Vector3(2.5, 0.5, 2.85), Kit.CORAL, 0.5, Vector3(-0.9, -0.4, 0))
	k.box(self, Vector3(0.6, 0.05, 0.08), Vector3(1.7, 0.03, 3.2), Kit.STEEL, 0.3, Vector3(0, 0.7, 0))
	k.light(self, Vector3(-2.2, 4.2, -3.0), Kit.TEAL, 2.0, 4.5)
	k.light(self, Vector3(3.0, 2.6, 3.4), Kit.SHIELD, 2.2, 8.0)


## Un lampo e un sobbalzo quando si sceglie qualcosa.
func cheer() -> void:
	_flash_power = 1.0
	_cheer = 1.0
	if not _character.is_empty():
		ModelsAtc.cheer(_character)


func _process(delta: float) -> void:
	time += delta
	_flash_power = maxf(0.0, _flash_power - delta * 1.6)
	_cheer = maxf(0.0, _cheer - delta * 1.8)
	if _flash != null:
		(_flash.material_override as ShaderMaterial).set_shader_parameter("strength", _flash_power * 0.5)
	_animate(delta)
	if not _character.is_empty():
		# L'esultanza è un'animazione dello scheletro (vedi celebrate): qui
		# il personaggio segue solo il tempo, e fa un saltello.
		ModelsAtc.pose(_character, 0.0, time)
		(_character["root"] as Node3D).position.y = sin(_cheer * PI) * 0.25
	if not _vehicle.is_empty():
		var body: Node3D = _vehicle["body"]
		body.position.y = sin(time * 11.0) * 0.008
		ModelsAtc.animate_vehicle(_vehicle, time, delta)

	var pitch := 0.42
	# Di fronte: ogni luogo è costruito come una scena di teatro, larga 9,6 e
	# con il fondale visibile fino a 3,8 d'altezza.
	var yaw := 0.0
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.size = 6.9
	var target := Vector3(0.0, 1.75, 0)
	camera.position = target + dir * 30.0
	camera.look_at(target)
	# Scatti di un pixel esatto, come negli scontri.
	var texel := camera.size / pixel_height
	var right := camera.basis.x
	var up := camera.basis.y
	var x := camera.position.dot(right) / texel
	var y := camera.position.dot(up) / texel
	camera.position -= right * (x - roundf(x)) * texel + up * (y - roundf(y)) * texel


## Muove gli oggetti di scena: ognuno dice come nei suoi "meta".
func _animate(delta: float) -> void:
	for entry: Array in _flickers:
		var light: OmniLight3D = entry[0]
		light.light_energy = float(entry[1]) * (1.0 + (sin(time * float(entry[2])) * 0.6 + sin(time * float(entry[2]) * 2.3 + 1.0) * 0.4)
			* float(entry[3]))
	for node in _floaters:
		if not node.has_meta("home"):
			node.set_meta("home", node.position)
		var home: Vector3 = node.get_meta("home")
		if node.has_meta("spin"):
			node.rotate_object_local(Vector3.UP, delta * float(node.get_meta("spin")))
		if node.has_meta("roll"):
			node.rotation.z = time * float(node.get_meta("roll"))
		if node.has_meta("bob"):
			node.position.y = home.y + sin(time * 1.6) * float(node.get_meta("bob"))
		if node.has_meta("sway"):
			node.rotation.z = sin(time * 0.9) * float(node.get_meta("sway"))
		if node.has_meta("pump"):
			node.scale.y = 1.0 - (0.5 + 0.5 * sin(time * 2.4)) * float(node.get_meta("pump"))
		if node.has_meta("breathe"):
			node.scale.y = 1.0 + sin(time * 1.3) * float(node.get_meta("breathe"))
		if node.has_meta("blink"):
			node.visible = int(time * 2.5) % 4 > int(node.get_meta("blink"))
		if node.has_meta("pulse"):
			node.scale = Vector3.ONE * (1.0 + sin(time * 1.1) * 0.01)
		if node.has_meta("orbit"):
			var a := time * float(node.get_meta("orbit"))
			node.position = home + Vector3(cos(a) * 1.6, 0, sin(a) * 0.9)
