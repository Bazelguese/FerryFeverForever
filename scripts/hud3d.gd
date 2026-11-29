extends Node3D
## Il cruscotto: l'interno del mezzo, in basso sullo schermo. È un pezzo
## solo, fatto di lamiera sporca, e ci sono montati sopra tutti gli strumenti:
##   - ala sinistra: tachimetro, schermo del limite, lampadine dell'energia;
##   - ala destra: i tre mucchi di carte coi loro contatori, e il tasto di
##     fine turno;
##   - al centro una mensola bassa, sopra cui stanno le carte in mano.
## Le due ali sono piegate verso il centro, cioè verso chi gioca. Anche le
## scritte sono oggetti della scena, appoggiati sulle superfici: seguono la
## stessa prospettiva di tutto il resto.
##
## Va dentro un SubViewport suo; l'immagine viene poi ritagliata e messa in
## fondo allo schermo (vedi hud_view.gd).

const Kit := preload("res://scripts/kit.gd")

## Pixel resi: tutta la larghezza dello schermo.
const SIZE := Vector2i(480, 96)
const FOV := 14.0
const DISTANCE := 40.0
## Fondo di un colore che nessun pezzo usa: viene tolto dopo.
const KEY := Color(1, 0, 1)
## Pixel per unità di mondo, sul piano del cruscotto al centro dell'immagine.
const PX := 9.77
## Le scritte sono disegnate più fitte di così e poi rimpicciolite: anche
## schiacciate dalla prospettiva non perdono pezzi.
const TEXT_DETAIL := 4
const MONO_FONT := "res://fonts/DepartureMono-Regular.otf"
const SMALL_FONT := "res://fonts/Micro5.ttf"
## Gli schermi sono a cristalli liquidi, come quelli dei vecchi cruscotti:
## fondo verde-grigio appena illuminato, cifre scure, e l'ombra dei segmenti
## spenti dietro.
const LCD_BG := Color("a3b08c")
const LCD_INK := Color("1a2416")
const LCD_GHOST := Color("8f9c7a")
const TICKS := 10
const START := 225.0
const SWEEP := 270.0
## Le due ali, ai lati delle carte in mano: non devono finirci sotto.
const WING_X := 17.4
## Quanto le ali sono piegate verso il centro, cioè verso chi gioca.
const WING_LEAN := 0.3
const WING := Vector2(12.4, 8.4)
const FACE_Y := 1.7
const GAUGE := Vector3(-3.0, 0, -1.25)
## Il resto dell'ala sinistra sta in colonna a destra del tachimetro.
const SIDE_X := 1.5
## L'ala destra tiene libero il lato verso le carte.
const RIGHT_X := 1.15
const STACK_X := [-2.0, 1.15, 4.3]
const STACK_Z := -1.7
const KEY_Z := 3.0
const KEY_SIZE := Vector3(8.8, 0.7, 1.7)

var k := Kit.new()
var camera: Camera3D
var time := 0.0

# --- Stato da mostrare, impostato da fuori ------------------------------------
var running := true
var speed := 0.0
var speed_text := "00"
var limit := -1
var overspeed := 0
var energy := 0
var counts := [0, 0, 0]
var pile_hover := -1
var key_hover := false
var key_down := false
var key_off := false
## Dove stanno le carte in mano (x al centro, in pixel dello schermo) e
## quale ha il puntatore sopra: sotto ognuna si accende una spia.
var card_slots: Array = []
var card_hover := -1
## Vero per la copia che disegna solo i pezzi davanti alle carte (bordo del
## ripiano e pinze): la sua immagine va sopra la mano.
var front_only := false

var _left: Node3D
var _right: Node3D
var _needle: Node3D
var _ticks: Array = []
var _bulbs: Array = []
var _limit_mark: Node3D
var _digits: Label3D
var _lcd: Label3D
var _stacks: Array = []
var _counters: Array = []
var _key: Node3D
var _key_caps: Array = []
var _key_label: Label3D
var _alarm: OmniLight3D
## Quanto le scritte vanno allungate per compensare l'inclinazione: dipende
## da quanto di sbieco si guarda la superficie su cui stanno.
var label_stretch := 1.085
var _kick := 0.0
var _camera_home := Vector3.ZERO
var _jolt := 0.0
var _pile_kick := [0.0, 0.0, 0.0]
var _pile_seen := [-1, -1, -1]
var _bulb_kick := [0.0, 0.0, 0.0]
var _energy_seen := -1
var _lcd_seen := ""
var _lcd_blank := 0.0
var _slot_lamps: Array = []
var _front: Node3D
var _clips: Array = []
var _clip_open: Array = []
var _slots_seen := 0
var _clip_kick := 0.0
var _key_glow: OmniLight3D
var _counter_blink := [0.0, 0.0, 0.0]
var _speed_seen := 0.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = FOV
	camera.far = 90.0
	add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = KEY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a7a9a")
	env.ambient_light_energy = 1.0
	camera.environment = env
	_place_camera()
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.3
	sun.light_color = Color("ffe2b8")
	sun.shadow_enabled = true
	add_child(sun)
	sun.look_at_from_position(Vector3(-4, 9, -4), Vector3.ZERO)
	_add_outline_pass()
	_build()


## Dove sta chi guarda. Chi estende questo script (vedi hud3d_top.gd) lo
## cambia insieme a _build e _animate.
func _place_camera() -> void:
	# Un punto di vista solo, al centro: quello di chi siede al posto di
	# guida. Le ali sono piegate verso di lui, e le scritte con loro.
	var target := Vector3(0, 0.6, 0.55)
	camera.position = target + Vector3(0, 1.0, 0.42).normalized() * DISTANCE
	camera.look_at(target, Vector3(0, 0, -1))
	_camera_home = camera.position


## Vibrazione a pixel interi, così le scritte restano nitide.
func _shake_camera(shake: float) -> void:
	camera.position = _camera_home + Vector3(
			roundf(sin(time * 47.0) * shake * 0.7) / PX,
			0.0,
			roundf(sin(time * 61.0 + 1.3) * shake) / (PX * 0.922))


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


static var _fonts := {}


static func _font(path: String) -> FontFile:
	if not _fonts.has(path):
		var font: FontFile = load(path).duplicate()
		font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		font.hinting = TextServer.HINTING_NONE
		font.generate_mipmaps = false
		_fonts[path] = font
	return _fonts[path]


## Una scritta appoggiata su una superficie: sta nella scena, quindi si
## inclina e si accorcia come la superficie su cui è.
func _label(parent: Node3D, at: Vector3, text: String, color: Color, size: int = 11,
		path: String = MONO_FONT, bright: bool = false) -> Label3D:
	var label := Label3D.new()
	label.font = _font(path)
	label.font_size = size * TEXT_DETAIL
	label.pixel_size = 1.0 / PX / TEXT_DETAIL
	label.text = text
	label.modulate = color
	label.outline_size = 0
	label.shaded = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	# Le scritte si disegnano dopo il passaggio dei contorni: quello scurisce
	# i pixel dove cambia la tinta, e una scritta chiara ne uscirebbe spenta.
	# Vale per le scritte chiare; quelle scure restano com'erano.
	if bright:
		label.alpha_cut = Label3D.ALPHA_CUT_DISABLED
		label.render_priority = 10
	else:
		label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.position = at
	label.rotation = Vector3(-PI / 2.0, 0, 0)
	# Un po' più alta: così, schiacciata dall'inclinazione, torna alta giusta
	# e nessuna riga di pixel sparisce.
	label.scale = Vector3(1.0, label_stretch, 1.0)
	parent.add_child(label)
	return label


## Una targhetta avvitata, col nome di quello che ha accanto.
func _tag(parent: Node3D, at: Vector3, width: float, text: String) -> void:
	k.box(parent, Vector3(width, 0.1, 1.3), at + Vector3(0, 0.05, 0), Color("0e0c14"), 0.0)
	_label(parent, at + Vector3(0, 0.12, 0.0), text, Color("ffd35a"), 14, SMALL_FONT, true)


func _build() -> void:
	# Il tratto al centro, più basso: ci passano davanti le carte in mano.
	# Tiene unite le due ali.
	# Il ripiano al centro: unisce le due ali, e ci appoggiano le carte.
	var tray := Vector3(0, -2.2, 1.6)
	k.box(self, Vector3(23.6, 1.0, 8.4), tray, Kit.STEEL_DARK, 0.8)
	k.box(self, Vector3(22.6, 0.12, 7.0), tray + Vector3(0, 0.52, 0.3), Color("14111c"), 0.3)
	k.box(self, Vector3(23.6, 1.0, 1.2), tray + Vector3(0, 0.0, -4.4), Kit.STEEL_DARK, 0.8)
	k.box(self, Vector3(23.6, 0.7, 0.6), tray + Vector3(0, 0.75, -4.5), Kit.RUST, 0.8)
	for i in 9:
		k.cyl(self, 0.16, 0.14, tray + Vector3(-10.0 + i * 2.5, 1.14, -4.5), Kit.CREAM, 0.5, Vector3.ZERO, -1.0, 6)
	# Il bordo davanti e le pinze che tengono le carte: stanno in un gruppo
	# a parte, che viene ridisegnato sopra la mano (vedi hud_view.gd).
	_front = k.group(self, tray)
	k.box(_front, Vector3(23.6, 1.1, 2.4), Vector3(0, 0.25, 4.0), Kit.RUST, 0.8)
	k.box(_front, Vector3(23.6, 0.2, 0.3), Vector3(0, 0.86, 2.95), Kit.GOLD, 0.6)
	for i in 12:
		_slot_lamps.append([
			k.box(_front, Vector3(1.0, 0.16, 0.4), Vector3(0, 0.84, 3.6), Kit.LAMP, 0.0, Vector3.ZERO, 1.0),
			k.box(_front, Vector3(1.4, 0.2, 0.5), Vector3(0, 0.86, 3.6), Kit.CREAM, 0.0, Vector3.ZERO, 1.0),
			k.box(self, Vector3(1.2, 0.14, 0.3), tray + Vector3(0, 1.14, -4.5), Kit.LAMP, 0.0, Vector3.ZERO, 1.0),
		])
		# La pinza: due ganasce che salgono sopra il fondo della carta.
		var clip := k.group(_front, Vector3(0, 0.8, 3.1))
		for side: float in [-1.0, 1.0]:
			k.box(clip, Vector3(0.7, 0.5, 0.7), Vector3(side * 1.7, 0.25, -0.2), Kit.STEEL, 0.5)
			k.box(clip, Vector3(0.9, 0.6, 0.35), Vector3(side * 1.7, 0.3, -0.6), Kit.GOLD, 0.4)
		_clips.append(clip)
		_clip_open.append(0.0)
	# Le guide in cui si infilano le carte.
	for i in 10:
		k.box(self, Vector3(0.14, 0.1, 6.4), tray + Vector3(-10.35 + i * 2.3, 0.6, 0.4), Kit.IRON, 0.5)
	_left = k.group(self, Vector3(-WING_X, 0, 0.9), Vector3(0, 0, -WING_LEAN))
	_right = k.group(self, Vector3(WING_X, 0, 0.9), Vector3(0, 0, WING_LEAN))
	for wing: Node3D in [_left, _right]:
		k.extrude(wing, Kit.rrect(WING.x, WING.y, 0.8), 1.3, Vector3(0, -0.65, 0), Kit.STEEL_DARK, 0.8)
		k.extrude(wing, Kit.rrect(WING.x - 0.6, WING.y - 0.6, 0.6), 0.14, Vector3(0, 0.07, 0), Kit.IRON, 0.6)
		# La palpebra in fondo, come sopra gli strumenti di un'auto.
		k.box(wing, Vector3(WING.x - 1.2, 0.7, 0.4), Vector3(0, 0.35, -WING.y / 2.0 + 0.2), Kit.RUST, 0.8)
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1)]:
			k.cyl(wing, 0.2, 0.16, Vector3(corner.x * (WING.x / 2.0 - 0.6), 0.2, corner.y * (WING.y / 2.0 - 0.6)),
					Kit.CREAM, 0.5, Vector3.ZERO, -1.0, 6)
	_build_left()
	_build_right()
	_alarm = k.light(_left, GAUGE + Vector3(0, FACE_Y + 2.4, 0.6), Kit.CORAL, 0.0, 9.0)
	# La copia che fa da strato davanti tiene solo bordo e pinze.
	if front_only:
		for child in get_children():
			if child is Node3D and child != _front and child != camera and not child is Light3D:
				child.visible = false


func _build_left() -> void:
	var c := GAUGE
	# Tachimetro: barattolo di lamiera, ghiera d'ottone, quadrante incassato.
	k.cyl(_left, 2.7, FACE_Y, c + Vector3(0, FACE_Y / 2.0, 0), Kit.RUST, 0.9, Vector3.ZERO, -1.0, 20, 0.0, Kit.RUST_DARK)
	k.ring(_left, 2.95, 0.5, c + Vector3(0, FACE_Y + 0.15, 0), Kit.GOLD, Vector3.ZERO, 0.0, 0.6)
	k.cyl(_left, 2.5, 0.1, c + Vector3(0, FACE_Y, 0), Color("1c1826"), 0.3, Vector3.ZERO, -1.0, 20, 0.0, Kit.STEEL_DARK)
	for i in TICKS:
		var a := deg_to_rad(START - (i + 0.5) * SWEEP / TICKS)
		var at := c + Vector3(cos(a) * 1.95, FACE_Y + 0.12, -sin(a) * 1.95)
		var rot := Vector3(0, a, 0)
		var size := Vector3(0.55, 0.14, 0.32)
		_ticks.append([
			k.box(_left, size, at, Color("5c5568"), 0.3, rot),
			k.box(_left, size, at, Kit.LAMP, 0.0, rot, 1.0),
			k.box(_left, size, at, Color("7a2a30"), 0.2, rot),
			k.box(_left, size, at, Kit.CORAL, 0.0, rot, 1.0),
		])
	_needle = k.group(_left, c + Vector3(0, FACE_Y + 0.2, 0))
	k.box(_needle, Vector3(0.8, 0.1, 0.16), Vector3(2.0, 0, 0), Kit.CREAM, 0.0, Vector3.ZERO, 0.6)
	_limit_mark = k.group(_left, c + Vector3(0, FACE_Y + 0.36, 0))
	k.box(_limit_mark, Vector3(0.9, 0.2, 0.26), Vector3(2.95, 0, 0), Kit.CORAL, 0.2, Vector3.ZERO, 0.4)
	# Le cifre della velocità, sul quadrante.
	k.box(_left, Vector3(3.3, 0.1, 1.95), c + Vector3(0, FACE_Y + 0.05, 0.1), Color("0e0c14"), 0.0)
	k.box(_left, Vector3(3.0, 0.1, 1.7), c + Vector3(0, FACE_Y + 0.07, 0.1), LCD_BG, 0.0, Vector3.ZERO, 0.3)
	_label(_left, c + Vector3(0.05, FACE_Y + 0.13, 0.15), "88", LCD_GHOST, 22)
	_digits = _label(_left, c + Vector3(0.05, FACE_Y + 0.14, 0.15), "00", LCD_INK, 22)
	# Energia: tre lampadine in colonna, di fianco al tachimetro.
	for i in 3:
		var at := Vector3(SIDE_X, 0, -3.0 + i * 1.5)
		k.cyl(_left, 0.62, 0.4, at + Vector3(0, 0.3, 0), Kit.RUST_DARK, 0.6, Vector3.ZERO, -1.0, 8)
		_bulbs.append([
			k.ball(_left, 0.52, at + Vector3(0, 0.8, 0), Color("6a6478"), 0.3, 0.0, 1.0),
			k.ball(_left, 0.52, at + Vector3(0, 0.8, 0), Kit.LAMP, 0.0, 1.0, 1.0),
		])
	# La targa dell'energia: un piccolo rialzo che sporge oltre il bordo del
	# cruscotto, sopra le tre lampadine.
	var plate := Vector3(SIDE_X + 0.3, 0.0, -4.75)
	k.box(_left, Vector3(5.9, 0.9, 1.7), plate + Vector3(0, 0.3, 0), Kit.RUST, 0.8)
	k.box(_left, Vector3(5.5, 0.1, 1.3), plate + Vector3(0, 0.78, 0), Color("0e0c14"), 0.0)
	_label(_left, plate + Vector3(0, 0.85, 0.02), "ENERGIA", Color("ffd35a"), 11, MONO_FONT, true)
	# Lo schermo in basso: dice il limite del tratto, o cosa costa sforarlo.
	var at := Vector3(-1.3, 0.2, 3.0)
	k.box(_left, Vector3(8.8, 0.4, 2.0), at, Kit.RUST_DARK, 0.6)
	k.box(_left, Vector3(8.3, 0.42, 1.5), at + Vector3(0, 0.03, 0), LCD_BG, 0.0, Vector3.ZERO, 0.3)
	_lcd = _label(_left, at + Vector3(0, 0.25, 0.05), "LIBERO", LCD_INK)


func _build_right() -> void:
	# I tre mucchi, ognuno nella sua vaschetta col contatore sopra.
	var tops := [Kit.STEEL, Kit.BONE, Kit.CORAL]
	var names := ["MAZZO", "SCARTI", "USATE"]
	for i in 3:
		var at := Vector3(STACK_X[i], 0.14, STACK_Z)
		k.box(_right, Vector3(2.7, 0.16, 2.3), at, Color("14111c"), 0.3)
		var lit := k.box(_right, Vector3(2.9, 0.12, 2.5), at + Vector3(0, -0.02, 0), Kit.LAMP, 0.0, Vector3.ZERO, 1.0)
		var body := k.box(_right, Vector3(2.2, 1.0, 1.8), at, Kit.CREAM, 0.35)
		var top := k.box(_right, Vector3(2.2, 0.08, 1.8), at, tops[i], 0.2, Vector3(0, [0.0, 0.14, -0.1][i], 0))
		_stacks.append([body, top, lit])
		_tag(_right, Vector3(STACK_X[i], 0.14, STACK_Z - 1.85), 3.1, names[i])
		# Il contatore: uno schermetto sotto il mucchio.
		var screen := Vector3(STACK_X[i], 0.14, STACK_Z + 2.2)
		k.box(_right, Vector3(2.7, 0.1, 1.3), screen + Vector3(0, 0.04, 0), Color("0e0c14"), 0.0)
		k.box(_right, Vector3(2.4, 0.12, 1.05), screen + Vector3(0, 0.06, 0), LCD_BG, 0.0, Vector3.ZERO, 0.3)
		_label(_right, screen + Vector3(0, 0.13, 0.05), "88", LCD_GHOST)
		_counters.append(_label(_right, screen + Vector3(0, 0.14, 0.05), "0", LCD_INK))
	# Il tasto di fine turno: una barra larga in tre versioni.
	k.box(_right, Vector3(KEY_SIZE.x + 0.5, 0.3, KEY_SIZE.z + 0.5), Vector3(RIGHT_X, 0.2, KEY_Z), Kit.RUST_DARK, 0.6)
	_key = k.group(_right, Vector3(RIGHT_X, 0.35, KEY_Z))
	_key_caps = [
		k.box(_key, KEY_SIZE, Vector3(0, KEY_SIZE.y / 2.0, 0), Kit.GOLD, 0.45),
		k.box(_key, KEY_SIZE, Vector3(0, KEY_SIZE.y / 2.0, 0), Kit.YELLOW, 0.15, Vector3.ZERO, 0.6),
		k.box(_key, KEY_SIZE, Vector3(0, KEY_SIZE.y / 2.0, 0), Color("4a4458"), 0.5),
	]
	_key_label = _label(_key, Vector3(0, KEY_SIZE.y + 0.04, 0.05), "FINE TURNO", Color("14111c"))
	_key_glow = k.light(_right, Vector3(RIGHT_X, 2.2, KEY_Z), Kit.LAMP, 0.0, 7.0)


## Uno scossone: il cruscotto trema, più forte quanto più è grave il colpo.
func jolt(power: float) -> void:
	_jolt = maxf(_jolt, clampf(power, 0.0, 1.0))


## All'avvio gli strumenti fanno il giro di prova, come quando si gira la
## chiave: lancetta a fondo scala e ritorno, tutto acceso per un momento.
const BOOT := 1.3


func _process(delta: float) -> void:
	time += delta
	_animate(delta)


func _animate(delta: float) -> void:
	var boot := time < BOOT
	var boot_sweep := sin(clampf(time / BOOT, 0.0, 1.0) * PI) * TICKS
	if absf(speed - _speed_seen) > 0.6:
		_kick = 1.0
		_speed_seen = speed
	_kick = maxf(0.0, _kick - delta * 4.0)
	_jolt = maxf(0.0, _jolt - delta * 2.5)
	# Il motore: tutto vibra un poco, di più andando forte o fuori limite.
	var rumble := 0.35 + (clampf(speed, 0.0, TICKS) * 0.11 if running else 0.0) + (0.8 if overspeed > 0 else 0.0)
	_shake_camera(rumble + _jolt * 4.0)
	# Tachimetro.
	var needle := boot_sweep if boot else (clampf(speed, 0.0, TICKS) if running else 0.0)
	var shown := int(roundf(needle))
	for i in TICKS:
		var beyond := limit >= 0 and i >= limit and not boot
		var pick := (3 if i < shown else 2) if beyond else (1 if i < shown else 0)
		for v in 4:
			_ticks[i][v].visible = v == pick
	var wobble := sin(time * 31.0) * (0.8 + _kick * 5.0 + _jolt * 8.0 + (2.5 if overspeed > 0 else 0.0))
	_needle.rotation.y = deg_to_rad(START - needle * SWEEP / TICKS + wobble)
	_limit_mark.visible = limit >= 0
	if limit >= 0:
		_limit_mark.rotation.y = deg_to_rad(START - limit * SWEEP / TICKS)
	_digits.text = "88" if boot else (speed_text if running else "--")
	_digits.modulate = LCD_GHOST if (overspeed > 0 and fmod(time, 0.6) > 0.4) else LCD_INK
	_digits.scale = Vector3.ONE * (1.0 + _kick * 0.18)
	# Schermo del limite: quando cambia scritta si spegne un attimo.
	var text := "LIBERO"
	if boot:
		text = "8888888"
	elif not running:
		text = "A PIEDI"
	elif overspeed > 0:
		text = "-%d VITA" % overspeed
	elif limit >= 0:
		text = "LIMITE %d" % limit
	if text != _lcd_seen:
		_lcd_seen = text
		_lcd_blank = 0.14
	_lcd_blank = maxf(0.0, _lcd_blank - delta)
	_lcd.text = text
	var lcd_on := _lcd_blank <= 0.0 and not (overspeed > 0 and fmod(time, 0.6) > 0.4)
	_lcd.modulate = LCD_INK if lcd_on else LCD_GHOST
	# Energia: le lampadine sobbalzano quando si accendono o si spengono.
	if energy != _energy_seen:
		for i in _bulbs.size():
			if (i < energy) != (i < _energy_seen):
				_bulb_kick[i] = 1.0
		_energy_seen = energy
	for i in _bulbs.size():
		_bulb_kick[i] = maxf(0.0, _bulb_kick[i] - delta * 5.0)
		var on := i < energy or boot
		var flick := on and fmod(time * 9.0 + i * 3.7, 23.0) < 0.5
		var size: float = 1.0 + _bulb_kick[i] * 0.5 + (0.05 * sin(time * 3.0 + i * 1.1) if on else 0.0)
		for v in 2:
			_bulbs[i][v].scale = Vector3.ONE * size
		_bulbs[i][0].visible = not on or flick
		_bulbs[i][1].visible = on and not flick
	_alarm.light_energy = (2.5 + 2.0 * sin(time * 11.0)) if overspeed > 0 else 0.0
	# Mucchi: saltano quando ricevono o perdono carte.
	for i in 3:
		var n: int = counts[i]
		if n != _pile_seen[i]:
			if _pile_seen[i] >= 0:
				_pile_kick[i] = 1.0
				_counter_blink[i] = 0.3
			_pile_seen[i] = n
		_pile_kick[i] = maxf(0.0, _pile_kick[i] - delta * 5.0)
		_counter_blink[i] = maxf(0.0, _counter_blink[i] - delta)
		var hop := sin(_pile_kick[i] * PI) * 0.5
		var height := clampf(n * 0.1, 0.0, 1.2)
		var body: MeshInstance3D = _stacks[i][0]
		var top: MeshInstance3D = _stacks[i][1]
		body.visible = n > 0
		top.visible = n > 0
		body.scale.y = maxf(0.05, height)
		body.position.y = 0.22 + height / 2.0 + hop
		top.position.y = 0.26 + height + hop
		top.rotation.y = [0.0, 0.14, -0.1][i] + _pile_kick[i] * 0.5
		_stacks[i][2].visible = pile_hover == i or _pile_kick[i] > 0.5
		_counters[i].text = str(n)
		_counters[i].modulate = LCD_GHOST if fmod(_counter_blink[i], 0.1) > 0.05 else LCD_INK
	# Tasto: quando si può premere, respira.
	var pick_cap := 2 if key_off else (1 if key_hover else 0)
	for i in 3:
		_key_caps[i].visible = i == pick_cap
	var want := -0.5 if (key_down or key_off) else 0.0
	_key.position.y = lerpf(_key.position.y, 0.35 + want, minf(1.0, delta * 30.0))
	_key_label.modulate = Color("6a6478") if key_off else Color("14111c")
	_key_glow.light_energy = 0.0 if key_off else (1.2 + 0.9 * sin(time * 2.4) + (1.5 if key_hover else 0.0))
	# Spie e pinze delle carte. Una pinza si apre quando la sua carta viene
	# alzata, e tutte scattano quando la mano cambia.
	if card_slots.size() != _slots_seen:
		_slots_seen = card_slots.size()
		_clip_kick = 1.0
	_clip_kick = maxf(0.0, _clip_kick - delta * 5.0)
	for i in _slot_lamps.size():
		var lamp: Array = _slot_lamps[i]
		var here := i < card_slots.size() and not boot
		var hot := here and i == card_hover
		if here:
			var x := (float(card_slots[i]) - SIZE.x / 2.0) / PX
			lamp[0].position.x = x
			lamp[1].position.x = x
			lamp[2].position.x = x
			_clips[i].position.x = x
		var wave := fmod(time * 1.6 - i * 0.18, 2.4) < 1.9
		lamp[0].visible = here and not hot and wave
		lamp[1].visible = hot
		lamp[2].visible = here and (hot or wave)
		_clip_open[i] = lerpf(_clip_open[i], 1.0 if hot else 0.0, minf(1.0, delta * 14.0))
		_clips[i].visible = here
		_clips[i].scale = Vector3(1.0 + _clip_open[i] * 0.25, 1.0, 1.0 - _clip_open[i] * 0.5 + sin(_clip_kick * PI) * 0.6)


## Rettangolo sullo schermo del cruscotto (in pixel della sua immagine) di
## un pezzo dell'ala destra: ci va sopra il pulsante vero, che è invisibile.
func _rect(center: Vector3, size: Vector3) -> Rect2:
	var first := true
	var rect := Rect2()
	for sx: float in [-0.5, 0.5]:
		for sz: float in [-0.5, 0.5]:
			var p := camera.unproject_position(_right.to_global(center + Vector3(size.x * sx, size.y * 0.5, size.z * sz)))
			if first:
				rect = Rect2(p, Vector2.ZERO)
				first = false
			else:
				rect = rect.expand(p)
	return Rect2(rect.position.floor(), rect.size.ceil())


func pile_rect(index: int) -> Rect2:
	return _rect(Vector3(STACK_X[index], 0.6, STACK_Z + 0.5), Vector3(2.7, 1.2, 3.4))


func key_rect() -> Rect2:
	return _rect(Vector3(RIGHT_X, 0.8, KEY_Z), KEY_SIZE)
