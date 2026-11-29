extends RefCounted
## Quattro mezzi nuovi su rotaia, in PROVA: non sono nel roster e non hanno
## nome, carte né statistiche (sono decisioni di Davide). Servono a vedere
## l'aspetto prima di decidere; la tavola per guardarli è proposte/mezzi.gd.
##
## Ognuno prende spunto da un'immagine di riferimento senza copiarla:
##   slitta     un muso lungo e basso che scivola sui binari su due pattini
##              magnetici, con due ugelli dietro;
##   cingolato  motore a V scoperto, due cingoli corti davanti (uno per
##              rotaia), due ruote grandi dietro, il pilota su una pedana;
##   ruotoni    due grandi ruote ad anello senza mozzo davanti, una scocca a
##              goccia, due ruote piccole dietro;
##   corazzato  una corazza a piastre snodate che finisce in coda, antenne
##              davanti e un boccaporto aperto col coperchio alzato.
##
## Sono fatti come i due mezzi di Absolute Treasure Corp. (models_atc.gd):
## guardano verso +x, il fianco che si vede negli scontri è +z, e restituiscono
## {"root", "body", "wheels", "seat"} più "rim"/"rim_wall" se il pilota
## battuto deve piegarsi sul bordo. ModelsAtc.drive li muove come gli altri;
## animate() aggiunge i movimenti di ciascuno.
## In tutti il pilota sta seduto ("seat" è il suo bacino, ModelsAtc.board) e
## si vede dal petto in su; dietro ha uno schienale.

const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")
const ModelsAtc := preload("res://scripts/models_atc.gd")

const IDS := ["slitta", "cingolato", "ruotoni", "corazzato"]
const RAIL_TOP := Models.RAIL_TOP
## Ruota attorno a z di -90°: quello che si costruisce lungo y va lungo +x.
const FORWARD := Vector3(0, 0, -PI / 2.0)
const BACKWARD := Vector3(0, 0, PI / 2.0)

const ROSE := Color("c8506e")
const ROSE_DARK := Color("7a2c48")
const OLIVE := Color("4a7a5a")
const OLIVE_DARK := Color("3c4a2e")
const BRASS := Color("b08a3e")
const SAGE := Color("5f8f86")
const SAGE_DARK := Color("3b5c58")
const ORANGE := Color("d0602a")
const SMOKE := Color("23263c")


static func build(k: Kit, parent: Node3D, id: String) -> Dictionary:
	match id:
		"atsniffer42b", "turbodiesel69":
			return ModelsAtc.vehicle(k, parent, id)
		"slitta":
			return slitta(k, parent)
		"cingolato":
			return cingolato(k, parent)
		"ruotoni":
			return ruotoni(k, parent)
		_:
			return corazzato(k, parent)


## Sezione di una carrozzeria che corre lungo x (da usare con loft e FORWARD):
## un rettangolo arrotondato tra "bottom" e "top", largo due volte "half".
static func section(bottom: float, top: float, half: float, radius: float, steps: int = 3) -> PackedVector2Array:
	var points := Kit.rrect(top - bottom, half * 2.0, minf(radius, minf(top - bottom, half * 2.0) / 2.0 - 0.001), steps)
	for i in points.size():
		points[i] += Vector2(-(top + bottom) / 2.0, 0)
	return points


## Carrozzeria lungo x: "rows" è una lista [x, bottom, top, half, radius].
static func hull(k: Kit, parent: Node3D, rows: Array, color: Color, grime: float = 0.5, grime_color: Color = Kit.RUST_DARK) -> MeshInstance3D:
	var sections: Array = []
	var x0: float = rows[0][0]
	for r: Array in rows:
		sections.append([section(r[1], r[2], r[3], r[4]), float(r[0]) - x0])
	return k.loft(parent, sections, Vector3(x0, 0, 0), color, grime, FORWARD, true, 0.0, grime_color)


## Vasca aperta in alto, vista dall'alto un rettangolo arrotondato: il posto
## del pilota. Fuori il colore del mezzo, dentro scuro, col bordo arrotolato.
static func tub(k: Kit, parent: Node3D, center: Vector3, length: float, width: float, radius: float, floor_y: float,
		top: float, color: Color, inside: Color, lip: Color) -> void:
	k.loft(parent, [[Kit.rrect(length - 0.1, width - 0.1, radius * 0.8), floor_y - 0.08], [Kit.rrect(length, width, radius), floor_y + 0.1],
		[Kit.rrect(length, width, radius), top]], center, color, 0.6, Vector3.ZERO, true, 0.0, Kit.RUST_DARK, true, false)
	k.loft(parent, [[Kit.rrect(length - 0.14, width - 0.14, radius * 0.7), floor_y], [Kit.rrect(length - 0.1, width - 0.1, radius * 0.8), top]],
		center, inside, 0.3, Vector3.ZERO, true, 0.0, Kit.NAVY, true, false)
	k.loft(parent, [[Kit.rrect(length + 0.04, width + 0.04, radius + 0.02), top - 0.05], [Kit.rrect(length + 0.06, width + 0.06, radius + 0.03), top],
		[Kit.rrect(length - 0.06, width - 0.06, radius), top + 0.02]], center, lip, 0.4, Vector3.ZERO, true, 0.0, Kit.RUST_DARK, false, false)


## Ruota da binario singola, col bordino verso l'interno: un gruppo che gira
## attorno al suo y (come quelle di Models.wheel_set).
static func rail_wheel(k: Kit, parent: Node3D, x: float, z: float, radius: float, hub: Color = Kit.YELLOW) -> Node3D:
	var s := signf(z)
	var wheel := k.group(parent, Vector3(x, RAIL_TOP + radius, z), Kit.Z_AXIS)
	k.lathe(wheel, [Vector2(radius + 0.06, -0.06 * s), Vector2(radius + 0.06, -0.035 * s), Vector2(radius, -0.03 * s),
		Vector2(radius, 0.06 * s), Vector2(radius - 0.05, 0.07 * s)] if s > 0.0
		else [Vector2(radius - 0.05, -0.07), Vector2(radius, -0.06), Vector2(radius, 0.03), Vector2(radius + 0.06, 0.035),
		Vector2(radius + 0.06, 0.06)], Vector3.ZERO, Kit.STEEL, 0.5, Vector3.ZERO, 12)
	k.lathe(wheel, [Vector2(radius * 0.4, 0.0), Vector2(radius * 0.4, 0.05 * s), Vector2(radius * 0.25, 0.08 * s)], Vector3(0, 0.03 * s, 0),
		hub, 0.5, Vector3.ZERO, 8)
	for a in 4:
		k.box(wheel, Vector3(radius * 0.8, 0.025, 0.04), Vector3(0, 0.07 * s, 0), Kit.STEEL_DARK, 0.4, Vector3(0, -a * PI / 4.0, 0))
	return wheel


# --- Slitta ------------------------------------------------------------------

## Muso lungo e basso con la griglia davanti, abitacolo aperto dietro, due
## ugelli con le alette. Non ha ruote: scivola sui binari su due pattini con
## una striscia che brilla sotto, e galleggia appena sopra le rotaie.
static func slitta(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var hover := k.group(root)
	var b := k.group(hover)
	var glows: Array = []
	# Pattini: una scarpa per rotaia, con le guance che scendono ai lati.
	var runners: Array = []
	for z: float in [-0.5, 0.5]:
		k.loft(b, [[section(0.26, 0.4, 0.13, 0.05), 0.0], [section(0.26, 0.42, 0.13, 0.05), 0.3], [section(0.26, 0.42, 0.13, 0.05), 2.4],
			[section(0.3, 0.42, 0.12, 0.05), 2.65], [section(0.36, 0.42, 0.1, 0.03), 2.78]], Vector3(-1.38, 0, z), Kit.STEEL_DARK, 0.5,
			FORWARD, true, 0.0, Kit.RUST_DARK)
		for side: float in [-1.0, 1.0]:
			k.box(b, Vector3(2.2, 0.1, 0.03), Vector3(0.0, 0.25, z + side * 0.115), Kit.IRON, 0.4)
		runners.append(k.box(b, Vector3(2.3, 0.02, 0.12), Vector3(0.0, 0.255, z), Kit.TEAL, 0.0, Vector3.ZERO, 1.0))
		k.box(b, Vector3(1.6, 0.04, 0.03), Vector3(-0.1, 0.36, z + signf(z) * 0.135), Kit.CREAM, 0.3)
	glows.append([k.glow(b, Vector3(0.6, 0.24, 0.5), 1.0, Kit.TEAL, 0.3), 0.3])
	glows.append([k.glow(b, Vector3(-0.7, 0.24, 0.5), 1.0, Kit.TEAL, 0.3), 0.3])
	# Traverse e montanti tra i pattini e lo scafo.
	for x: float in [-1.05, 1.05]:
		k.cyl(b, 0.05, 1.0, Vector3(x, 0.38, 0), Kit.IRON, 0.3, Kit.Z_AXIS)
	for x: float in [-0.75, 0.85]:
		for z: float in [-1.0, 1.0]:
			k.box(b, Vector3(0.14, 0.3, 0.08), Vector3(x, 0.52, z * 0.44), Kit.IRON, 0.3, Vector3(z * 0.25, 0, 0))
	# Sotto lo scafo: il motore scoperto, quattro cilindri in fila.
	for i in 4:
		k.cyl(b, 0.09, 0.2, Vector3(-0.55 + i * 0.34, 0.5, 0), Kit.STEEL, 0.5, Kit.Z_AXIS, -1.0, 8)
		k.cyl(b, 0.11, 0.04, Vector3(-0.55 + i * 0.34, 0.5, 0.11), Kit.IRON, 0.3, Kit.Z_AXIS, -1.0, 8)
	k.tube(b, PackedVector3Array([Vector3(-0.7, 0.5, 0.2), Vector3(0.0, 0.46, 0.26), Vector3(0.6, 0.48, 0.24), Vector3(0.9, 0.52, 0.2)]),
		0.03, Vector3.ZERO, Kit.IRON, 0.3, 5)
	# Il muso: si abbassa e si stringe verso la griglia.
	hull(k, b, [[-0.08, 0.56, 1.22, 0.62, 0.16], [0.5, 0.56, 1.22, 0.62, 0.16], [1.1, 0.58, 1.12, 0.6, 0.15],
		[1.45, 0.6, 1.02, 0.56, 0.13], [1.58, 0.64, 0.96, 0.52, 0.1], [1.62, 0.68, 0.92, 0.48, 0.08]], ROSE)
	# Griglia, con le sbarre.
	k.box(b, Vector3(0.04, 0.2, 0.62), Vector3(1.62, 0.8, 0), SMOKE, 0.2)
	for i in 6:
		k.box(b, Vector3(0.05, 0.22, 0.03), Vector3(1.64, 0.8, -0.25 + i * 0.1), Kit.STEEL, 0.4)
	for z: float in [-0.4, 0.4]:
		k.lathe(b, [Vector2(0.04, 0.0), Vector2(0.07, 0.04), Vector2(0.07, 0.06)], Vector3(1.6, 0.66, z), Kit.IRON, 0.3, FORWARD, 8)
		k.lathe(b, [Vector2(0.055, 0.0), Vector2(0.055, 0.01)], Vector3(1.66, 0.66, z), Kit.CREAM, 0.0, FORWARD, 8, 1.0)
	glows.append([k.glow(b, Vector3(1.8, 0.68, 0.4), 0.7, Kit.LAMP, 0.35), 0.35])
	# Fianchi: presa d'aria tonda, feritoie, filetto crema, e la spia.
	for z: float in [-1.0, 1.0]:
		k.cyl(b, 0.17, 0.06, Vector3(0.35, 0.88, z * 0.62), Kit.IRON, 0.3, Kit.Z_AXIS, -1.0, 12)
		k.cyl(b, 0.12, 0.08, Vector3(0.35, 0.88, z * 0.62), ROSE.darkened(0.15), 0.4, Kit.Z_AXIS, -1.0, 12)
		k.cyl(b, 0.05, 0.1, Vector3(0.35, 0.88, z * 0.62), Kit.TEAL, 0.0, Kit.Z_AXIS, -1.0, 8, 0.8)
		for i in 3:
			k.box(b, Vector3(0.16, 0.04, 0.02), Vector3(0.95 + i * 0.06, 0.82 + i * 0.07, z * 0.6), SMOKE, 0.0, Vector3(0, 0, 0.3))
		k.box(b, Vector3(1.6, 0.04, 0.02), Vector3(0.5, 1.08, z * 0.625), Kit.CREAM, 0.3)
	k.box(b, Vector3(0.1, 0.04, 0.08), Vector3(1.0, 1.15, 0), Kit.TEAL, 0.0, Vector3.ZERO, 1.0)
	# L'abitacolo: una vasca aperta dietro il muso.
	tub(k, b, Vector3(-0.72, 0, 0), 1.36, 1.24, 0.2, 0.62, 1.22, ROSE, Color("2a1a2a"), Kit.CREAM)
	k.box(b, Vector3(0.08, 0.44, 0.6), Vector3(-0.94, 1.24, 0), Kit.LEATHER, 0.5, Vector3(0, 0, 0.15), 0.0, Kit.RUST_DARK)
	# Archetto davanti al pilota, basso, col vetro.
	k.tube(b, Models.arc(Vector3(0.12, 1.2, -0.5), Vector3(0.12, 1.2, 0.5), Vector3(0.06, 0.3, 0), 8), 0.03, Vector3.ZERO, Kit.IRON, 0.3, 5)
	k.box(b, Vector3(0.03, 0.22, 0.8), Vector3(0.14, 1.32, 0), Color("6f9fb8"), 0.0, Vector3(0, 0, 0.35))
	# Ugelli dietro, con le alette.
	var nozzles: Array = []
	for z: float in [-0.34, 0.34]:
		k.lathe(b, [Vector2(0.2, 0.0), Vector2(0.23, 0.12), Vector2(0.24, 0.36), Vector2(0.2, 0.5), Vector2(0.15, 0.52)],
			Vector3(-1.35, 0.95, z), Kit.IRON, 0.4, BACKWARD, 10, 0.0, Kit.RUST_DARK)
		for i in 3:
			k.ring(b, 0.245, 0.03, Vector3(-1.45 - i * 0.12, 0.95, z), Kit.STEEL, BACKWARD)
		k.lathe(b, [Vector2(0.13, 0.0), Vector2(0.13, 0.02)], Vector3(-1.86, 0.95, z), Kit.LAMP, 0.0, BACKWARD, 10, 1.0)
		nozzles.append(k.glow(b, Vector3(-1.95, 0.95, z), 0.8, Kit.LAMP, 0.4))
		k.extrude(b, PackedVector2Array([Vector2(0.0, 0.0), Vector2(-0.55, 0.0), Vector2(-0.85, 0.5), Vector2(-0.55, 0.5)]), 0.06,
			Vector3(-1.25, 1.1, z), ROSE, 0.5, Vector3(-PI / 2.0, 0, 0))
		k.box(b, Vector3(0.3, 0.04, 0.07), Vector3(-1.8, 1.63, z), Kit.TEAL, 0.0, Vector3(0, 0, -0.0), 0.8)
	var lamps: Array = [[k.light(b, Vector3(-2.2, 1.0, 0.4), Kit.LAMP, 2.0, 3.0), 2.0], [k.light(b, Vector3(0.0, 0.1, 0.8), Kit.TEAL, 1.6, 2.5), 1.6]]
	# "rim": il bordo davanti della vasca, misurato dal bacino del pilota; il
	# muso è alla stessa altezza, quindi le braccia ci si appoggiano.
	return {"root": root, "body": b, "wheels": [], "seat": Vector3(-0.6, 1.12, 0.0), "rim": Vector3(0.65, 0.1, 0.0), "rim_wall": 0.05,
		"hover": hover, "nozzles": nozzles, "runners": runners, "glows": glows, "lamps": lamps, "kind": "slitta"}


# --- Cingolato ---------------------------------------------------------------

## Il cingolo gira attorno a due pulegge: [x dietro, x davanti, centro y, raggio].
const TRACK := [0.32, 1.42, 0.43, 0.18]
const TRACK_PADS := 22


## Dove sta una piastra del cingolo che ha fatto "s" di strada (in metri),
## e di quanto è girata. Sopra va avanti, sotto indietro.
static func track_point(s: float) -> Array:
	var xa: float = TRACK[0]
	var xb: float = TRACK[1]
	var yc: float = TRACK[2]
	var r: float = TRACK[3] + 0.03
	var run := xb - xa
	var total := run * 2.0 + TAU * r
	s = fposmod(s, total)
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


static func track_length() -> float:
	return (float(TRACK[1]) - float(TRACK[0])) * 2.0 + TAU * (float(TRACK[3]) + 0.03)


## Motore a V scoperto, cofano verde col faro tondo, manubrio, pedana per il
## pilota con un poggiaschiena basso; davanti un cingolo su ogni rotaia, dietro
## due ruote grandi sui bracci, con le catene da neve.
static func cingolato(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var wheels: Array[Node3D] = []
	var b := k.group(root)
	var pads: Array = []
	# Cingoli: pulegge, rulli, piastre e la fiancata coi bulloni.
	for z: float in [-0.5, 0.5]:
		var s := signf(z)
		for x: float in [TRACK[0], TRACK[1]]:
			var gear := k.group(b, Vector3(x, TRACK[2], z), Kit.Z_AXIS)
			k.extrude(gear, Kit.gear_outline(TRACK[3], 10, 0.05), 0.12, Vector3.ZERO, Color("4f8a76"), 0.5, Vector3(PI / 2.0, 0, 0))
			k.cyl(gear, 0.07, 0.2, Vector3.ZERO, Kit.IRON, 0.3, Vector3.ZERO, -1.0, 8)
			wheels.append(gear)
		for i in 3:
			wheels.append(rail_wheel(k, b, 0.6 + i * 0.27, z, 0.1, Color("4f8a76")))
		var holder := k.group(b, Vector3(0, 0, z))
		for i in TRACK_PADS:
			var pad := k.box(holder, Vector3(0.11, 0.045, 0.28), Vector3.ZERO, Kit.IRON, 0.5)
			k.box(pad, Vector3(0.03, 0.03, 0.26), Vector3(0, 0.03, 0), Kit.STEEL_DARK, 0.4)
			pads.append(pad)
		k.box(b, Vector3(1.1, 0.2, 0.04), Vector3(0.87, 0.43, z + s * 0.17), Kit.LEATHER, 0.7, Vector3.ZERO, 0.0, Kit.RUST_DARK)
		for i in 5:
			k.cyl(b, 0.025, 0.03, Vector3(0.43 + i * 0.22, 0.43, z + s * 0.19), BRASS, 0.3, Kit.Z_AXIS, -1.0, 6)
		# Il maniglione davanti a ogni cingolo.
		k.tube(b, PackedVector3Array([Vector3(1.3, 0.62, z + s * 0.12), Vector3(1.66, 0.66, z + s * 0.12), Vector3(1.74, 0.82, z + s * 0.12),
			Vector3(1.74, 1.06, z + s * 0.12), Vector3(1.66, 1.12, z + s * 0.08), Vector3(1.4, 1.0, z)]), 0.035, Vector3.ZERO, Kit.STEEL, 0.6, 6)
	# Telaio: due longheroni dai cingoli alle ruote di dietro.
	for z: float in [-0.3, 0.3]:
		k.tube(b, PackedVector3Array([Vector3(1.5, 0.66, z), Vector3(0.2, 0.68, z), Vector3(-0.6, 0.76, z), Vector3(-1.0, 0.82, z * 1.3)]),
			0.045, Vector3.ZERO, Kit.IRON, 0.4, 6)
	k.cyl(b, 0.05, 1.1, Vector3(0.88, 0.62, 0), Kit.IRON, 0.3, Kit.Z_AXIS)
	# Il motore a V: blocco, due bancate inclinate, collettori curvi. Trema.
	var motor := k.group(b)
	k.box(motor, Vector3(1.0, 0.3, 0.42), Vector3(0.62, 0.8, 0), Kit.IRON, 0.6)
	for side: float in [-1.0, 1.0]:
		k.box(motor, Vector3(0.96, 0.2, 0.22), Vector3(0.62, 1.0, side * 0.2), Kit.STEEL_DARK, 0.6, Vector3(side * 0.55, 0, 0))
		for i in 4:
			var x := 0.3 + i * 0.22
			k.cyl(motor, 0.06, 0.08, Vector3(x, 1.08, side * 0.28), BRASS, 0.4, Vector3(side * 0.55, 0, 0), -1.0, 8)
			k.tube(motor, PackedVector3Array([Vector3(x, 1.02, side * 0.32), Vector3(x + 0.02, 0.98, side * 0.44), Vector3(x - 0.04, 0.86, side * 0.48),
				Vector3(x - 0.14, 0.76, side * 0.46)]), 0.035, Vector3.ZERO, Kit.STEEL, 0.6, 6)
		k.cyl(motor, 0.05, 0.9, Vector3(0.6, 0.76, side * 0.46), Kit.STEEL, 0.6, Kit.X_AXIS, -1.0, 6)
	for i in 4:
		k.box(motor, Vector3(0.03, 0.14, 0.4), Vector3(0.32 + i * 0.2, 0.7, 0), Kit.STEEL_DARK, 0.4)
	# Il cofano davanti, col faro tondo e i fori.
	hull(k, b, [[0.84, 0.92, 1.18, 0.34, 0.16], [1.0, 0.86, 1.34, 0.4, 0.22], [1.38, 0.86, 1.34, 0.4, 0.22], [1.48, 0.88, 1.3, 0.36, 0.2]],
		OLIVE, 0.8, Kit.RUST)
	k.ring(b, 0.2, 0.05, Vector3(1.49, 1.1, 0), Kit.CREAM, BACKWARD, 0.0, 0.4)
	k.cyl(b, 0.16, 0.04, Vector3(1.49, 1.1, 0), Kit.CREAM, 0.0, BACKWARD, -1.0, 12, 1.0)
	var glows: Array = [[k.glow(b, Vector3(1.75, 1.1, 0.2), 1.1, Kit.LAMP, 0.45), 0.45]]
	for z: float in [-1.0, 1.0]:
		for p: Vector2 in [Vector2(1.08, 1.12), Vector2(1.2, 1.02), Vector2(1.24, 1.18), Vector2(1.34, 1.08)]:
			k.cyl(b, 0.025, 0.02, Vector3(p.x, p.y, z * 0.4), SMOKE, 0.0, Kit.Z_AXIS, -1.0, 6)
	# Serbatoio tra cofano e pilota, col tappo.
	k.blob(b, [[0.42, 0.04, 0.04, 0.0, 0.0], [0.46, 0.18, 0.2, 0.0, 0.0], [0.8, 0.22, 0.24, 0.0, 0.0], [0.86, 0.06, 0.06, 0.0, 0.0]],
		Vector3(0, 1.08, 0), OLIVE, 0.7, FORWARD, 10, 0.0, Kit.RUST)
	k.cyl(b, 0.05, 0.06, Vector3(0.62, 1.32, 0), BRASS, 0.3)
	# Manubrio alto, con le manopole di cuoio.
	for z: float in [-1.0, 1.0]:
		k.tube(b, PackedVector3Array([Vector3(0.4, 1.22, z * 0.12), Vector3(0.36, 1.5, z * 0.16), Vector3(0.28, 1.68, z * 0.28),
			Vector3(0.16, 1.74, z * 0.36)]), 0.03, Vector3.ZERO, Kit.STEEL, 0.5, 6)
		k.cyl(b, 0.04, 0.16, Vector3(0.12, 1.74, z * 0.4), Kit.LEATHER, 0.4, Kit.Z_AXIS, -1.0, 6)
	# Pedana a strisce gialle per i piedi, sella di cuoio su un montante, e lo
	# schienale alto sul roll-bar. Chi ha le gambe corte resta coi piedi a
	# penzoloni sopra la pedana.
	k.box(b, Vector3(1.1, 0.06, 0.8), Vector3(-0.42, 0.82, 0), Kit.STEEL_DARK, 0.6)
	for i in 5:
		k.box(b, Vector3(0.1, 0.02, 0.78), Vector3(-0.86 + i * 0.22, 0.86, 0), Kit.YELLOW, 0.5, Vector3(0, 0.5, 0))
	k.cyl(b, 0.06, 0.46, Vector3(-0.7, 1.08, 0), Kit.IRON, 0.3)
	k.box(b, Vector3(0.46, 0.1, 0.5), Vector3(-0.7, 1.33, 0), Kit.LEATHER, 0.6, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	for i in 4:
		k.box(b, Vector3(0.44, 0.02, 0.03), Vector3(-0.7, 1.385, -0.18 + i * 0.12), Kit.WOOD_DARK, 0.3)
	for z: float in [-0.3, 0.3]:
		k.tube(b, PackedVector3Array([Vector3(-0.9, 0.84, z), Vector3(-1.0, 1.4, z), Vector3(-1.04, 2.0, z)]), 0.035, Vector3.ZERO, Kit.STEEL, 0.5, 6)
	k.tube(b, Models.arc(Vector3(-1.04, 2.0, -0.3), Vector3(-1.04, 2.0, 0.3), Vector3(0, 0.12, 0), 8), 0.035, Vector3.ZERO, Kit.STEEL, 0.5, 6)
	for i in 3:
		k.box(b, Vector3(0.08, 0.12, 0.54), Vector3(-0.99, 1.48 + i * 0.14, 0), Kit.LEATHER, 0.6, Vector3(0, 0, 0.08), 0.0, Kit.RUST_DARK)
	# Bracci e ruote grandi di dietro, con le catene e l'ammortizzatore.
	var rear_r := 0.42
	for z: float in [-0.5, 0.5]:
		var s := signf(z)
		k.tube(b, PackedVector3Array([Vector3(-0.6, 0.78, z * 0.6), Vector3(-1.0, 0.72, z * 0.9), Vector3(-1.3, RAIL_TOP + rear_r, z + s * 0.12)]),
			0.05, Vector3.ZERO, Kit.IRON, 0.4, 6)
		k.tube(b, PackedVector3Array([Vector3(-0.9, 1.0, z * 0.7), Vector3(-1.1, 0.86, z * 0.9), Vector3(-1.22, 0.7, z * 0.95)]), 0.03, Vector3.ZERO,
			Kit.YELLOW, 0.4, 6)
		var wheel := rail_wheel(k, b, -1.3, z, rear_r, BRASS)
		for a in 6:
			var ang := a * TAU / 6.0
			k.box(wheel, Vector3(0.03, 0.18, 0.03), Vector3(cos(ang) * (rear_r + 0.01), 0.0, sin(ang) * (rear_r + 0.01)), Kit.IRON, 0.4,
				Vector3(0, -ang, 0))
		wheels.append(wheel)
	k.cyl(b, 0.05, 1.2, Vector3(-1.3, RAIL_TOP + rear_r, 0), Kit.IRON, 0.3, Kit.Z_AXIS)
	var lamps: Array = [[k.light(b, Vector3(2.0, 1.2, 0.4), Kit.LAMP, 2.5, 4.0), 2.5]]
	# Nessun bordo: battuto, il pilota si accascia sulla sella e si vede.
	return {"root": root, "body": b, "wheels": wheels, "seat": Vector3(-0.66, 1.43, 0.0), "pads": pads, "motor": motor,
		"glows": glows, "lamps": lamps, "kind": "cingolato"}


# --- Ruotoni -----------------------------------------------------------------

const BIG_R := 0.62
const BIG_X := 0.92


## Davanti due grandi ruote ad anello senza mozzo, una per rotaia, mosse da
## una cinghia; in mezzo una scocca a goccia con l'abitacolo aperto e un
## parabrezza basso; dietro, su un braccio lungo, due ruote piccole.
static func ruotoni(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var wheels: Array[Node3D] = []
	var b := k.group(root)
	var pod := k.group(b)
	# Le ruote grandi: gomma, fascia bianca, filo d'ottone, bulloni.
	for z: float in [-0.56, 0.56]:
		var s := signf(z)
		var ring := k.group(b, Vector3(BIG_X, RAIL_TOP + BIG_R, z), Kit.Z_AXIS)
		k.ring(ring, BIG_R, 0.1, Vector3.ZERO, Kit.RUBBER, Vector3.ZERO, 0.0, 0.3)
		k.ring(ring, BIG_R - 0.08, 0.05, Vector3(0, 0.0, 0), Kit.CREAM, Vector3.ZERO, 0.0, 0.3)
		k.ring(ring, BIG_R - 0.12, 0.02, Vector3(0, 0.0, 0), BRASS)
		for a in 8:
			var ang := a * TAU / 8.0
			k.box(ring, Vector3(0.05, 0.06, 0.05), Vector3(cos(ang) * (BIG_R - 0.1), 0.03 * s, sin(ang) * (BIG_R - 0.1)), Kit.IRON, 0.3)
		wheels.append(ring)
		# Il bordino che tiene la ruota sulla rotaia.
		k.ring(ring, BIG_R + 0.02, 0.03, Vector3(0, -0.05 * s, 0), Kit.STEEL)
		# Dentro l'anello: la staffa con le pulegge e la cinghia.
		var y0 := RAIL_TOP + BIG_R
		k.extrude(b, PackedVector2Array([Vector2(-0.36, -0.3), Vector2(0.1, -0.46), Vector2(0.4, -0.3), Vector2(0.3, -0.2),
			Vector2(-0.3, -0.22)]), 0.05, Vector3(BIG_X, y0, z - s * 0.08), SAGE_DARK, 0.6, Vector3(PI / 2.0, 0, 0))
		for p: Vector2 in [Vector2(0.14, -0.48), Vector2(-0.3, -0.36), Vector2(0.38, -0.3)]:
			var pulley := k.group(b, Vector3(BIG_X + p.x, y0 + p.y, z - s * 0.02), Kit.Z_AXIS)
			k.lathe(pulley, [Vector2(0.06, -0.04), Vector2(0.08, -0.03), Vector2(0.08, 0.03), Vector2(0.06, 0.04)], Vector3.ZERO, BRASS, 0.4,
				Vector3.ZERO, 8)
			k.box(pulley, Vector3(0.12, 0.09, 0.02), Vector3.ZERO, Kit.IRON)
			wheels.append(pulley)
		k.tube(b, PackedVector3Array([Vector3(BIG_X - 0.3, y0 - 0.28, z - s * 0.02), Vector3(BIG_X + 0.14, y0 - 0.4, z - s * 0.02),
			Vector3(BIG_X + 0.42, y0 - 0.24, z - s * 0.02), Vector3(BIG_X + 0.18, y0 - 0.56, z - s * 0.02), Vector3(BIG_X - 0.32, y0 - 0.44, z - s * 0.02),
			Vector3(BIG_X - 0.3, y0 - 0.28, z - s * 0.02)]), 0.018, Vector3.ZERO, Kit.CORAL, 0.2, 4)
		# Parafango sopra, a fascia.
		for i in 9:
			var a := lerpf(0.35, 2.0, i / 8.0)
			k.box(b, Vector3(0.2, 0.04, 0.2), Vector3(BIG_X + cos(a) * (BIG_R + 0.12), y0 + sin(a) * (BIG_R + 0.12), z), SAGE, 0.6,
				Vector3(0, 0, a - PI / 2.0), 0.0, Kit.RUST_DARK)
		k.box(b, Vector3(0.08, 0.06, 0.24), Vector3(BIG_X + cos(2.0) * (BIG_R + 0.12) - 0.02, y0 + sin(2.0) * (BIG_R + 0.12) - 0.05, z),
			Kit.CREAM, 0.3, Vector3(0, 0, 0.4))
	# Trave lunga sotto, dalle ruote grandi a quelle piccole, col cavo rosso.
	for z: float in [-0.26, 0.26]:
		k.box(b, Vector3(2.5, 0.1, 0.1), Vector3(-0.3, 0.52, z), Kit.STEEL_DARK, 0.6)
	k.tube(b, PackedVector3Array([Vector3(0.7, 0.62, 0.32), Vector3(0.0, 0.6, 0.34), Vector3(-0.8, 0.58, 0.32), Vector3(-1.3, 0.54, 0.3)]),
		0.025, Vector3.ZERO, Kit.CORAL, 0.2, 5)
	k.box(b, Vector3(0.2, 0.18, 1.0), Vector3(BIG_X, 0.6, 0), Kit.STEEL_DARK, 0.6)
	# I quattro fari davanti, tra le ruote.
	var glows: Array = []
	k.box(b, Vector3(0.08, 0.36, 0.5), Vector3(BIG_X + 0.2, 0.92, 0), Kit.IRON, 0.4)
	for p: Vector2 in [Vector2(-0.12, 1.02), Vector2(0.12, 1.02), Vector2(-0.16, 0.8), Vector2(0.16, 0.8)]:
		k.lathe(b, [Vector2(0.03, 0.0), Vector2(0.08, 0.06), Vector2(0.08, 0.12)], Vector3(BIG_X + 0.22, p.y, p.x), Kit.STEEL, 0.3, FORWARD, 8)
		k.lathe(b, [Vector2(0.065, 0.0), Vector2(0.065, 0.01)], Vector3(BIG_X + 0.34, p.y, p.x), Kit.CREAM, 0.0, FORWARD, 8, 1.0)
	glows.append([k.glow(b, Vector3(BIG_X + 0.5, 0.92, 0.2), 1.1, Kit.LAMP, 0.4), 0.4])
	# La scocca: davanti l'abitacolo aperto, dietro la coda a goccia.
	tub(k, pod, Vector3(0.05, 0, 0), 0.96, 0.76, 0.3, 0.56, 1.2, SAGE, Color("1e2a30"), Kit.CREAM)
	k.box(pod, Vector3(0.08, 0.42, 0.5), Vector3(-0.36, 1.24, 0), Kit.LEATHER, 0.5, Vector3(0, 0, 0.15), 0.0, Kit.RUST_DARK)
	hull(k, pod, [[-1.32, 0.86, 0.94, 0.06, 0.03], [-1.22, 0.68, 1.12, 0.22, 0.14], [-0.96, 0.58, 1.26, 0.34, 0.2], [-0.6, 0.54, 1.3, 0.38, 0.22],
		[-0.42, 0.54, 1.26, 0.38, 0.2]], SAGE, 0.5)
	hull(k, pod, [[0.5, 0.56, 1.14, 0.36, 0.18], [0.66, 0.6, 1.04, 0.3, 0.16], [0.74, 0.68, 0.94, 0.2, 0.1]], SAGE, 0.5)
	# Fascia lucida e la linea della portiera.
	for z: float in [-1.0, 1.0]:
		k.box(b, Vector3(0.9, 0.03, 0.02), Vector3(-0.8, 1.12, z * 0.37), Kit.CREAM, 0.2, Vector3(0, 0, -0.08))
		k.box(b, Vector3(0.03, 0.5, 0.02), Vector3(-0.36, 0.84, z * 0.385), SAGE_DARK, 0.2)
	k.box(pod, Vector3(0.16, 0.05, 0.03), Vector3(-0.9, 0.96, 0.385), BRASS, 0.2)
	# Parabrezza basso.
	k.tube(pod, Models.arc(Vector3(0.5, 1.2, -0.3), Vector3(0.5, 1.2, 0.3), Vector3(-0.04, 0.24, 0), 8), 0.025, Vector3.ZERO, Kit.STEEL, 0.3, 5)
	k.box(pod, Vector3(0.03, 0.2, 0.56), Vector3(0.5, 1.3, 0), Color("6f9fb8"), 0.0, Vector3(0, 0, 0.3))
	# Dietro: il braccio lungo e le ruote piccole.
	for z: float in [-0.5, 0.5]:
		wheels.append(rail_wheel(k, b, -1.5, z, 0.22, BRASS))
		k.ring(b, 0.27, 0.04, Vector3(-1.5, RAIL_TOP + 0.22, z), SAGE, Kit.Z_AXIS, 0.0, 0.5)
	k.cyl(b, 0.04, 1.1, Vector3(-1.5, RAIL_TOP + 0.22, 0), Kit.IRON, 0.3, Kit.Z_AXIS)
	k.tube(b, PackedVector3Array([Vector3(-1.0, 0.56, 0), Vector3(-1.3, 0.5, 0), Vector3(-1.5, RAIL_TOP + 0.22, 0)]), 0.05, Vector3.ZERO,
		Kit.STEEL_DARK, 0.5, 6)
	k.box(b, Vector3(0.1, 0.24, 0.9), Vector3(-1.78, 0.5, 0), Kit.RUST, 0.5)
	var lamps: Array = [[k.light(b, Vector3(1.8, 1.0, 0.5), Kit.LAMP, 2.5, 4.0), 2.5]]
	# Battuto si piega fuori dal fianco che si vede: sotto, la parete è alta.
	return {"root": root, "body": b, "wheels": wheels, "seat": Vector3(-0.1, 1.1, 0.0), "rim": Vector3(0.0, 0.1, 0.38), "rim_wall": 0.7,
		"pod": pod, "glows": glows, "lamps": lamps, "kind": "ruotoni"}


# --- Corazzato ---------------------------------------------------------------

## Una testa tonda con due occhi-faro e le antenne, il boccaporto aperto col
## coperchio alzato in avanti, e dietro cinque piastre snodate che scendono
## fino alla coda a ventaglio. Quattro ruote, con i parafanghi a guscio.
static func corazzato(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var wheels := Models.wheel_set(k, root, [-0.86, 0.86], 0.27)
	var b := k.group(root)
	var glows: Array = []
	for z: float in [-0.4, 0.4]:
		k.loft(b, [[Kit.rrect(2.6, 0.14, 0.04, 2), 0.6], [Kit.rrect(2.6, 0.14, 0.04, 2), 0.72]], Vector3(-0.1, 0, z), Kit.IRON, 0.4)
	# Parafanghi a guscio sulle ruote davanti.
	for z: float in [-1.0, 1.0]:
		k.blob(b, [[0.0, 0.06, 0.06, 0.0, 0.0], [0.08, 0.28, 0.12, 0.0, 0.0], [0.42, 0.34, 0.14, 0.0, 0.0], [0.6, 0.3, 0.12, 0.0, 0.0],
			[0.66, 0.1, 0.06, 0.0, 0.0]], Vector3(0.86, 0.58, z * 0.66), ORANGE, 0.6, Vector3(z * 0.25, 0, 0), 10, 0.0, Kit.RUST_DARK)
		k.box(b, Vector3(0.3, 0.06, 0.06), Vector3(0.86, 0.96, z * 0.8), SMOKE, 0.2)
	# La testa.
	hull(k, b, [[0.82, 0.62, 1.3, 0.62, 0.26], [1.1, 0.62, 1.26, 0.58, 0.26], [1.36, 0.66, 1.12, 0.48, 0.22], [1.5, 0.72, 1.0, 0.36, 0.14],
		[1.56, 0.78, 0.92, 0.24, 0.08]], ORANGE, 0.5)
	k.loft(b, [[section(0.7, 1.08, 0.36, 0.14), 0.0], [section(0.76, 1.02, 0.26, 0.1), 0.1]], Vector3(1.42, 0, 0), SMOKE, 0.2, FORWARD)
	for z: float in [-0.3, 0.3]:
		k.lathe(b, [Vector2(0.06, 0.0), Vector2(0.11, 0.04), Vector2(0.11, 0.08)], Vector3(1.38, 0.82, z), Kit.IRON, 0.3, FORWARD, 10)
		k.lathe(b, [Vector2(0.09, 0.0), Vector2(0.09, 0.02)], Vector3(1.45, 0.82, z), Kit.CREAM, 0.0, FORWARD, 10, 1.0)
		k.lathe(b, [Vector2(0.035, 0.0), Vector2(0.035, 0.02)], Vector3(1.46, 0.82, z), Kit.NAVY, 0.0, FORWARD, 6)
	glows.append([k.glow(b, Vector3(1.7, 0.82, 0.3), 1.0, Kit.LAMP, 0.4), 0.4])
	# Le antenne: due lunghe e due corte, ciascuna su un perno che si muove.
	var antennae: Array = []
	for a: Array in [[0.2, 1.6, 0.0], [-0.2, 1.6, 0.0], [0.34, 0.9, -0.35], [-0.34, 0.9, -0.35]]:
		var stalk := k.group(b, Vector3(1.38, 1.08, float(a[0])), Vector3(0, 0, -1.25 + float(a[2])))
		var length: float = a[1]
		k.cyl(stalk, 0.04, 0.12, Vector3(0, 0.04, 0), Kit.IRON, 0.3, Vector3.ZERO, -1.0, 6)
		k.tube(stalk, PackedVector3Array([Vector3(0, 0, 0), Vector3(0.02, length * 0.5, signf(float(a[0])) * 0.06),
			Vector3(0.1, length, signf(float(a[0])) * 0.14)]), [0.03, 0.022, 0.012], Vector3.ZERO, SMOKE, 0.2, 5)
		antennae.append(stalk)
	# Il boccaporto: la vasca del pilota, e il coperchio aperto all'indietro,
	# appoggiato sopra le piastre perché non copra il pilota.
	tub(k, b, Vector3(0.32, 0, 0), 1.0, 1.24, 0.36, 0.68, 1.32, ORANGE, Color("4a4e5c"), SMOKE)
	for i in 4:
		k.box(b, Vector3(0.04, 0.5, 0.04), Vector3(-0.1 + i * 0.28, 1.0, -0.56), Color("6a6e7c"), 0.3)
	var lid := k.group(b, Vector3(-0.17, 1.33, 0), Vector3(0, 0, -0.42))
	hull(k, lid, [[-0.8, 0.0, 0.08, 0.5, 0.04], [-0.72, 0.0, 0.14, 0.58, 0.07], [-0.08, 0.0, 0.14, 0.58, 0.07], [0.0, 0.0, 0.08, 0.5, 0.04]],
		ORANGE, 0.5)
	for i in 3:
		k.box(lid, Vector3(0.06, 0.04, 0.9), Vector3(-0.64 + i * 0.24, -0.01, 0), Color("6a6e7c"), 0.3)
	k.box(lid, Vector3(0.12, 0.08, 0.24), Vector3(-0.72, -0.04, 0), Kit.IRON, 0.3)
	k.cyl(b, 0.05, 0.9, Vector3(-0.17, 1.33, 0), Kit.IRON, 0.3, Kit.Z_AXIS)
	k.box(b, Vector3(0.08, 0.42, 0.6), Vector3(-0.04, 1.4, 0), Kit.LEATHER, 0.5, Vector3(0, 0, 0.15), 0.0, Kit.RUST_DARK)
	# Le piastre snodate: ognuna su un perno, più bassa e stretta della prima.
	var plates: Array = []
	var parent_plate := b
	var at := Vector3(-0.16, 0.66, 0)
	for i in 5:
		var plate := k.group(parent_plate, at)
		var top := 1.3 - i * 0.1
		var half := 0.64 - i * 0.05
		var bottom := 0.66 + i * 0.03
		hull(k, plate, [[-0.36, bottom - 0.66, top - 0.66 - 0.04, half - 0.02, 0.3], [-0.3, bottom - 0.66, top - 0.66, half, 0.32],
			[0.02, bottom - 0.66, top - 0.66, half, 0.32], [0.06, bottom - 0.66, top - 0.66 - 0.06, half - 0.03, 0.3]], ORANGE, 0.5)
		for z: float in [-1.0, 1.0]:
			k.box(plate, Vector3(0.34, 0.05, 0.02), Vector3(-0.15, top - 0.66 - 0.22, z * (half - 0.01)), Kit.CREAM, 0.3)
			k.box(plate, Vector3(0.08, 0.14, 0.04), Vector3(-0.15, bottom - 0.66 + 0.06, z * (half - 0.02)), SMOKE, 0.2)
		k.box(plate, Vector3(0.36, 0.03, 0.2), Vector3(-0.15, top - 0.66 + 0.01, 0), Kit.CREAM, 0.3)
		plates.append(plate)
		parent_plate = plate
		at = Vector3(-0.3, 0.0, 0)
	# La coda a ventaglio, attaccata all'ultima piastra.
	for f: Array in [[0.0, 0.0], [0.28, 0.5], [-0.28, -0.5]]:
		k.extrude(parent_plate, PackedVector2Array([Vector2(0.0, -0.08), Vector2(-0.42, -0.16), Vector2(-0.5, 0.0), Vector2(-0.42, 0.16),
			Vector2(0.0, 0.08)]), 0.05, Vector3(-0.3, 0.28, float(f[0])), ORANGE.darkened(0.1), 0.6, Vector3(0, float(f[1]), -0.5))
	# Sotto, il silenziatore col tubo d'ottone.
	k.lathe(b, [Vector2(0.06, -0.4), Vector2(0.11, -0.34), Vector2(0.11, 0.3), Vector2(0.05, 0.4)], Vector3(-0.55, 0.62, 0.7), SMOKE, 0.4,
		Kit.X_AXIS, 10)
	k.tube(b, PackedVector3Array([Vector3(0.2, 0.7, 0.5), Vector3(0.0, 0.56, 0.62), Vector3(-0.2, 0.6, 0.7)]), 0.03, Vector3.ZERO, BRASS, 0.4, 6)
	# La matricola sul fianco del boccaporto.
	k.box(b, Vector3(0.44, 0.2, 0.02), Vector3(0.3, 1.0, 0.63), Kit.CREAM, 0.4)
	for mark: Array in [[0.16, 0.16], [0.26, 0.1], [0.36, 0.16], [0.44, 0.06]]:
		k.box(b, Vector3(0.05, mark[1], 0.02), Vector3(mark[0], 1.0, 0.645), Kit.NAVY)
	var lamps: Array = [[k.light(b, Vector3(1.9, 0.9, 0.5), Kit.LAMP, 2.5, 4.0), 2.5]]
	# Battuto si piega fuori dal fianco che si vede.
	return {"root": root, "body": b, "wheels": wheels, "seat": Vector3(0.3, 1.22, 0.0), "rim": Vector3(0.0, 0.1, 0.62), "rim_wall": 0.6,
		"lid": lid, "lid_rest": lid.rotation.z, "plates": plates, "antennae": antennae, "glows": glows, "lamps": lamps, "kind": "corazzato"}


# --- Movimenti ---------------------------------------------------------------

## Da chiamare dopo ModelsAtc.drive, con lo stesso "s": aggiunge i movimenti
## di ciascuno dei quattro mezzi.
static func animate(d: Dictionary, s: Dictionary) -> void:
	var time: float = s["time"]
	var delta: float = s["delta"]
	var speed := float(s.get("speed", 0.0))
	var swing := float(s.get("swing", 0.0))
	var wind := maxf(-swing, 0.0)
	var strike := clampf(swing, 0.0, 2.0) / 2.0
	var recoil := float(s.get("recoil", 0.0))
	var guard := float(s.get("guard", 0.0))
	var turbo := minf(float(s.get("turbo", 0.0)), 3.0) / 3.0
	var down := float(s.get("down", 0.0))
	var alive := 1.0 - smoothstep(0.0, 0.35, down)
	var rolling := bool(s.get("rolling", false))
	match String(d.get("kind", "")):
		"slitta":
			# Galleggia sopra le rotaie e ondeggia piano; battuta ci si posa.
			# Gli ugelli seguono la spinta: velocità, Turbo, e la vampata del colpo.
			var hover: Node3D = d["hover"]
			hover.position.y = (0.04 + sin(time * 2.3) * 0.02 - guard * 0.02) * alive - (1.0 - alive) * 0.03
			hover.rotation.x = sin(time * 1.7) * 0.012 * alive
			var thrust := (0.6 + minf(speed, 10.0) * 0.06 + turbo * 0.8 + strike * 1.2 - wind * 0.4) * alive
			for glow: MeshInstance3D in d["nozzles"]:
				glow.scale = Vector3.ONE * (0.5 + thrust * 0.5) * (1.0 + sin(time * 31.0 + glow.position.z * 7.0) * 0.12)
				(glow.material_override as ShaderMaterial).set_shader_parameter("strength", 0.2 + thrust * 0.3)
		"cingolato":
			# I cingoli scorrono con le ruote; il motore trema coi giri.
			var shift := float(d.get("track_shift", 0.0))
			if rolling:
				shift += (4.0 + speed * 2.5) * delta * float(TRACK[3]) * alive
			d["track_shift"] = shift
			var pads: Array = d["pads"]
			var per := pads.size() / 2
			var step := track_length() / per
			for i in pads.size():
				var p: Array = track_point(shift + (i % per) * step)
				var pad: Node3D = pads[i]
				pad.position = p[0]
				pad.rotation.z = p[1]
			var rpm := (1.0 + speed * 0.1 + turbo + strike * 1.2) * alive
			(d["motor"] as Node3D).position = Vector3(sin(time * 43.0) * 0.004, sin(time * 39.0) * 0.008, 0) * rpm
		"ruotoni":
			# La scocca si inclina indietro con la spinta e in avanti nel colpo.
			var pod: Node3D = d["pod"]
			pod.rotation.z = (minf(speed, 10.0) * 0.006 + turbo * 0.05 + wind * 0.06 - strike * 0.05) * alive - (1.0 - alive) * 0.06
			pod.rotation.x = sin(time * 2.6) * 0.015 * alive + sin(time * 30.0) * recoil * 0.05
		"corazzato":
			# Le piastre ondeggiano una dopo l'altra; nel colpo la coda scatta
			# in su, in guardia si raccoglie sotto, battuto si affloscia. Le
			# antenne tastano l'aria e frustano quando è colpito.
			var plates: Array = d["plates"]
			for i in plates.size():
				var plate: Node3D = plates[i]
				plate.rotation.z = (sin(time * 2.4 - i * 0.7) * 0.025 + wind * 0.05 - strike * 0.12 * (i + 1) / 5.0 + guard * 0.12
					+ recoil * 0.06) * alive + (1.0 - alive) * 0.1
			var antennae: Array = d["antennae"]
			for i in antennae.size():
				var stalk: Node3D = antennae[i]
				var base := -1.25 + (0.0 if i < 2 else -0.35)
				stalk.rotation.z = base + (sin(time * 1.9 + i) * 0.08 + strike * 0.4 + guard * 0.3) * alive \
					+ sin(time * 40.0 + i) * recoil * 0.3 - (1.0 - alive) * 0.5
				stalk.rotation.x = sin(time * 1.3 + i * 2.0) * 0.1 * alive
			(d["lid"] as Node3D).rotation.z = float(d["lid_rest"]) + sin(time * 25.0) * recoil * 0.05 + (1.0 - alive) * 0.25
