extends Node3D
## Lo strumento in basso a sinistra, fatto di pezzi veri: un tachimetro di
## lamiera sporca con la lancetta, dieci tacche che si accendono, e una staffa
## con tre lampadine per l'energia. Va dentro un SubViewport suo; l'immagine
## viene poi ritagliata e appoggiata sopra la scena (vedi hud_view.gd).
##
## È un elemento dell'interfaccia, non della scena: per questo è girato verso
## chi guarda, quasi di fronte, e ripreso con una prospettiva sua (la scena
## invece è vista dall'alto e senza prospettiva). Il quadrante resta tondo, e
## la profondità si legge dai fianchi che convergono.

const Kit := preload("res://scripts/kit.gd")

## Pixel resi e unità di mondo inquadrate in altezza: 10 pixel per unità.
const SIZE := Vector2i(96, 100)
const FOV := 26.0
const DISTANCE := 24.0
## Fondo di un colore che nessun pezzo usa: viene tolto dopo.
const KEY := Color(1, 0, 1)
const TICKS := 10
const START := 225.0
const SWEEP := 270.0
## Altezza del quadrante sopra la base.
const FACE_Y := 2.3

## Da dove lo si guarda e che punto si inquadra: chi estende questo
## oggetto (vedi hud3d_board.gd) li cambia prima di entrare in scena.
## Regola: ogni oggetto dell'interfaccia è rivolto verso il centro dello
## schermo, cioè verso chi gioca. Questo sta in basso a sinistra, quindi lo
## si guarda da sinistra e da sotto: la sua faccia pende a destra e in alto.
var view_dir := Vector3(-0.5, 1.0, 0.36)
var view_target := Vector3(0.0, 1.0, 1.25)
var view_distance := DISTANCE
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
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = FOV
	camera.far = 80.0
	add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = KEY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a7a9a")
	env.ambient_light_energy = 1.0
	camera.environment = env
	# Quasi a piombo sull'oggetto, ma spostata di lato e un po' in basso:
	# l'oggetto appare inclinato, e se ne vedono i fianchi.
	camera.position = view_target + view_dir.normalized() * view_distance
	camera.look_at(view_target, Vector3(0, 0, -1))
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.35
	sun.light_color = Color("ffe2b8")
	sun.shadow_enabled = true
	add_child(sun)
	sun.look_at_from_position(Vector3(-5, 9, -3), Vector3.ZERO)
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
	return camera.unproject_position(Vector3(0, FACE_Y, 0))


func _build() -> void:
	# Base: un blocco di lamiera che regge tutto. Il tachimetro ci sta sopra,
	# le lampadine dell'energia sono avvitate sul davanti: è un pezzo solo.
	k.extrude(self, Kit.rrect(6.6, 7.4, 0.7), 1.2, Vector3(0, -1.2, 1.0), Kit.STEEL_DARK, 0.8)
	k.extrude(self, Kit.rrect(6.0, 6.8, 0.6), 0.16, Vector3(0, 0.0, 1.0), Kit.IRON, 0.6)
	for corner: Vector2 in [Vector2(-2.7, -2.1), Vector2(2.7, -2.1), Vector2(-2.7, 4.1), Vector2(2.7, 4.1)]:
		k.cyl(self, 0.2, 0.16, Vector3(corner.x, 0.2, corner.y), Kit.CREAM, 0.5, Vector3.ZERO, -1.0, 6)
	# Cassa: un barattolo alto di lamiera arrugginita. La ghiera d'ottone
	# sporge sopra il quadrante, che resta incassato e in ombra.
	k.cyl(self, 2.7, FACE_Y, Vector3(0, FACE_Y / 2.0, 0), Kit.RUST, 0.9, Vector3.ZERO, -1.0, 20, 0.0, Kit.RUST_DARK)
	k.cyl(self, 2.95, 0.3, Vector3(0, 0.3, 0), Kit.RUST_DARK, 0.7, Vector3.ZERO, -1.0, 20)
	k.ring(self, 2.95, 0.5, Vector3(0, FACE_Y + 0.2, 0), Kit.GOLD, Vector3.ZERO, 0.0, 0.6)
	k.cyl(self, 2.5, 0.1, Vector3(0, FACE_Y, 0), Color("1c1826"), 0.3, Vector3.ZERO, -1.0, 20, 0.0, Kit.STEEL_DARK)
	# Viti sulla ghiera.
	for i in 4:
		var a := deg_to_rad(45.0 + i * 90.0)
		k.cyl(self, 0.17, 0.14, Vector3(cos(a) * 2.72, FACE_Y + 0.46, -sin(a) * 2.72), Kit.IRON, 0.4, Vector3.ZERO, -1.0, 6)
	# Tacche: ogni tacca esiste in quattro copie, e se ne mostra una.
	for i in TICKS:
		var a := deg_to_rad(START - (i + 0.5) * SWEEP / TICKS)
		var at := Vector3(cos(a) * 1.85, FACE_Y + 0.12, -sin(a) * 1.85)
		var rot := Vector3(0, a, 0)
		var size := Vector3(0.62, 0.14, 0.36)
		var set: Array = [
			k.box(self, size, at, Color("5c5568"), 0.3, rot),
			k.box(self, size, at, Kit.LAMP, 0.0, rot, 1.0),
			k.box(self, size, at, Color("7a2a30"), 0.2, rot),
			k.box(self, size, at, Kit.CORAL, 0.0, rot, 1.0),
		]
		_ticks.append(set)
	# Lancetta, su un perno al centro.
	_needle = k.group(self, Vector3(0, FACE_Y + 0.26, 0))
	k.box(_needle, Vector3(2.2, 0.12, 0.18), Vector3(1.0, 0, 0), Kit.CREAM, 0.0, Vector3.ZERO, 0.6)
	k.cyl(self, 0.36, 0.34, Vector3(0, FACE_Y + 0.2, 0), Kit.IRON, 0.5, Vector3.ZERO, -1.0, 8)
	# Segno del limite: una linguetta rossa che sporge dalla ghiera.
	_limit_mark = k.group(self, Vector3(0, FACE_Y + 0.42, 0))
	k.box(_limit_mark, Vector3(0.9, 0.2, 0.26), Vector3(2.95, 0, 0), Kit.CORAL, 0.2, Vector3.ZERO, 0.4)
	# Energia: tre lampadine grosse nei loro portalampada, sul davanti della
	# base, ognuna col suo cavo che entra nella cassa.
	for i in 3:
		var x := -1.7 + i * 1.7
		k.cyl(self, 0.62, 0.5, Vector3(x, 0.4, 3.5), Kit.RUST_DARK, 0.6, Vector3.ZERO, -1.0, 8)
		k.cyl(self, 0.5, 0.16, Vector3(x, 0.7, 3.5), Kit.GOLD, 0.5, Vector3.ZERO, -1.0, 8)
		_bulbs.append([
			k.ball(self, 0.56, Vector3(x, 1.2, 3.5), Color("6a6478"), 0.3, 0.0, 1.3),
			k.ball(self, 0.56, Vector3(x, 1.2, 3.5), Kit.LAMP, 0.0, 1.0, 1.3),
		])
		k.tube(self, PackedVector3Array([Vector3(x, 0.3, 3.0), Vector3(x * 0.8, 0.25, 2.7), Vector3(x * 0.6, 0.5, 2.5)]),
			0.11, Vector3.ZERO, Kit.RUBBER)
	_bulb_light = k.light(self, Vector3(0, 2.2, 4.4), Kit.LAMP, 0.0, 6.0)
	_alarm = k.light(self, Vector3(0, FACE_Y + 2.0, 0.8), Kit.CORAL, 0.0, 8.0)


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
