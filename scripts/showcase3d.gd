extends Node3D
## Vetrina 3D per il menu di scelta: un personaggio o un mezzo su una pedana,
## con la stessa resa degli scontri. Va messa dentro un SubViewport suo.

const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")
const ModelsAtc := preload("res://scripts/models_atc.gd")
const Roster := preload("res://scripts/roster.gd")

## Altezza inquadrata per ciascun personaggio: sono di taglie molto diverse.
const CHARACTER_FRAMING := {"junkiddo": 2.7, "junking": 3.9}

var k := Kit.new()
var camera: Camera3D
var time := 0.0
var unit_id := ""
## Altezza dell'immagine in pixel: la telecamera si sposta a pixel interi.
var pixel_height := 140.0

## Rotazione data dal giocatore trascinando il modello.
var user_yaw := 0.0
var _idle := 10.0

var _turntable: Node3D
var _model: Dictionary = {}
var _drop := 0.0
var _is_vehicle := false


func _ready() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 120.0
	add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("161b46")
	camera.environment = env
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	sun.look_at_from_position(Vector3(-5.5, 10, 7), Vector3.ZERO)
	_add_outline_pass()
	_build_set()
	_turntable = k.group(self)
	if unit_id != "":
		var wanted := unit_id
		unit_id = ""
		show_unit(wanted)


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


## La discarica: pedana, mucchi di rottami sullo sfondo, due luci colorate.
func _build_set() -> void:
	k.lathe(self, [Vector2(2.3, -0.3), Vector2(2.3, -0.06), Vector2(2.1, 0.0), Vector2(0.0, 0.0)], Vector3.ZERO, Kit.CONCRETE, 0.6,
		Vector3.ZERO, 16, 0.0, Kit.ROCK)
	for i in 16:
		var a := i * TAU / 16.0
		k.box(self, Vector3(0.36, 0.05, 0.2), Vector3(cos(a) * 2.2, -0.03, sin(a) * 2.2), Kit.YELLOW if i % 2 == 0 else Kit.NAVY, 0.5,
			Vector3(0, -a + PI / 2.0, 0))
	k.box(self, Vector3(30, 0.1, 30), Vector3(0, -0.36, 0), Kit.FLOOR, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	Models.barrel(k, self, Vector3(-3.4, -0.3, -2.6), Kit.CORAL)
	Models.barrel(k, self, Vector3(-4.2, -0.3, -1.6), Kit.YELLOW, true)
	Models.crate(k, self, Vector3(3.0, -0.3, -3.4), 0.9, 0.4)
	Models.crate(k, self, Vector3(3.4, 0.6, -3.5), 0.6, 0.9)
	Models.rubble(k, self, Vector3(-2.0, -0.3, -4.2), rng, 9, 1.8, Kit.CONCRETE)
	Models.rubble(k, self, Vector3(4.4, -0.3, -1.6), rng, 7, 1.4)
	for c: Array in [[-4.6, 1.4, -3.6, 0.3], [4.2, 1.0, -4.4, -0.4], [-3.6, 0.7, -4.6, 0.5]]:
		k.crystal(self, 0.3, c[1] * 1.6, Vector3(c[0], c[1] * 0.6 - 0.3, c[2]), Vector3(c[3] * 0.5, 0, c[3]))
	k.light(self, Vector3(-3.0, 2.2, 2.6), Kit.LAMP, 5.0, 9.0)
	k.light(self, Vector3(3.4, 2.6, -2.4), Kit.TEAL, 6.0, 9.0)
	k.glow(self, Vector3(0, 1.4, -3.0), 9.0, Kit.TEAL, 0.12)


func show_unit(id: String) -> void:
	if id == unit_id:
		return
	unit_id = id
	if _turntable == null:
		return  # non ancora nella scena: lo si costruisce in _ready
	for child in _turntable.get_children():
		child.queue_free()
	_is_vehicle = Roster.is_vehicle(id)
	if _is_vehicle:
		# Uno spezzone di binario sotto il mezzo.
		for z: float in [-0.5, 0.5]:
			k.box(_turntable, Vector3(3.6, 0.12, 0.08), Vector3(0, 0.16, z), Kit.STEEL_DARK, 0.6)
		for i in 7:
			k.box(_turntable, Vector3(0.22, 0.1, 1.5), Vector3(-1.5 + i * 0.5, 0.05, 0), Kit.WOOD, 0.4, Vector3.ZERO, 0.0, Kit.WOOD_DARK)
		_model = ModelsAtc.vehicle(k, _turntable, id)
	else:
		_model = ModelsAtc.character(k, _turntable, id)
	k.make_unique(_model["root"])
	_drop = 1.0
	user_yaw = 0.0
	_idle = 10.0


## Il giocatore trascina: il modello gira con lui e smette di dondolare.
func drag(amount: float) -> void:
	user_yaw += amount
	_idle = 0.0


func _process(delta: float) -> void:
	time += delta
	_drop = maxf(0.0, _drop - delta * 3.0)
	if _turntable == null or _model.is_empty():
		return
	# Gira piano avanti e indietro; se il giocatore lo trascina resta dove
	# l'ha messo, e riprende a dondolare dopo un po'.
	_idle += delta
	var auto := smoothstep(2.0, 4.0, _idle)
	_turntable.rotation.y = (-0.55 if _is_vehicle else -1.5) + user_yaw + sin(time * 0.6) * 0.35 * auto
	var root: Node3D = _model["root"]
	root.position.y = _drop * _drop * 1.2
	if _is_vehicle:
		for wheel: Node3D in _model["wheels"]:
			wheel.rotate_object_local(Vector3.UP, -delta * 2.0)
		# Ogni tanto prova un colpo e poi si mette in guardia, così si vede
		# come si muove.
		var turn := fmod(time, 9.0)
		var blow := 0.0
		if turn > 5.0 and turn < 5.5:
			blow = sin((turn - 5.0) / 0.5 * PI) * 1.9
		ModelsAtc.drive(_model, {"time": time, "delta": delta, "bob": 0.7, "swing": blow,
			"guard": smoothstep(6.4, 6.8, turn) * (1.0 - smoothstep(8.0, 8.4, turn))})
	else:
		# Ogni tanto prova un colpo, così si vede come si muove.
		var beat := fmod(time, 7.0)
		var swing := 0.0
		if beat > 5.0 and beat < 5.5:
			swing = sin((beat - 5.0) / 0.5 * PI) * 1.9
		elif beat >= 5.5 and beat < 5.8:
			swing = -sin((beat - 5.5) / 0.3 * PI) * 0.5
		ModelsAtc.pose(_model, swing, time)

	var pitch := 0.42
	var yaw := -0.3
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.size = 4.1 if _is_vehicle else float(CHARACTER_FRAMING.get(unit_id, 3.0))
	# Il soggetto sta nella parte alta: in basso c'è la targa col nome.
	var target := Vector3(0, 0.8 if _is_vehicle else camera.size * 0.3, 0)
	camera.position = target + dir * 30.0
	camera.look_at(target)
	# Scatti di un pixel esatto, come negli scontri.
	var texel := camera.size / pixel_height
	var right := camera.basis.x
	var up := camera.basis.y
	var x := camera.position.dot(right) / texel
	var y := camera.position.dot(up) / texel
	camera.position -= right * (x - roundf(x)) * texel + up * (y - roundf(y)) * texel
