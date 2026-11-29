extends RefCounted
## Tre nemici su rotaia (DESIGN.md §6.3): granchio cingolato, sfera
## sparabulloni, ragno a muro. Sono negli scontri in corsa; nomi e numeri
## stanno in config.gd. La tavola per guardarli da soli è proposte/nemici.tscn.
##
## Ognuno prende spunto da un'immagine di riferimento senza copiarla; le armi
## sono diventate attrezzi da rottamaio. Nessuno mostra un pilota.
##   granchio  guscio basso a cupola su due cingoli (uno per rotaia), due
##             bracci con un lanciarottami a tamburo e il nastro dei bulloni,
##             la bombola sul dorso. Una casella.
##   sfera     una palla corazzata su un carrello nascosto da una gonna, con
##             lo sparabulloni a canna lunga, il faro, le casse legate dietro.
##             Una casella.
##   ragno     un muro che cammina: largo quanto i due binari affiancati, a
##             cavallo di entrambi, con otto zampe piantate ai lati e due
##             pinze davanti. Avanza, indietreggia e salta.
##
## Come i nemici di models_enemies.gd guardano -x (la scena li gira) e
## restituiscono "root", "body", "eyes", "eye_glow", "eye_light". Il ragno ha
## il centro tra i due binari: i binari gli passano sotto a z = ±LANE_GAP / 2.

const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")

const IDS := ["granchio", "sfera", "ragno"]
const RAIL_TOP := Models.RAIL_TOP
const LANE_GAP := 2.6
const FORWARD := Vector3(0, 0, -PI / 2.0)
const BACKWARD := Vector3(0, 0, PI / 2.0)

const SLATE := Color("56708e")
const SLATE_DARK := Color("34465e")
const MOSS := Color("4f8f74")
const MOSS_DARK := Color("2f5a4a")
const SAND := Color("b8915e")
const SAND_DARK := Color("7a5a36")
const BRASS := Color("b08a3e")
const SMOKE := Color("23263c")


static func build(k: Kit, parent: Node3D, id: String) -> Dictionary:
	match id:
		"granchio":
			return granchio(k, parent)
		"sfera":
			return sfera(k, parent)
		_:
			return ragno(k, parent)


## Sezione di una carrozzeria che corre lungo x (da usare con loft e FORWARD).
static func section(bottom: float, top: float, half: float, radius: float) -> PackedVector2Array:
	var points := Kit.rrect(top - bottom, half * 2.0, minf(radius, minf(top - bottom, half * 2.0) / 2.0 - 0.001), 3)
	for i in points.size():
		points[i] += Vector2(-(top + bottom) / 2.0, 0)
	return points


# --- Cingoli (granchio) -------------------------------------------------------

## Dove sta una piastra di un cingolo [x dietro, x davanti, centro y, raggio]
## dopo "s" metri, e di quanto è girata.
static func track_point(track: Array, s: float) -> Array:
	var xa: float = track[0]
	var xb: float = track[1]
	var yc: float = track[2]
	var r: float = float(track[3]) + 0.03
	var run := xb - xa
	s = fposmod(s, run * 2.0 + TAU * r)
	if s < run:
		return [Vector3(xa + s, yc + r, 0), 0.0]
	s -= run
	if s < PI * r:
		var a := PI / 2.0 - s / r
		return [Vector3(xb + cos(a) * r, yc + sin(a) * r, 0), a - PI / 2.0]
	s -= PI * r
	if s < run:
		return [Vector3(xb - s, yc - r, 0), PI]
	s -= run
	var a2 := -PI / 2.0 - s / r
	return [Vector3(xa + cos(a2) * r, yc + sin(a2) * r, 0), a2 - PI / 2.0]


static func track_length(track: Array) -> float:
	return (float(track[1]) - float(track[0])) * 2.0 + TAU * (float(track[3]) + 0.03)


# --- Granchio ------------------------------------------------------------------

const CRAB_TRACK := [-0.62, 0.62, 0.42, 0.2]


## Guscio basso a cupola su due cingoli, occhi su due steli, bocca a griglia,
## bombola sul dorso. Due bracci snodati che finiscono in un lanciarottami a
## tamburo, col nastro dei bulloni che pende. Guarda -x.
static func granchio(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var b := k.group(root)
	var wheels: Array[Node3D] = []
	var pads: Array = []
	# Cingoli: pulegge, rulli, piastre; sopra il carter col numero.
	for z: float in [-0.5, 0.5]:
		var s := signf(z)
		for x: float in [CRAB_TRACK[0], CRAB_TRACK[1]]:
			var gear := k.group(b, Vector3(x, CRAB_TRACK[2], z), Kit.Z_AXIS)
			k.extrude(gear, Kit.gear_outline(CRAB_TRACK[3], 10, 0.05), 0.12, Vector3.ZERO, Kit.STEEL_DARK, 0.5, Vector3(PI / 2.0, 0, 0))
			k.cyl(gear, 0.07, 0.2, Vector3.ZERO, BRASS, 0.3, Vector3.ZERO, -1.0, 8)
			wheels.append(gear)
		var holder := k.group(b, Vector3(0, 0, z))
		for i in 20:
			var pad := k.box(holder, Vector3(0.11, 0.045, 0.3), Vector3.ZERO, Color("8a8478"), 0.5)
			k.box(pad, Vector3(0.03, 0.03, 0.28), Vector3(0, 0.03, 0), Kit.STEEL_DARK, 0.4)
			pads.append(pad)
		k.loft(b, [[section(0.42, 0.72, 0.19, 0.08), 0.0], [section(0.38, 0.76, 0.2, 0.1), 0.18], [section(0.38, 0.76, 0.2, 0.1), 1.5],
			[section(0.44, 0.72, 0.19, 0.08), 1.7]], Vector3(-0.85, 0, z + s * 0.04), SLATE, 0.6, FORWARD, true, 0.0, Kit.RUST_DARK)
		k.box(b, Vector3(0.5, 0.2, 0.02), Vector3(0.1, 0.57, z + s * 0.25), Kit.CREAM, 0.4)
		for mark: Array in [[-0.06, 0.16], [0.04, 0.1], [0.16, 0.16], [0.26, 0.06]]:
			k.box(b, Vector3(0.05, mark[1], 0.02), Vector3(mark[0], 0.57, z + s * 0.262), Kit.NAVY)
	# Telaio tra i cingoli.
	k.box(b, Vector3(1.3, 0.2, 0.7), Vector3(0, 0.66, 0), Kit.IRON, 0.5)
	# Il guscio: una cupola bassa e larga, con la fascia di rivetti.
	var shell := k.group(b)
	k.blob(shell, [[0.72, 0.92, 0.86, 0.0, 0.0], [0.9, 1.02, 0.96, 0.0, 0.0], [1.12, 0.98, 0.92, 0.02, 0.0], [1.32, 0.8, 0.76, 0.04, 0.0],
		[1.46, 0.48, 0.46, 0.06, 0.0], [1.5, 0.06, 0.06, 0.06, 0.0]], Vector3.ZERO, SLATE, 0.6, Vector3.ZERO, 16, 0.0, Kit.RUST_DARK)
	for i in 16:
		var a := i * TAU / 16.0
		k.ball(shell, 0.025, Vector3(cos(a) * 1.0, 0.98, sin(a) * 0.94), Kit.CREAM)
	# Il portello sul dorso, con la maniglia.
	k.loft(shell, [[Kit.rrect(0.6, 0.5, 0.14), 1.44], [Kit.rrect(0.56, 0.46, 0.12), 1.5]], Vector3(0.05, 0, 0), SLATE_DARK, 0.5,
		Vector3(0, 0, 0.06))
	k.tube(shell, Models.arc(Vector3(-0.08, 1.52, -0.12), Vector3(-0.08, 1.52, 0.12), Vector3(0, 0.08, 0), 5), 0.02, Vector3.ZERO, Kit.IRON, 0.2, 4)
	# La bombola sul dorso, legata con due cinghie, e il tubo che scende.
	k.lathe(shell, [Vector2(0.06, -0.62), Vector2(0.2, -0.56), Vector2(0.22, -0.4), Vector2(0.22, 0.4), Vector2(0.2, 0.56), Vector2(0.06, 0.62)],
		Vector3(0.62, 1.42, 0), Color("b6b1bc"), 0.5, Kit.Z_AXIS, 12)
	for z: float in [-0.28, 0.28]:
		k.ring(shell, 0.23, 0.035, Vector3(0.62, 1.42, z), Kit.LEATHER, Kit.Z_AXIS)
	k.tube(shell, PackedVector3Array([Vector3(0.62, 1.42, 0.62), Vector3(0.6, 1.4, 0.74), Vector3(0.4, 1.2, 0.86), Vector3(0.1, 1.0, 0.94)]),
		0.035, Vector3.ZERO, Kit.CLOTH, 0.3, 6)
	# Bocca a griglia e occhi sugli steli.
	k.box(shell, Vector3(0.06, 0.16, 0.5), Vector3(-1.0, 0.92, 0), SMOKE, 0.2)
	for i in 6:
		k.cyl(shell, 0.02, 0.16, Vector3(-1.03, 0.92, -0.2 + i * 0.08), BRASS, 0.2)
	var eyes: Array = []
	var stalks: Array = []
	for z: float in [-0.26, 0.26]:
		var stalk := k.group(shell, Vector3(-0.86, 1.12, z))
		k.cyl(stalk, 0.035, 0.16, Vector3(0, 0.08, 0), Kit.IRON, 0.3, Vector3.ZERO, -1.0, 6)
		k.lathe(stalk, [Vector2(0.04, 0.0), Vector2(0.08, 0.04), Vector2(0.08, 0.1)], Vector3(-0.02, 0.18, 0), Kit.IRON, 0.3, FORWARD, 8)
		eyes.append(k.lathe(stalk, [Vector2(0.065, 0.0), Vector2(0.065, 0.01)], Vector3(-0.12, 0.18, 0), Kit.CORAL, 0.0, FORWARD, 8, 1.0))
		stalks.append(stalk)
	var eye_glow := k.glow(shell, Vector3(-1.2, 1.3, 0.2), 0.9, Kit.CORAL, 0.35)
	# I bracci: spalla, braccio, gomito, e l'avambraccio col tamburo.
	var arms: Array = []
	var drums: Array = []
	var muzzles: Array = []
	for z: float in [-1.0, 1.0]:
		var arm := k.group(shell, Vector3(-0.55, 0.92, z * 0.78))
		k.ball(arm, 0.17, Vector3.ZERO, SLATE_DARK, 0.4)
		k.blob(arm, [[0.0, 0.13, 0.13, 0.0, 0.0], [0.42, 0.15, 0.15, 0.0, 0.0], [0.5, 0.12, 0.12, 0.0, 0.0]], Vector3.ZERO, SLATE, 0.5,
			Vector3(z * 1.3, 0, 0.3), 10)
		var fore := k.group(arm, Vector3(-0.15, 0.1, z * 0.44))
		k.ball(fore, 0.15, Vector3.ZERO, SLATE_DARK, 0.4)
		# La custodia del tamburo, con il suo numero.
		k.lathe(fore, [Vector2(0.14, 0.0), Vector2(0.2, 0.06), Vector2(0.2, 0.42), Vector2(0.16, 0.48)], Vector3(-0.02, 0, 0), SLATE, 0.6,
			FORWARD, 12, 0.0, Kit.RUST_DARK)
		k.box(fore, Vector3(0.22, 0.12, 0.02), Vector3(-0.26, 0.0, z * 0.2), Kit.CREAM, 0.4)
		k.box(fore, Vector3(0.05, 0.08, 0.02), Vector3(-0.3, 0.0, z * 0.212), Kit.NAVY)
		k.box(fore, Vector3(0.05, 0.05, 0.02), Vector3(-0.2, 0.0, z * 0.212), Kit.NAVY)
		var drum := k.group(fore, Vector3(-0.5, 0, 0), FORWARD)
		k.cyl(drum, 0.05, 0.4, Vector3(0, 0.2, 0), Kit.IRON, 0.3, Vector3.ZERO, -1.0, 6)
		for i in 6:
			var a := i * TAU / 6.0
			k.cyl(drum, 0.03, 0.42, Vector3(cos(a) * 0.09, 0.22, sin(a) * 0.09), Kit.STEEL_DARK, 0.4, Vector3.ZERO, -1.0, 6)
		for y: float in [0.06, 0.36]:
			k.cyl(drum, 0.13, 0.04, Vector3(0, y, 0), Kit.IRON, 0.3, Vector3.ZERO, -1.0, 10)
		drums.append(drum)
		var muzzle := k.glow(fore, Vector3(-1.05, 0, 0), 0.6, Kit.LAMP, 0.0)
		muzzles.append(muzzle)
		# Il nastro dei bulloni, che pende dalla custodia al guscio.
		var belt := PackedVector3Array()
		for i in 9:
			var t := i / 8.0
			belt.append(Vector3(-0.1 + t * 0.45, -0.18 - sin(t * PI) * 0.34, z * (0.12 - t * 0.3)))
		k.tube(fore, belt, 0.035, Vector3.ZERO, BRASS, 0.3, 5)
		for i in range(1, 8):
			k.box(fore, Vector3(0.05, 0.07, 0.09), belt[i], Kit.GOLD, 0.2)
		fore.rotation = Vector3(z * -0.15, z * 0.35, 0)
		arm.rotation = Vector3(0, z * -0.35, 0)
		arms.append(arm)
	var lights: OmniLight3D = k.light(shell, Vector3(-1.4, 1.2, 0.4), Kit.CORAL, 1.5, 3.0)
	return {"root": root, "body": b, "shell": shell, "wheels": wheels, "pads": pads, "eyes": eyes, "eye_glow": eye_glow,
		"eye_light": lights, "arms": arms, "arm_rest": [arms[0].rotation, arms[1].rotation], "drums": drums, "muzzles": muzzles,
		"stalks": stalks, "kind": "granchio"}


# --- Sfera ----------------------------------------------------------------------

## Una palla corazzata che sta su un carrello nascosto da una gonna. In cima
## lo sparabulloni a canna lunga col caricatore, il faro su una staffa, un
## grande portello tondo sul fianco, le casse e la tanica legate dietro.
## La palla gira su sé stessa come una torretta. Guarda -x.
static func sfera(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var wheels := Models.wheel_set(k, root, [-0.42, 0.42], 0.2)
	var b := k.group(root)
	# La gonna attorno al carrello, e lo scarico che fuma.
	k.lathe(b, [Vector2(0.62, 0.42), Vector2(0.72, 0.5), Vector2(0.74, 0.66), Vector2(0.6, 0.74)], Vector3.ZERO, SMOKE, 0.5,
		Vector3.ZERO, 16)
	k.lathe(b, [Vector2(0.05, 0.0), Vector2(0.06, 0.3), Vector2(0.08, 0.34)], Vector3(0.66, 0.52, -0.3), Kit.STEEL, 0.5,
		BACKWARD, 8)
	var smoke := k.particles(b, Vector3(1.0, 0.55, -0.3), Color("b6b1bc"), 0.12)
	smoke.amount = 10
	smoke.lifetime = 1.0
	smoke.direction = Vector3(1, 0.4, 0)
	smoke.spread = 25.0
	smoke.initial_velocity_min = 0.8
	smoke.initial_velocity_max = 1.4
	smoke.gravity = Vector3(0, 0.6, 0)
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.6
	# La palla: gira tutta insieme (torretta).
	var ball := k.group(b, Vector3(0, 1.4, 0))
	var profile: Array = []
	for i in 13:
		var a := -PI / 2.0 + i * PI / 12.0
		profile.append(Vector2(maxf(cos(a) * 0.86, 0.01), sin(a) * 0.86))
	k.lathe(ball, profile, Vector3.ZERO, MOSS, 0.6, Vector3.ZERO, 18, 0.0, Kit.RUST_DARK)
	k.ring(ball, 0.87, 0.04, Vector3(0, -0.12, 0), MOSS_DARK, Vector3.ZERO, 0.0, 0.4)
	k.ring(ball, 0.87, 0.04, Vector3.ZERO, MOSS_DARK, Vector3(PI / 2.0, 0, 0), 0.0, 0.4)
	# Il portello tondo sui due fianchi, con le cerniere e la matricola.
	for z: float in [-1.0, 1.0]:
		k.cyl(ball, 0.5, 0.06, Vector3(0.05, -0.05, z * 0.7), MOSS, 0.5, Kit.Z_AXIS, -1.0, 16)
		k.ring(ball, 0.5, 0.03, Vector3(0.05, -0.05, z * 0.73), MOSS_DARK, Kit.Z_AXIS)
		for y: float in [-0.25, 0.15]:
			k.box(ball, Vector3(0.14, 0.12, 0.04), Vector3(0.52, y, z * 0.7), MOSS_DARK, 0.4)
		k.box(ball, Vector3(0.36, 0.16, 0.02), Vector3(-0.08, -0.05, z * 0.745), Kit.CREAM, 0.4)
		for mark: Array in [[-0.2, 0.12], [-0.11, 0.08], [0.0, 0.12], [0.08, 0.05]]:
			k.box(ball, Vector3(0.04, mark[1], 0.02), Vector3(mark[0], -0.05, z * 0.757), Kit.NAVY)
		for i in 4:
			k.box(ball, Vector3(0.16, 0.025, 0.02), Vector3(-0.3, -0.42 + i * 0.05, z * 0.7), SMOKE, 0.0, Vector3(z * 0.3, 0, 0))
	# Il boccaporto in cima e la maniglia sul davanti.
	k.cyl(ball, 0.22, 0.1, Vector3(0, 0.86, 0), MOSS_DARK, 0.4, Vector3.ZERO, -1.0, 12)
	k.tube(ball, Models.arc(Vector3(-0.8, -0.4, -0.2), Vector3(-0.8, -0.4, 0.2), Vector3(-0.08, 0, 0), 5), 0.025, Vector3.ZERO, Kit.IRON, 0.3, 4)
	# Lo sparabulloni: la culla, la canna che rincula, il caricatore.
	var mount := k.group(ball, Vector3(-0.62, 0.34, -0.12))
	k.box(mount, Vector3(0.36, 0.3, 0.3), Vector3(0.05, 0, 0), MOSS_DARK, 0.5)
	var barrel := k.group(mount)
	k.cyl(barrel, 0.07, 1.2, Vector3(-0.7, 0, 0), Kit.IRON, 0.3, Kit.X_AXIS, 0.06, 10)
	k.cyl(barrel, 0.1, 0.12, Vector3(-1.3, 0, 0), Kit.IRON, 0.3, Kit.X_AXIS, -1.0, 10)
	k.lathe(barrel, [Vector2(0.06, 0.0), Vector2(0.06, 0.04)], Vector3(-1.36, 0, 0), Kit.STEEL, 0.0, FORWARD, 8)
	var muzzle := k.glow(barrel, Vector3(-1.5, 0, 0.1), 0.9, Kit.LAMP, 0.0)
	k.box(mount, Vector3(0.22, 0.24, 0.14), Vector3(0.1, 0.24, 0), BRASS, 0.4)
	for i in 3:
		k.cyl(mount, 0.025, 0.1, Vector3(0.04 + i * 0.06, 0.4, 0), Kit.STEEL, 0.2)
	# L'occhio: un faro tondo sopra la canna, e il faro grande sulla staffa.
	var eyes: Array = []
	k.lathe(ball, [Vector2(0.04, 0.0), Vector2(0.1, 0.04), Vector2(0.1, 0.08)], Vector3(-0.68, 0.48, 0.22), Kit.IRON, 0.3, FORWARD, 10)
	eyes.append(k.lathe(ball, [Vector2(0.08, 0.0), Vector2(0.08, 0.01)], Vector3(-0.76, 0.48, 0.22), Kit.CORAL, 0.0, FORWARD, 10, 1.0))
	k.box(ball, Vector3(0.04, 0.3, 0.04), Vector3(-0.72, 0.05, 0.62), Kit.IRON, 0.3, Vector3(0.3, 0, 0))
	k.box(ball, Vector3(0.1, 0.26, 0.18), Vector3(-0.82, 0.12, 0.72), SMOKE, 0.3)
	for y: float in [0.06, 0.18]:
		k.cyl(ball, 0.05, 0.02, Vector3(-0.875, y, 0.72), Kit.CREAM, 0.0, Kit.X_AXIS, -1.0, 8, 1.0)
	var eye_glow := k.glow(ball, Vector3(-1.0, 0.48, 0.3), 0.8, Kit.CORAL, 0.35)
	# Dietro: le casse e la tanica legate a una griglia, con la targa.
	k.box(ball, Vector3(0.06, 0.6, 0.66), Vector3(0.86, -0.1, 0), Kit.IRON, 0.4)
	k.box(ball, Vector3(0.24, 0.3, 0.3), Vector3(0.98, 0.0, -0.16), Kit.CLOTH_DARK, 0.6)
	k.box(ball, Vector3(0.26, 0.22, 0.22), Vector3(0.98, 0.28, -0.14), Kit.CLOTH, 0.6)
	k.box(ball, Vector3(0.2, 0.42, 0.18), Vector3(0.98, -0.02, 0.2), Kit.CORAL, 0.6, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	for y: float in [-0.08, 0.14]:
		k.box(ball, Vector3(0.3, 0.03, 0.7), Vector3(0.98, y, 0), Kit.LEATHER, 0.4)
	k.box(ball, Vector3(0.04, 0.18, 0.5), Vector3(1.0, -0.42, 0), MOSS, 0.4)
	k.box(ball, Vector3(0.02, 0.1, 0.3), Vector3(1.03, -0.42, 0), Kit.CREAM, 0.3)
	var eye_light: OmniLight3D = k.light(ball, Vector3(-1.4, 0.3, 0.6), Kit.CORAL, 1.5, 3.0)
	return {"root": root, "body": b, "ball": ball, "wheels": wheels, "barrel": barrel, "mount": mount, "muzzle": muzzle, "smoke": smoke,
		"eyes": eyes, "eye_glow": eye_glow, "eye_light": eye_light, "kind": "sfera"}


# --- Ragno -----------------------------------------------------------------------

## Lunghezze delle due parti di ogni zampa, e il mezzo passo.
const LEG_UPPER := 1.45
const LEG_LOWER := 1.6
const STRIDE := 0.7
## Dove stanno le anche sul corpo e dove si piantano i piedi, per ogni zampa:
## [x anca, x piede]. Le zampe sono quattro per lato.
const LEGS := [[-0.75, -1.7], [-0.25, -0.6], [0.25, 0.6], [0.75, 1.7]]
const HIP_Z := 1.55
const FOOT_Z := 2.75
const BODY_Y := 2.1


## Un muro che cammina: il corpo, largo quanto i due binari affiancati e
## corto, sta a cavallo di entrambi; davanti una corazza a piastre con una
## fila di occhi, sopra le insegne, due pinze grandi davanti. Otto zampe
## piantano le punte ai lati dei binari. Guarda -x.
static func ragno(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var b := k.group(root, Vector3(0, BODY_Y, 0))
	# Il corpo: una cassa bassa e larga, arrotondata, col ventre scuro.
	k.loft(b, [[Kit.rrect(1.5, 3.0, 0.5), -0.5], [Kit.rrect(1.8, 3.4, 0.6), -0.2], [Kit.rrect(1.8, 3.4, 0.6), 0.25],
		[Kit.rrect(1.5, 3.0, 0.5), 0.55], [Kit.rrect(0.9, 2.2, 0.4), 0.72]], Vector3.ZERO, SAND, 0.6, Vector3.ZERO, true, 0.0,
		Kit.RUST_DARK)
	k.loft(b, [[Kit.rrect(1.2, 2.6, 0.4), -0.62], [Kit.rrect(1.5, 3.0, 0.5), -0.5]], Vector3.ZERO, SAND_DARK, 0.6)
	# La corazza davanti: piastre in fila con le strisce, e gli occhi.
	for i in 5:
		var z := -1.36 + i * 0.68
		k.box(b, Vector3(0.12, 0.86, 0.62), Vector3(-0.92, 0.0, z), SAND, 0.6, Vector3(0, 0, -0.15), 0.0, Kit.RUST_DARK)
		k.box(b, Vector3(0.13, 0.08, 0.62), Vector3(-0.93, -0.26, z), Kit.CORAL, 0.3, Vector3(0, 0, -0.15))
		k.box(b, Vector3(0.13, 0.04, 0.62), Vector3(-0.93, -0.18, z), Kit.CREAM, 0.3, Vector3(0, 0, -0.15))
	var eyes: Array = []
	for z: float in [-0.6, -0.2, 0.2, 0.6]:
		k.lathe(b, [Vector2(0.04, 0.0), Vector2(0.09, 0.04), Vector2(0.09, 0.08)], Vector3(-0.99, 0.18, z), Kit.IRON, 0.3, FORWARD, 10)
		eyes.append(k.lathe(b, [Vector2(0.07, 0.0), Vector2(0.07, 0.01)], Vector3(-1.07, 0.18, z), Kit.CORAL, 0.0, FORWARD, 10, 1.0))
	var eye_glow := k.glow(b, Vector3(-1.3, 0.2, 0.3), 1.6, Kit.CORAL, 0.35)
	# Sopra: la cupola col boccaporto, le strisce, i corrimano, le insegne.
	k.lathe(b, [Vector2(0.7, 0.0), Vector2(0.66, 0.16), Vector2(0.48, 0.3), Vector2(0.06, 0.36)], Vector3(0.1, 0.7, 0), SAND, 0.6,
		Vector3.ZERO, 14, 0.0, Kit.RUST_DARK)
	k.cyl(b, 0.18, 0.06, Vector3(0.1, 1.07, 0), SAND_DARK, 0.4, Vector3.ZERO, -1.0, 10)
	for z: float in [-0.9, 0.9]:
		k.box(b, Vector3(1.4, 0.03, 0.12), Vector3(0.0, 0.72, z), Kit.CORAL, 0.3)
		k.box(b, Vector3(1.4, 0.03, 0.05), Vector3(0.0, 0.73, z + signf(z) * 0.1), Kit.CREAM, 0.3)
		k.tube(b, Models.arc(Vector3(-0.3, 0.6, z * 1.6), Vector3(0.3, 0.6, z * 1.6), Vector3(0, 0.18, 0), 5), 0.025, Vector3.ZERO, Kit.STEEL, 0.3, 4)
	for z: float in [-0.5, 0.5]:
		k.box(b, Vector3(0.04, 0.7, 0.04), Vector3(0.55, 1.05, z), Kit.IRON, 0.3)
		k.box(b, Vector3(0.03, 0.46, 0.34), Vector3(0.55, 1.36, z), Kit.CREAM, 0.3)
		k.cyl(b, 0.1, 0.02, Vector3(0.53, 1.38, z), Kit.NAVY, 0.0, Kit.X_AXIS, -1.0, 10)
		k.box(b, Vector3(0.02, 0.04, 0.3), Vector3(0.53, 1.18, z), Kit.CORAL, 0.0)
	# Sotto: due ganci da rottamaio che pendono, la catena.
	for z: float in [-0.4, 0.4]:
		k.tube(b, PackedVector3Array([Vector3(0.2, -0.6, z), Vector3(0.24, -1.0, z), Vector3(0.12, -1.1, z), Vector3(0.04, -1.0, z)]), 0.04,
			Vector3.ZERO, Kit.IRON, 0.4, 5)
	# Le zampe: anca sul corpo, coscia e stinco che si piegano, la punta a pinza.
	var legs: Array = []
	for side: float in [-1.0, 1.0]:
		for i in LEGS.size():
			var spec: Array = LEGS[i]
			var hip := Vector3(float(spec[0]), -0.1, side * HIP_Z)
			k.cyl(b, 0.2, 0.3, hip, Kit.STEEL_DARK, 0.4, Kit.Z_AXIS, -1.0, 10)
			k.cyl(b, 0.12, 0.34, hip, BRASS, 0.3, Kit.Z_AXIS, -1.0, 8)
			var upper := k.group(root)
			k.box(upper, Vector3(0.26, 0.3, LEG_UPPER - 0.1), Vector3(0, 0, -LEG_UPPER / 2.0), SAND, 0.6, Vector3.ZERO, 0.0, Kit.RUST_DARK)
			k.box(upper, Vector3(0.27, 0.06, LEG_UPPER * 0.5), Vector3(0, 0.15, -LEG_UPPER * 0.55), Kit.CORAL, 0.3)
			k.cyl(upper, 0.16, 0.34, Vector3(0, 0, -LEG_UPPER), Kit.STEEL_DARK, 0.4, Kit.X_AXIS, -1.0, 10)
			var lower := k.group(root)
			k.loft(lower, [[Kit.rrect(0.24, 0.26, 0.06), 0.0], [Kit.rrect(0.18, 0.2, 0.05), LEG_LOWER * 0.7],
				[Kit.rrect(0.12, 0.14, 0.04), LEG_LOWER - 0.12]], Vector3.ZERO, SAND, 0.6, Vector3(-PI / 2.0, 0, 0), true, 0.0, Kit.RUST_DARK)
			k.box(lower, Vector3(0.2, 0.12, 0.2), Vector3(0, 0, -LEG_LOWER + 0.08), Kit.STEEL_DARK, 0.4)
			for p: float in [-0.08, 0.08]:
				k.box(lower, Vector3(0.05, 0.05, 0.16), Vector3(p, 0, -LEG_LOWER - 0.04), Kit.IRON, 0.3)
			k.tube(lower, Models.arc(Vector3(0, 0.14, -0.25), Vector3(0, 0.14, -0.6), Vector3(0, 0.12, 0), 5), 0.02, Vector3.ZERO, Kit.STEEL, 0.3, 4)
			legs.append({"upper": upper, "lower": lower, "hip": hip, "side": side, "rest": Vector3(float(spec[1]), 0.04, side * FOOT_Z),
				"phase": 0.5 * float((i + (0 if side < 0.0 else 1)) % 2)})
	# Le pinze davanti: braccio, avambraccio, ganascia fissa e ganascia che si apre.
	var claws: Array = []
	for z: float in [-1.0, 1.0]:
		var arm := k.group(b, Vector3(-0.8, -0.3, z * 0.95), Vector3(0, 0, 0.5))
		k.ball(arm, 0.2, Vector3.ZERO, Kit.STEEL_DARK, 0.4)
		k.box(arm, Vector3(0.9, 0.26, 0.26), Vector3(-0.45, 0, 0), SAND, 0.6, Vector3.ZERO, 0.0, Kit.RUST_DARK)
		var fore := k.group(arm, Vector3(-0.9, 0, 0), Vector3(0, 0, -0.45))
		k.ball(fore, 0.17, Vector3.ZERO, Kit.STEEL_DARK, 0.4)
		k.box(fore, Vector3(0.7, 0.3, 0.32), Vector3(-0.36, 0, 0), SAND, 0.6, Vector3.ZERO, 0.0, Kit.RUST_DARK)
		k.box(fore, Vector3(0.5, 0.05, 0.33), Vector3(-0.36, 0.1, 0), Kit.CREAM, 0.3)
		k.box(fore, Vector3(0.5, 0.05, 0.33), Vector3(-0.36, -0.02, 0), Kit.CORAL, 0.3)
		k.extrude(fore, PackedVector2Array([Vector2(0.0, -0.1), Vector2(-0.6, -0.06), Vector2(-0.66, 0.04), Vector2(-0.4, 0.06),
			Vector2(0.0, 0.1)]), 0.12, Vector3(-0.66, -0.1, 0), Kit.STEEL_DARK, 0.4, Vector3(PI / 2.0, 0, 0))
		for t in 4:
			k.box(fore, Vector3(0.04, 0.06, 0.1), Vector3(-0.8 - t * 0.1, -0.02, 0), Kit.STEEL, 0.2)
		var jaw := k.group(fore, Vector3(-0.66, 0.08, 0))
		k.extrude(jaw, PackedVector2Array([Vector2(0.0, -0.08), Vector2(-0.58, -0.04), Vector2(-0.64, 0.06), Vector2(-0.3, 0.1),
			Vector2(0.0, 0.08)]), 0.12, Vector3.ZERO, Kit.STEEL_DARK, 0.4, Vector3(-PI / 2.0, 0, 0))
		for t in 4:
			k.box(jaw, Vector3(0.04, 0.06, 0.1), Vector3(-0.14 - t * 0.1, -0.04, 0), Kit.STEEL, 0.2)
		claws.append({"arm": arm, "fore": fore, "jaw": jaw, "arm_rest": arm.rotation, "fore_rest": fore.rotation})
	var eye_light: OmniLight3D = k.light(b, Vector3(-1.6, 0.2, 0.0), Kit.CORAL, 2.0, 4.0)
	var d := {"root": root, "body": b, "wheels": [], "legs": legs, "claws": claws, "eyes": eyes, "eye_glow": eye_glow,
		"eye_light": eye_light, "kind": "ragno", "walk": 0.0}
	_place_legs(d, 0.0, 0.0)
	return d


## Gamba a due pezzi da "hip" a "foot": il ginocchio va in su e in fuori.
static func _reach(leg: Dictionary, hip: Vector3, foot: Vector3) -> void:
	var to := foot - hip
	var d := clampf(to.length(), absf(LEG_UPPER - LEG_LOWER) + 0.05, LEG_UPPER + LEG_LOWER - 0.02)
	var dir := to.normalized()
	var along := (LEG_UPPER * LEG_UPPER - LEG_LOWER * LEG_LOWER + d * d) / (2.0 * d)
	var lift := sqrt(maxf(LEG_UPPER * LEG_UPPER - along * along, 0.0))
	var up := (Vector3.UP - dir * dir.dot(Vector3.UP)).normalized()
	var knee := hip + dir * along + up * lift
	var upper: Node3D = leg["upper"]
	var lower: Node3D = leg["lower"]
	upper.position = hip
	upper.basis = Basis.looking_at(knee - hip, Vector3.UP)
	lower.position = knee
	lower.basis = Basis.looking_at(hip + dir * d - knee, Vector3.UP)


## Mette le zampe: "walk" è quanto hanno camminato (in passi), "lift"
## quanto si raccolgono sotto il corpo (nel salto, 0-1).
static func _place_legs(d: Dictionary, walk: float, lift: float) -> void:
	var body: Node3D = d["body"]
	for leg: Dictionary in d["legs"]:
		var rest: Vector3 = leg["rest"]
		var p := fposmod(walk + float(leg["phase"]), 1.0)
		var foot := rest
		# Appoggiata va indietro col terreno (verso +x, il corpo guarda -x);
		# poi si alza e torna avanti.
		if p < 0.6:
			foot.x += STRIDE * (p / 0.6 - 0.5) * 2.0
		else:
			var q := (p - 0.6) / 0.4
			foot.x += STRIDE * (0.5 - q) * 2.0
			foot.y += sin(q * PI) * 0.45
		var hip: Vector3 = body.transform * (leg["hip"] as Vector3)
		# Nel salto i piedi seguono il corpo e si stringono sotto.
		foot = foot.lerp(Vector3(rest.x * 0.7, hip.y - 1.6, float(leg["side"]) * (FOOT_Z - 0.6)), lift)
		_reach(leg, hip, foot)


# --- Movimenti -------------------------------------------------------------------

## Muove un nemico. "s" dice cosa sta succedendo; quello che manca vale zero:
##   time, delta   il tempo della scena e quanto ne è passato (obbligatori)
##   speed         la velocità della corsa: ruote e cingoli girano, il ragno cammina
##   charge        quanto sta caricando il colpo (0-1)
##   lunge         l'affondo del colpo (0-1)
##   recoil        il contraccolpo di un colpo subito
##   step          il ragno: verso dove cammina (-1 indietro, 1 avanti)
##   jump          il ragno: a che punto è il salto (0-1, 0 a terra)
static func animate(d: Dictionary, s: Dictionary) -> void:
	var time: float = s["time"]
	var delta: float = s["delta"]
	var speed := float(s.get("speed", 0.0))
	var charge := float(s.get("charge", 0.0))
	var lunge := float(s.get("lunge", 0.0))
	var recoil := float(s.get("recoil", 0.0))
	var spin := (4.0 + speed * 2.5) * delta if speed > 0.0 else 0.0
	match String(d.get("kind", "")):
		"granchio":
			for wheel: Node3D in d["wheels"]:
				wheel.rotate_object_local(Vector3.UP, spin)
			var shift := float(d.get("track_shift", 0.0)) - spin * float(CRAB_TRACK[3])
			d["track_shift"] = shift
			var pads: Array = d["pads"]
			var per := pads.size() / 2
			var step := track_length(CRAB_TRACK) / per
			for i in pads.size():
				var p: Array = track_point(CRAB_TRACK, shift + (i % per) * step)
				(pads[i] as Node3D).position = p[0]
				(pads[i] as Node3D).rotation.z = p[1]
			# Il guscio sobbalza; caricando alza i bracci, nel colpo li punta
			# e i tamburi girano a tutta; colpito, sbanda.
			var shell: Node3D = d["shell"]
			shell.position.y = sin(time * 11.0) * 0.012
			shell.rotation.z = -charge * 0.08 + lunge * 0.1 + sin(time * 30.0) * recoil * 0.06
			shell.rotation.x = sin(time * 27.0) * recoil * 0.05
			for i in 2:
				var arm: Node3D = d["arms"][i]
				var rest: Vector3 = d["arm_rest"][i]
				var z := -1.0 if i == 0 else 1.0
				arm.rotation = rest + Vector3(0, z * (charge * 0.3 - lunge * 0.25), -charge * 0.55 + lunge * 0.25 + sin(time * 1.7 + i) * 0.05)
				var drum: Node3D = d["drums"][i]
				drum.rotate_object_local(Vector3.UP, delta * (1.0 + charge * 8.0 + lunge * 30.0))
				var flash := lunge * (0.6 + 0.4 * sin(time * 60.0 + i * 2.0))
				(d["muzzles"][i] as MeshInstance3D).material_override.set_shader_parameter("strength", maxf(flash, 0.0) * 0.8)
			for i in 2:
				var stalk: Node3D = d["stalks"][i]
				stalk.rotation = Vector3(sin(time * 1.3 + i * 2.0) * 0.15, 0, sin(time * 2.1 + i) * 0.12 - lunge * 0.3)
		"sfera":
			for wheel: Node3D in d["wheels"]:
				wheel.rotate_object_local(Vector3.UP, -spin)
			# La palla si guarda attorno; caricando punta e alza la canna, nel
			# colpo la canna rincula e la bocca fa fuoco; colpita, ondeggia.
			var ball: Node3D = d["ball"]
			var calm := 1.0 - clampf(charge + lunge, 0.0, 1.0)
			ball.rotation.y = sin(time * 0.7) * 0.4 * calm + sin(time * 25.0) * recoil * 0.08
			ball.rotation.z = -charge * 0.06 + lunge * 0.1 + sin(time * 22.0) * recoil * 0.1
			ball.rotation.x = sin(time * 19.0) * recoil * 0.06
			(d["mount"] as Node3D).rotation.z = -charge * 0.25 + sin(time * 1.1) * 0.05 * calm
			(d["barrel"] as Node3D).position.x = lunge * 0.35
			(d["muzzle"] as MeshInstance3D).material_override.set_shader_parameter("strength", lunge * 1.2)
			(d["smoke"] as CPUParticles3D).emitting = speed > 0.0
		"ragno":
			# Cammina a passo alternato: più svelto se avanza, all'indietro se
			# indietreggia. Nel salto si raccoglie, si stacca e riatterra.
			var step := float(s.get("step", 0.0))
			var jump := float(s.get("jump", 0.0))
			var walk := float(d.get("walk", 0.0)) + delta * (speed * 0.25 + step * 1.1) * (1.0 - smoothstep(0.1, 0.25, jump))
			d["walk"] = walk
			var crouch := smoothstep(0.0, 0.18, jump) * (1.0 - smoothstep(0.18, 0.3, jump)) \
				+ smoothstep(0.78, 0.86, jump) * (1.0 - smoothstep(0.86, 1.0, jump))
			var air := smoothstep(0.2, 0.3, jump) * (1.0 - smoothstep(0.72, 0.82, jump))
			var flight := clampf((jump - 0.22) / 0.58, 0.0, 1.0)
			var height := sin(flight * PI) * 1.6 if jump > 0.22 and jump < 0.8 else 0.0
			var body: Node3D = d["body"]
			var gait := sin(fposmod(walk, 0.5) * TAU * 2.0)
			body.position = Vector3(-step * 0.12 - lunge * 0.4 + recoil * 0.3, BODY_Y + gait * 0.04 - crouch * 0.45 + height, 0)
			body.rotation = Vector3(sin(time * 23.0) * recoil * 0.04, 0, step * 0.05 + lunge * 0.12 - charge * 0.08 + air * 0.1)
			_place_legs(d, walk, air)
			# Le pinze: si aprono caricando, scattano avanti e si chiudono nel colpo.
			for i in 2:
				var claw: Dictionary = d["claws"][i]
				var arm: Node3D = claw["arm"]
				var fore: Node3D = claw["fore"]
				arm.rotation = (claw["arm_rest"] as Vector3) + Vector3(0, 0, charge * 0.4 - lunge * 0.55 + sin(time * 1.4 + i * 2.0) * 0.05)
				fore.rotation = (claw["fore_rest"] as Vector3) + Vector3(0, 0, -charge * 0.3 + lunge * 0.9)
				(claw["jaw"] as Node3D).rotation.z = -0.08 - charge * 0.55 * (1.0 - lunge) - sin(time * 3.0 + i) * 0.05 * (1.0 - charge)
