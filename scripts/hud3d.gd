extends Node3D
## Lo strumento in basso a sinistra, fatto di pezzi veri: un tachimetro di
## lamiera sporca con la lancetta, dieci tacche che si accendono, e una staffa
## con tre lampadine per l'energia. Va dentro un SubViewport suo; l'immagine
## viene poi ritagliata e appoggiata sopra la scena (vedi hud_view.gd).
##
## È visto un po' dall'alto, così del quadrante si vede anche il fianco.

const Kit := preload("res://scripts/kit.gd")

## Pixel resi e unità di mondo inquadrate in altezza: 10 pixel per unità.
const SIZE := Vector2i(116, 76)
const UNITS := 7.6
## Fondo di un colore che nessun pezzo usa: viene tolto dopo.
const KEY := Color(1, 0, 1)
const TICKS := 10
const START := 225.0
const SWEEP := 270.0
const PITCH := 1.02

var k := Kit.new()
var camera: Camera3D
var time := 0.0
## Stato da mostrare, impostato da fuori.
var speed := 0.0
var limit := -1
var energy := 0
var energy_max := 3
var overspeed := false

var _needle: Node3D
var _ticks: Array = []     # per ogni tacca: [spenta, accesa, rossa spenta, rossa accesa]
var _bulbs: Array = []     # per ogni lampadina: [spenta, accesa]
var _bulb_light: OmniLight3D
var _alarm: OmniLight3D
var _limit_mark: Node3D
var _kick := 0.0
var _speed_seen := 0.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = UNITS
	camera.far = 80.0
	add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = KEY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a7a9a")
	env.ambient_light_energy = 1.0
	camera.environment = env
	var dir := Vector3(-0.18, sin(PITCH), cos(PITCH)).normalized()
	camera.position = Vector3(1.55, 0.3, -0.25) + dir * 30.0
	camera.look_at(Vector3(1.55, 0.3, -0.25))
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.1
	sun.light_color = Color("ffe2b8")
	sun.shadow_enabled = true
	add_child(sun)
	sun.look_at_from_position(Vector3(-6, 9, 5), Vector3.ZERO)
	_add_outline_pass()
	_build()


## Rettangolo a tutto schermo che disegna il contorno (vedi outline.gdshader),
## lo stesso dei modelli della scena.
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


## Dove cade sullo schermo dello strumento il centro del quadrante.
func face_center() -> Vector2:
	return camera.unproject_position(Vector3(0, 0.9, 0))


func _build() -> void:
	# Cassa: un barattolo di lamiera arrugginita, con la ghiera d'ottone.
	k.cyl(self, 2.75, 1.3, Vector3(0, 0, 0), Kit.RUST, 0.85, Vector3.ZERO, -1.0, 20, 0.0, Kit.RUST_DARK)
	k.cyl(self, 2.95, 0.22, Vector3(0, 0.62, 0), Kit.GOLD, 0.6, Vector3.ZERO, -1.0, 20)
	k.cyl(self, 2.45, 0.1, Vector3(0, 0.74, 0), Color("1c1826"), 0.3, Vector3.ZERO, -1.0, 20, 0.0, Kit.STEEL_DARK)
	# Viti sulla ghiera.
	for i in 4:
		var a := deg_to_rad(45.0 + i * 90.0)
		k.cyl(self, 0.16, 0.12, Vector3(cos(a) * 2.7, 0.76, -sin(a) * 2.7), Kit.IRON, 0.4, Vector3.ZERO, -1.0, 6)
	# Tacche: ogni tacca esiste in quattro copie, e se ne mostra una.
	for i in TICKS:
		var a := deg_to_rad(START - (i + 0.5) * SWEEP / TICKS)
		var at := Vector3(cos(a) * 1.95, 0.84, -sin(a) * 1.95)
		var rot := Vector3(0, a, 0)
		var size := Vector3(0.62, 0.1, 0.36)
		var set: Array = [
			k.box(self, size, at, Color("5c5568"), 0.3, rot),
			k.box(self, size, at, Kit.LAMP, 0.0, rot, 1.0),
			k.box(self, size, at, Color("7a2a30"), 0.2, rot),
			k.box(self, size, at, Kit.CORAL, 0.0, rot, 1.0),
		]
		_ticks.append(set)
	# Lancetta, su un perno al centro.
	_needle = k.group(self, Vector3(0, 0.92, 0))
	k.box(_needle, Vector3(2.3, 0.1, 0.16), Vector3(1.0, 0, 0), Kit.CREAM, 0.0, Vector3.ZERO, 0.6)
	k.cyl(self, 0.34, 0.24, Vector3(0, 0.92, 0), Kit.IRON, 0.5, Vector3.ZERO, -1.0, 8)
	# Segno del limite: una linguetta rossa avvitata alla ghiera.
	_limit_mark = k.group(self, Vector3(0, 0.8, 0))
	k.box(_limit_mark, Vector3(0.7, 0.14, 0.22), Vector3(2.9, 0, 0), Kit.CORAL, 0.2, Vector3.ZERO, 0.4)
	# Staffa dell'energia: una lamiera piegata con tre portalampada.
	k.box(self, Vector3(4.3, 0.4, 1.6), Vector3(4.6, -0.3, 1.25), Kit.STEEL_DARK, 0.75, Vector3.ZERO, 0.0, Kit.RUST)
	k.box(self, Vector3(0.6, 0.4, 1.0), Vector3(2.7, -0.3, 1.35), Kit.STEEL_DARK, 0.75, Vector3.ZERO, 0.0, Kit.RUST)
	for x: float in [2.85, 6.4]:
		k.cyl(self, 0.14, 0.12, Vector3(x, -0.06, 0.7), Kit.CREAM, 0.3, Vector3.ZERO, -1.0, 6)
	for i in 3:
		var x := 3.4 + i * 1.2
		k.cyl(self, 0.42, 0.3, Vector3(x, 0.0, 1.25), Kit.RUST_DARK, 0.6, Vector3.ZERO, -1.0, 8)
		_bulbs.append([
			k.ball(self, 0.4, Vector3(x, 0.42, 1.25), Color("6a6478"), 0.3),
			k.ball(self, 0.4, Vector3(x, 0.42, 1.25), Kit.LAMP, 0.0, 1.0),
		])
	# Un cavo che esce dalla cassa e si infila sotto la staffa.
	k.tube(self, PackedVector3Array([Vector3(1.9, 0.1, 1.9), Vector3(2.4, -0.2, 2.5), Vector3(3.6, -0.3, 2.2), Vector3(4.2, -0.3, 1.9)]),
		0.11, Vector3.ZERO, Kit.RUBBER)
	_bulb_light = k.light(self, Vector3(4.6, 1.4, 1.6), Kit.LAMP, 0.0, 5.0)
	_alarm = k.light(self, Vector3(0, 2.4, 0.6), Kit.CORAL, 0.0, 7.0)


func _process(delta: float) -> void:
	time += delta
	if absf(speed - _speed_seen) > 0.6:
		_kick = 1.0
		_speed_seen = speed
	_kick = maxf(0.0, _kick - delta * 4.0)
	var shown := int(roundf(clampf(speed, 0.0, TICKS)))
	for i in TICKS:
		var beyond := limit >= 0 and i >= limit
		var pick := (3 if i < shown else 2) if beyond else (1 if i < shown else 0)
		for v in 4:
			_ticks[i][v].visible = v == pick
	# La lancetta trema sempre un po', e di più quando la velocità cambia.
	var wobble := sin(time * 31.0) * (0.5 + _kick * 5.0 + (2.5 if overspeed else 0.0))
	_needle.rotation.y = deg_to_rad(START - clampf(speed, 0.0, TICKS) * SWEEP / TICKS + wobble)
	_limit_mark.visible = limit >= 0
	if limit >= 0:
		_limit_mark.rotation.y = deg_to_rad(START - limit * SWEEP / TICKS)
	for i in _bulbs.size():
		var on := i < energy
		# Una lampadina accesa ogni tanto sfarfalla.
		var flick := on and fmod(time * 9.0 + i * 3.7, 23.0) < 0.5
		_bulbs[i][0].visible = not on or flick
		_bulbs[i][1].visible = on and not flick
	_bulb_light.light_energy = energy * 1.3
	_alarm.light_energy = (2.5 + 2.0 * sin(time * 11.0)) if overspeed else 0.0
