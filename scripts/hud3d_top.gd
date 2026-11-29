extends "res://scripts/hud3d.gd"
## La plafoniera: la parte alta dell'interfaccia, fatta degli stessi pezzi
## del cruscotto (vedi hud3d.gd, da cui prende telecamera, scritte e
## vibrazione). È appesa al tetto del mezzo e porta:
##   - a sinistra il contatore del turno;
##   - al centro il percorso: uno schermo per il tratto in cui sei e uno per
##     ognuno dei prossimi, ciascuno col cartello del suo limite; sotto
##     corre un binario col tuo carrello;
##   - a destra le reliquie, appese ai ganci;
##   - più in basso a sinistra il binario delle corsie, in verticale: le
##     pedine sono la tua (ambra) e quelle dei nemici (rosse).
## A piedi restano solo turno e reliquie.

const Config := preload("res://scripts/config.gd")

## Pixel resi: tutta la larghezza, e in altezza fin sotto le corsie.
const TOP := Vector2i(480, 132)
const BEAM_Z := -5.55
const BEAM_DEPTH := 3.0
const END_LEAN := 0.25
## La plafoniera sta in alto: i suoi pezzi guardano in giù, verso chi gioca.
const END_TILT := 0.8
## Il percorso: da dove parte e quanto sono larghi i moduli.
const ROUTE_LEFT := -16.5
const NOW_W := 10.9
const NEXT_W := 10.5
const NEXT := 2
## Le corsie: una tavola verticale di caselle.
const LANE_AT := Vector3(-20.5, 0.0, 2.2)
const CELL := 0.92
const LANE_W := 1.1
const MAX_FOES := 4

# --- Stato da mostrare, impostato da fuori ------------------------------------
var turn := 1
## I tratti da qui in avanti: [nome, limite] per ognuno.
var segments: Array = []
## [corsia, casella del muso, lunghezza].
var player_token := [0, 0, 1]
## Per ogni nemico vivo: [corsia, casella, lunghezza, evidenziato, largo].
## "largo": sta a cavallo di tutte le corsie (la corsia è allora quella di
## mezzo, anche frazionaria).
var foe_tokens: Array = []
var scroll := 0.0
var relic_hover := -1
## Le reliquie stanno ritirate: escono premendo la targa RELIQUIE.
var relics_open := false
var relic_box_hover := false

var _turn_box: Node3D
var _turn_lcd: Label3D
var _beat: Array = []
var _route: Node3D
var _rail: Node3D
var _modules: Array = []
var _sleepers: Array = []
var _cart: Node3D
var _lanes: Node3D
var _cells: Array = []
var _lane_marks: Array = []
var _player_piece: MeshInstance3D
var _foe_pieces: Array = []
var _relic_box: Node3D
var _relics: Array = []
var _relic_frames: Array = []
var _open := 0.0
var _turn_seen := -1
var _flip := 0.0
var _piece_at: Array = []


func _place_camera() -> void:
	camera.fov = rad_to_deg(2.0 * atan(TOP.y / 2.0 / PX / DISTANCE))
	var target := Vector3(0, 0.6, 0.0)
	camera.position = target + Vector3(0, 1.0, 0.42).normalized() * DISTANCE
	camera.look_at(target, Vector3(0, 0, -1))
	_camera_home = camera.position
	# Le scritte stanno su pezzi inclinati verso chi guarda: quasi di fronte,
	# quindi vanno allungate appena.
	label_stretch = 1.03


## Uno schermo a cristalli liquidi incassato, con la sua scritta.
func _lcd_screen(parent: Node3D, at: Vector3, size: Vector2, font_size: int = 11, path: String = MONO_FONT) -> Label3D:
	k.box(parent, Vector3(size.x + 0.4, 0.1, size.y + 0.4), at + Vector3(0, 0.04, 0), Color("0e0c14"), 0.0)
	k.box(parent, Vector3(size.x, 0.12, size.y), at + Vector3(0, 0.06, 0), LCD_BG, 0.0, Vector3.ZERO, 0.3)
	return _label(parent, at + Vector3(0, 0.14, 0.03), "", LCD_INK, font_size, path)


func _build() -> void:
	_build_turn()
	_build_route()
	_build_lanes()
	_relic_box = k.group(self, Vector3(20.3, 0.0, BEAM_Z), Vector3(END_TILT, 0, END_LEAN))
	k.box(_relic_box, Vector3(6.8, 1.2, BEAM_DEPTH), Vector3.ZERO, Kit.STEEL_DARK, 0.8)
	k.box(_relic_box, Vector3(6.3, 0.12, BEAM_DEPTH - 0.5), Vector3(0, 0.62, 0), Kit.IRON, 0.6)
	# La targa è un tasto: cornice spenta, accesa col puntatore sopra o
	# quando le reliquie sono fuori.
	_relic_frames = [
		k.box(_relic_box, Vector3(6.4, 0.1, 1.9), Vector3(0, 0.66, 0.0), Kit.GOLD, 0.5),
		k.box(_relic_box, Vector3(6.4, 0.1, 1.9), Vector3(0, 0.66, 0.0), Kit.LAMP, 0.0, Vector3.ZERO, 1.0),
	]
	k.box(_relic_box, Vector3(6.0, 0.1, 1.5), Vector3(0, 0.73, 0.0), Color("0e0c14"), 0.0)
	_label(_relic_box, Vector3(0, 0.8, 0.02), "RELIQUIE", Color("ffd35a"), 11, MONO_FONT, true)
	for corner: float in [-1.0, 1.0]:
		k.cyl(_relic_box, 0.2, 0.16, Vector3(corner * 2.9, 0.72, -1.0), Kit.CREAM, 0.5, Vector3.ZERO, -1.0, 6)


func _build_turn() -> void:
	_turn_box = k.group(self, Vector3(-20.2, 0.0, BEAM_Z), Vector3(END_TILT, 0, -END_LEAN))
	k.box(_turn_box, Vector3(6.6, 1.2, BEAM_DEPTH), Vector3.ZERO, Kit.STEEL_DARK, 0.8)
	k.box(_turn_box, Vector3(6.1, 0.12, BEAM_DEPTH - 0.5), Vector3(0, 0.62, 0), Kit.IRON, 0.6)
	_turn_lcd = _lcd_screen(_turn_box, Vector3(0.3, 0.68, 0.2), Vector2(5.3, 1.5))
	# La spia che batte: il mezzo è acceso.
	_beat = [
		k.ball(_turn_box, 0.3, Vector3(-2.5, 0.8, -1.05), Color("5c5568"), 0.3, 0.0, 0.5),
		k.ball(_turn_box, 0.3, Vector3(-2.5, 0.8, -1.05), Kit.LAMP, 0.0, 1.0, 0.5),
	]
	k.cyl(_turn_box, 0.2, 0.16, Vector3(2.7, 0.72, -1.05), Kit.CREAM, 0.5, Vector3.ZERO, -1.0, 6)


func _build_route() -> void:
	_route = k.group(self, Vector3(0, 0, BEAM_Z), Vector3(END_TILT, 0, 0))
	var width := NOW_W + NEXT * NEXT_W + 0.4
	var middle := ROUTE_LEFT + width / 2.0 - 0.2
	k.box(_route, Vector3(width, 1.2, BEAM_DEPTH), Vector3(middle, 0, 0), Kit.STEEL_DARK, 0.8)
	k.box(_route, Vector3(width - 0.5, 0.12, BEAM_DEPTH - 0.5), Vector3(middle, 0.62, 0), Kit.IRON, 0.6)
	var x := ROUTE_LEFT
	for i in NEXT + 1:
		var now := i == 0
		var w := NOW_W if now else NEXT_W
		var module := {}
		if now:
			# Il tratto in cui sei ha una cornice accesa: ambra, rossa se sfori.
			module["frames"] = [
				k.box(_route, Vector3(w - 0.3, 0.1, BEAM_DEPTH - 0.6), Vector3(x + w / 2.0, 0.66, 0), Kit.LAMP, 0.0, Vector3.ZERO, 0.9),
				k.box(_route, Vector3(w - 0.3, 0.1, BEAM_DEPTH - 0.6), Vector3(x + w / 2.0, 0.66, 0), Kit.CORAL, 0.0, Vector3.ZERO, 0.9),
			]
			k.box(_route, Vector3(w - 0.6, 0.12, BEAM_DEPTH - 0.9), Vector3(x + w / 2.0, 0.67, 0), Kit.IRON, 0.6)
		var lcd_w := 7.6
		module["tag"] = _label(_route, Vector3(x + 0.5, 0.82, -0.95), "", Color("ffd35a"), 14, SMALL_FONT, true)
		k.box(_route, Vector3(3.4 if now else 2.6, 0.1, 0.9), Vector3(x + (2.1 if now else 1.7), 0.72, -0.95), Color("0e0c14"), 0.0)
		module["tag"].position.x = x + (2.1 if now else 1.7)
		module["lcd"] = _lcd_screen(_route, Vector3(x + 0.5 + lcd_w / 2.0, 0.68, 0.45), Vector2(lcd_w, 1.25),
				11, MONO_FONT)
		# Il cartello del limite: un disco rosso col numero, come sulla strada.
		var radius := 1.0
		var disc := k.group(_route, Vector3(x + w - radius - 0.45, 0.74, 0.1))
		k.cyl(disc, radius, 0.2, Vector3.ZERO, Kit.CORAL, 0.2, Vector3.ZERO, -1.0, 12)
		k.cyl(disc, radius * 0.68, 0.08, Vector3(0, 0.12, 0), Kit.CREAM, 0.1, Vector3.ZERO, -1.0, 12)
		module["sign"] = disc
		module["limit"] = _label(disc, Vector3(0.03, 0.18, 0.03), "", Color("14111c"))
		module["free"] = k.box(_route, Vector3(1.0, 0.14, 0.24), Vector3(x + w - radius - 0.45, 0.72, 0.1), Color("5c5568"), 0.2)
		module["seen"] = ""
		module["blank"] = 0.0
		_modules.append(module)
		x += w
	# Il binario sotto i tratti: le traversine scorrono, il carrello sobbalza.
	# Non è inclinato come la trave: le corre sotto.
	_rail = k.group(self, Vector3(0, 0, BEAM_Z))
	var ledge := Vector3(middle, -0.75, BEAM_DEPTH / 2.0 + 0.45)
	k.box(_rail, Vector3(width, 0.5, 0.9), ledge, Kit.RUST_DARK, 0.7)
	for side: float in [-0.25, 0.25]:
		k.box(_rail, Vector3(width - 0.4, 0.1, 0.1), ledge + Vector3(0, 0.3, side), Kit.GOLD, 0.4)
	for i in int(width / 1.1):
		_sleepers.append(k.box(_rail, Vector3(0.22, 0.06, 0.75), ledge + Vector3(0, 0.27, 0), Color("5c5568"), 0.3))
	_cart = k.group(_rail, ledge + Vector3(ROUTE_LEFT + NOW_W / 2.0 - middle, 0.4, 0))
	k.box(_cart, Vector3(1.3, 0.45, 0.6), Vector3(0, 0.25, 0), Kit.LAMP, 0.1, Vector3.ZERO, 0.6)
	for side: float in [-0.4, 0.4]:
		k.box(_cart, Vector3(0.3, 0.2, 0.7), Vector3(side, 0.0, 0), Kit.CREAM, 0.2)


func _build_lanes() -> void:
	_lanes = k.group(self, LANE_AT, Vector3(0, 0, -0.15))
	var cells := Config.TRACK_CELLS
	var depth := cells * CELL
	k.extrude(_lanes, Kit.rrect(Config.LANES * LANE_W + 0.7, depth + 0.7, 0.4), 1.0, Vector3.ZERO, Kit.STEEL_DARK, 0.8)
	k.extrude(_lanes, Kit.rrect(Config.LANES * LANE_W + 0.3, depth + 0.3, 0.3), 0.1, Vector3(0, 0.52, 0), Color("0e0c14"), 0.0)
	for lane in Config.LANES:
		var x := (lane - (Config.LANES - 1) / 2.0) * LANE_W
		var column := []
		for i in cells:
			var at := Vector3(x, 0.58, depth / 2.0 - (i + 0.5) * CELL)
			column.append([
				k.box(_lanes, Vector3(LANE_W - 0.16, 0.06, CELL - 0.14), at, Color("2a2636"), 0.2),
				k.box(_lanes, Vector3(LANE_W - 0.16, 0.06, CELL - 0.14), at, Color("a02a34"), 0.0, Vector3.ZERO, 0.7),
				k.box(_lanes, Vector3(LANE_W - 0.16, 0.06, CELL - 0.14), at, Color("5a1c24"), 0.0, Vector3.ZERO, 0.3),
			])
		_cells.append(column)
		# I segni che scorrono verso il basso: si corre verso l'alto.
		for i in 5:
			_lane_marks.append([k.box(_lanes, Vector3(0.36, 0.04, 0.1), Vector3(x, 0.63, 0), Color("6a6478"), 0.0), i])
	_player_piece = k.box(_lanes, Vector3(LANE_W - 0.36, 0.5, 1.0), Vector3.ZERO, Kit.LAMP, 0.0, Vector3.ZERO, 0.8)
	_piece_at.append(Vector3.ZERO)
	for i in MAX_FOES:
		_foe_pieces.append([
			k.box(_lanes, Vector3(LANE_W - 0.36, 0.5, 1.0), Vector3.ZERO, Kit.CORAL, 0.0, Vector3.ZERO, 0.6),
			k.box(_lanes, Vector3(LANE_W - 0.36, 0.5, 1.0), Vector3.ZERO, Kit.CREAM, 0.0, Vector3.ZERO, 0.9),
		])
		_piece_at.append(Vector3.ZERO)


## Le reliquie: una targhetta appesa a un gancio per ognuna. "icons" sono i
## disegni a pixel (righe di testo: x pieno, o in risalto, . vuoto).
func set_relics(icons: Array) -> void:
	for relic: Dictionary in _relics:
		relic["swing"].queue_free()
	_relics.clear()
	for i in icons.size():
		var rows: Array = icons[i]
		var image := Image.create(str(rows[0]).length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in str(rows[y]).length():
				var mark: String = str(rows[y])[x]
				if mark != ".":
					image.set_pixel(x, y, Color("efe6d0") if mark == "x" else Color("ffd35a"))
		var swing := k.group(_relic_box, Vector3(1.55 - i * 3.1, 0.3, BEAM_DEPTH / 2.0 - 0.2))
		k.box(swing, Vector3(0.14, 0.14, 1.1), Vector3(0, 0, 0.5), Kit.GOLD, 0.4)
		var plate := Vector3(0, 0, 1.9)
		k.box(swing, Vector3(2.2, 0.25, 2.0), plate, Kit.GOLD, 0.5)
		var lit := k.box(swing, Vector3(2.2, 0.26, 2.0), plate, Kit.CREAM, 0.0, Vector3.ZERO, 1.0)
		k.box(swing, Vector3(1.8, 0.3, 1.6), plate, Color("14111c"), 0.2)
		var sprite := Sprite3D.new()
		sprite.texture = ImageTexture.create_from_image(image)
		sprite.pixel_size = 1.0 / PX
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.shaded = false
		sprite.render_priority = 10
		sprite.rotation = Vector3(-PI / 2.0, 0, 0)
		sprite.position = plate + Vector3(0, 0.17, 0)
		swing.add_child(sprite)
		_relics.append({"swing": swing, "lit": lit, "plate": plate, "home": swing.position})


## Rettangolo sullo schermo (in pixel dell'immagine) della targhetta di una
## reliquia: ci va sopra il pulsante vero, invisibile.
func relic_rect(index: int) -> Rect2:
	var relic: Dictionary = _relics[index]
	var swing: Node3D = relic["swing"]
	var turned := swing.rotation
	var placed := swing.position
	swing.rotation = Vector3.ZERO
	swing.position = relic["home"]
	var rect := Rect2()
	var first := true
	for sx: float in [-1.1, 1.1]:
		for sz: float in [-1.0, 1.0]:
			var p := camera.unproject_position(swing.to_global(relic["plate"] + Vector3(sx, 0.2, sz)))
			if first:
				rect = Rect2(p, Vector2.ZERO)
				first = false
			else:
				rect = rect.expand(p)
	swing.rotation = turned
	swing.position = placed
	return Rect2(rect.position.floor(), rect.size.ceil())


## Rettangolo sullo schermo della targa RELIQUIE, che fa da tasto.
func relic_box_rect() -> Rect2:
	var rect := Rect2()
	var first := true
	for sx: float in [-3.2, 3.2]:
		for sz: float in [-0.9, 0.9]:
			var p := camera.unproject_position(_relic_box.to_global(Vector3(sx, 0.7, sz)))
			if first:
				rect = Rect2(p, Vector2.ZERO)
				first = false
			else:
				rect = rect.expand(p)
	return Rect2(rect.position.floor(), rect.size.ceil())


func _animate(delta: float) -> void:
	var boot := time < BOOT
	_jolt = maxf(0.0, _jolt - delta * 2.5)
	# Fermo di norma, perché deve restare leggibile: trema solo fuori limite
	# e quando si viene colpiti.
	_shake_camera((0.9 if overspeed > 0 else 0.0) + _jolt * 2.5)
	if turn != _turn_seen:
		if _turn_seen >= 0:
			_flip = 1.0
		_turn_seen = turn
	_flip = maxf(0.0, _flip - delta * 2.2)
	# Turno.
	_turn_lcd.text = "8888888" if boot else "TURNO %d" % turn
	_turn_lcd.modulate = LCD_GHOST if (_flip > 0.8 and fmod(time, 0.1) > 0.05) else LCD_INK
	_turn_box.position.y = sin(_flip * PI) * 0.5
	var beat := fmod(time, 1.2) < 0.18 or boot
	_beat[0].visible = not beat
	_beat[1].visible = beat
	# Percorso.
	_route.visible = running
	_rail.visible = running
	_lanes.visible = running
	if running:
		_animate_route(delta, boot)
		_animate_lanes(delta)
	# Reliquie: escono da sotto la trave quando si preme la targa, e allora
	# dondolano piano.
	_open = move_toward(_open, 1.0 if relics_open else 0.0, delta * 5.0)
	var out := _open * _open * (3.0 - 2.0 * _open)
	_relic_frames[0].visible = not (relics_open or relic_box_hover)
	_relic_frames[1].visible = relics_open or relic_box_hover
	for i in _relics.size():
		var relic: Dictionary = _relics[i]
		var swing: Node3D = relic["swing"]
		swing.visible = _open > 0.02
		swing.position = relic["home"] - Vector3(0, 0.6, 2.8) * (1.0 - out)
		swing.rotation.y = sin(time * 1.7 + i * 2.1) * 0.04 + sin(time * 19.0 + i) * _jolt * 0.3
		relic["lit"].visible = relic_hover == i


func _animate_route(delta: float, boot: bool) -> void:
	for i in _modules.size():
		var module: Dictionary = _modules[i]
		var here := i < segments.size()
		var title := str(segments[i][0]).to_upper() if here else ""
		var cap := int(segments[i][1]) if here else -1
		var over := i == 0 and overspeed > 0
		var text := "88888888" if boot else title
		if text + str(cap) != module["seen"]:
			module["seen"] = text + str(cap)
			module["blank"] = 0.14 + i * 0.05
		module["blank"] = maxf(0.0, float(module["blank"]) - delta)
		var lcd: Label3D = module["lcd"]
		lcd.text = text
		lcd.modulate = LCD_GHOST if float(module["blank"]) > 0.0 else LCD_INK
		var tag: Label3D = module["tag"]
		tag.text = "SEI QUI" if i == 0 else "TRA %d" % i
		# Il cartello fa un giro su se stesso quando cambia tratto.
		var disc: Node3D = module["sign"]
		disc.visible = cap >= 0 and not boot
		disc.rotation.x = _flip * TAU
		disc.scale = Vector3.ONE * (1.15 if (over and fmod(time, 0.5) < 0.25) else 1.0)
		module["limit"].text = str(cap)
		module["free"].visible = cap < 0 or boot
		if module.has("frames"):
			var pulse := fmod(time, 1.6) < 1.3
			module["frames"][0].visible = not over and pulse
			module["frames"][1].visible = over and fmod(time, 0.5) < 0.3
	# Traversine e carrello.
	var step := 1.1
	var width := _sleepers.size() * step
	var shift := fmod(scroll * 0.12, step)
	for i in _sleepers.size():
		_sleepers[i].position.x = ROUTE_LEFT + width - 0.4 - i * step - shift
	_cart.position.y = -0.35 + sin(_flip * PI) * 0.6 + (0.08 if fmod(scroll, 16.0) < 2.0 else 0.0)
	_cart.rotation.z = sin(_flip * PI) * 0.3


func _animate_lanes(delta: float) -> void:
	var cells := Config.TRACK_CELLS
	var depth := cells * CELL
	for lane in _cells.size():
		for i in cells:
			var danger := limit >= 0 and i > limit
			var bright := danger and fmod(time * 1.5 - i * 0.12, 1.0) < 0.6
			_cells[lane][i][0].visible = not danger
			_cells[lane][i][1].visible = bright
			_cells[lane][i][2].visible = danger and not bright
	var shift := fmod(scroll * 0.1, depth / 5.0)
	for mark: Array in _lane_marks:
		mark[0].position.z = -depth / 2.0 + 0.2 + fmod(mark[1] * depth / 5.0 + shift, depth - 0.4)
	_place_piece(0, _player_piece, player_token, delta)
	for i in MAX_FOES:
		var here := i < foe_tokens.size()
		var lit := here and bool(foe_tokens[i][3])
		_foe_pieces[i][0].visible = here and not lit
		_foe_pieces[i][1].visible = lit
		if here:
			for piece: MeshInstance3D in _foe_pieces[i]:
				_place_piece(i + 1, piece, foe_tokens[i], delta if piece == _foe_pieces[i][0] else 0.0)


## Una pedina: "token" è [corsia, casella del muso, lunghezza]. Scivola verso
## il suo posto invece di saltarci.
func _place_piece(slot: int, piece: MeshInstance3D, token: Array, delta: float) -> void:
	var depth := Config.TRACK_CELLS * CELL
	var length := maxi(1, int(token[2]))
	var want := Vector3(
			(float(token[0]) - (Config.LANES - 1) / 2.0) * LANE_W,
			0.86,
			depth / 2.0 - (int(token[1]) + 1) * CELL + length * CELL / 2.0)
	if delta > 0.0:
		var from: Vector3 = _piece_at[slot]
		_piece_at[slot] = want if from == Vector3.ZERO else from.lerp(want, minf(1.0, delta * 9.0))
	piece.position = _piece_at[slot]
	piece.scale.z = length * CELL - 0.24
	var wide := token.size() > 4 and bool(token[4])
	piece.scale.x = (Config.LANES * LANE_W - 0.36) / (LANE_W - 0.36) if wide else 1.0
