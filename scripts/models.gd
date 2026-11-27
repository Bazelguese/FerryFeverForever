extends RefCounted
## I modelli, costruiti a codice con i mattoni di kit.gd.
## Tutti guardano verso +x (il nemico viene poi girato) e hanno l'origine a terra.
## Aspetto e dettagli sono PROPOSTE visive, non decisioni di design.

const Kit := preload("res://scripts/kit.gd")

const RAIL_TOP := 0.22


# --- Lavoratore ------------------------------------------------------------

## Minatore con maschera, zaino con bombola e un ceppo spezzato alla caviglia.
static func worker(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	for z: float in [-0.13, 0.13]:
		k.box(root, Vector3(0.3, 0.16, 0.18), Vector3(0.04, 0.08, z), Kit.RUBBER)
		k.box(root, Vector3(0.18, 0.5, 0.18), Vector3(0, 0.45, z), Kit.CLOTH_DARK, 0.35)
		k.box(root, Vector3(0.21, 0.14, 0.2), Vector3(0.03, 0.47, z), Kit.LEATHER, 0.3)
	# Ceppo da schiavo, con la catena spezzata.
	k.cyl(root, 0.12, 0.07, Vector3(0, 0.22, 0.13), Kit.IRON, 0.4)
	for i in 3:
		k.box(root, Vector3(0.09, 0.05, 0.06), Vector3(-0.16 - i * 0.1, 0.06 + (0.1 if i == 0 else 0.0), 0.2 + i * 0.03),
			Kit.IRON, 0.4, Vector3(0, i * 0.5, 0.4 if i == 0 else 0.0))

	k.box(root, Vector3(0.32, 0.13, 0.44), Vector3(0, 0.76, 0), Kit.LEATHER, 0.2)
	k.box(root, Vector3(0.14, 0.18, 0.12), Vector3(0.06, 0.7, 0.26), Kit.LEATHER.darkened(0.2))
	k.box(root, Vector3(0.1, 0.1, 0.06), Vector3(0.17, 0.76, 0), Kit.GOLD)
	k.box(root, Vector3(0.3, 0.5, 0.44), Vector3(0, 1.08, 0), Kit.CLOTH, 0.4)
	k.box(root, Vector3(0.05, 0.56, 0.08), Vector3(0.16, 1.08, 0.11), Kit.LEATHER, 0.0, Vector3(0.35, 0, 0))
	k.box(root, Vector3(0.05, 0.56, 0.08), Vector3(0.16, 1.08, -0.11), Kit.LEATHER, 0.0, Vector3(-0.35, 0, 0))
	k.box(root, Vector3(0.06, 0.2, 0.26), Vector3(0.17, 1.16, 0), Kit.STEEL_DARK, 0.5)
	# Zaino, bombola e coperta arrotolata.
	k.box(root, Vector3(0.22, 0.46, 0.38), Vector3(-0.26, 1.1, 0), Kit.RUST, 0.5, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	k.cyl(root, 0.09, 0.52, Vector3(-0.42, 1.12, 0.09), Kit.YELLOW, 0.55)
	k.cyl(root, 0.05, 0.08, Vector3(-0.42, 1.42, 0.09), Kit.IRON)
	k.cyl(root, 0.1, 0.44, Vector3(-0.27, 1.4, 0), Kit.CLOTH_DARK, 0.3, Kit.Z_AXIS)
	k.box(root, Vector3(0.05, 0.05, 0.3), Vector3(-0.22, 1.44, 0.2), Kit.RUBBER, 0.0, Vector3(0, 0.9, 0))
	# Sciarpa rossa.
	k.box(root, Vector3(0.34, 0.11, 0.42), Vector3(0.01, 1.37, 0), Kit.CORAL, 0.3, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	k.box(root, Vector3(0.08, 0.34, 0.14), Vector3(-0.14, 1.2, -0.2), Kit.CORAL, 0.3, Vector3(0, 0, -0.3), 0.0, Kit.RUST_DARK)
	# Testa, maschera, occhiali.
	k.ball(root, 0.17, Vector3(0.02, 1.53, 0), Kit.SKIN)
	k.box(root, Vector3(0.14, 0.17, 0.22), Vector3(0.15, 1.47, 0), Kit.IRON, 0.3)
	k.cyl(root, 0.06, 0.12, Vector3(0.2, 1.4, 0.12), Kit.STEEL_DARK, 0.4, Vector3(0.7, 0, 1.0))
	k.cyl(root, 0.06, 0.12, Vector3(0.2, 1.4, -0.12), Kit.STEEL_DARK, 0.4, Vector3(-0.7, 0, 1.0))
	for z: float in [-0.075, 0.075]:
		k.cyl(root, 0.058, 0.06, Vector3(0.17, 1.57, z), Kit.IRON, 0.0, Kit.X_AXIS)
		k.cyl(root, 0.042, 0.07, Vector3(0.175, 1.57, z), Color("ffd070"), 0.0, Kit.X_AXIS, -1.0, 8, 1.0)
	# Elmetto con lampada.
	k.cyl(root, 0.2, 0.13, Vector3(0, 1.67, 0), Kit.YELLOW, 0.5, Vector3.ZERO, 0.16)
	k.box(root, Vector3(0.52, 0.04, 0.46), Vector3(0.04, 1.61, 0), Kit.YELLOW, 0.5)
	k.box(root, Vector3(0.09, 0.09, 0.11), Vector3(0.21, 1.69, 0), Kit.CREAM, 0.0, Vector3.ZERO, 1.0)
	k.glow(root, Vector3(0.36, 1.69, 0), 0.8, Kit.LAMP, 0.5)
	# Braccio sinistro lungo il fianco.
	k.box(root, Vector3(0.2, 0.12, 0.2), Vector3(0, 1.3, -0.3), Kit.STEEL_DARK, 0.5)
	k.box(root, Vector3(0.13, 0.34, 0.13), Vector3(0, 1.1, -0.3), Kit.CLOTH, 0.4)
	k.box(root, Vector3(0.12, 0.3, 0.12), Vector3(0.08, 0.84, -0.3), Kit.CLOTH, 0.4, Vector3(0, 0, 0.5))
	k.box(root, Vector3(0.14, 0.14, 0.14), Vector3(0.17, 0.7, -0.3), Kit.RUBBER)
	# Braccio destro col piccone: ruota per colpire.
	var arm := k.group(root, Vector3(0.02, 1.28, 0.31))
	k.box(arm, Vector3(0.2, 0.12, 0.2), Vector3(0, 0.02, 0), Kit.STEEL_DARK, 0.5)
	k.box(arm, Vector3(0.13, 0.46, 0.13), Vector3(0, 0.22, 0), Kit.CLOTH, 0.4)
	k.box(arm, Vector3(0.15, 0.15, 0.15), Vector3(0, 0.48, 0), Kit.RUBBER)
	k.cyl(arm, 0.04, 1.05, Vector3(0, 0.8, 0.02), Kit.WOOD, 0.3)
	k.box(arm, Vector3(0.1, 0.16, 0.1), Vector3(0, 0.6, 0.02), Kit.LEATHER)
	k.box(arm, Vector3(0.22, 0.13, 0.11), Vector3(0, 1.3, 0.02), Kit.STEEL, 0.5)
	k.box(arm, Vector3(0.3, 0.09, 0.09), Vector3(0.22, 1.27, 0.02), Kit.STEEL, 0.5, Vector3(0, 0, -0.35))
	k.box(arm, Vector3(0.18, 0.06, 0.07), Vector3(0.42, 1.18, 0.02), Kit.CREAM, 0.0, Vector3(0, 0, -0.7))
	k.box(arm, Vector3(0.3, 0.09, 0.09), Vector3(-0.22, 1.27, 0.02), Kit.STEEL, 0.5, Vector3(0, 0, 0.35))
	k.box(arm, Vector3(0.18, 0.06, 0.07), Vector3(-0.42, 1.18, 0.02), Kit.CREAM, 0.0, Vector3(0, 0, 0.7))
	return {"root": root, "arm": arm}


# --- Carrello --------------------------------------------------------------

## Ruote da rotaia tornite (con bordino, mozzo e razze), assi e balestre curve.
static func wheel_set(k: Kit, parent: Node3D, xs: Array, radius: float) -> Array[Node3D]:
	var wheels: Array[Node3D] = []
	for wx: float in xs:
		k.cyl(parent, 0.055, 1.16, Vector3(wx, RAIL_TOP + radius, 0), Kit.IRON, 0.3, Kit.Z_AXIS)
		for wz: float in [-0.5, 0.5]:
			var s := signf(wz)
			var wheel := k.group(parent, Vector3(wx, RAIL_TOP + radius, wz), Kit.Z_AXIS)
			# Il bordino sta verso l'interno del binario.
			k.lathe(wheel, [Vector2(radius + 0.07, -0.07 * s), Vector2(radius + 0.07, -0.04 * s),
				Vector2(radius, -0.035 * s), Vector2(radius, 0.06 * s), Vector2(radius - 0.05, 0.07 * s)] if s > 0.0
				else [Vector2(radius - 0.05, -0.07), Vector2(radius, -0.06), Vector2(radius, 0.035),
				Vector2(radius + 0.07, 0.04), Vector2(radius + 0.07, 0.07)], Vector3.ZERO, Kit.STEEL, 0.5, Vector3.ZERO, 14)
			k.lathe(wheel, [Vector2(radius - 0.06, 0.0), Vector2(radius - 0.06, 0.02)], Vector3(0, 0.055 * s, 0),
				Kit.IRON, 0.3, Vector3.ZERO, 14)
			k.lathe(wheel, [Vector2(0.11, -0.02), Vector2(0.11, 0.06), Vector2(0.06, 0.1)] if s > 0.0
				else [Vector2(0.06, -0.1), Vector2(0.11, -0.06), Vector2(0.11, 0.02)], Vector3(0, 0.06 * s, 0),
				Kit.YELLOW, 0.5, Vector3.ZERO, 8)
			for a in 5:
				k.box(wheel, Vector3(radius * 0.86, 0.03, 0.05), Vector3(cos(a * TAU / 5.0) * radius * 0.5, 0.08 * s,
					sin(a * TAU / 5.0) * radius * 0.5), Kit.STEEL_DARK, 0.4, Vector3(0, -a * TAU / 5.0, 0))
			wheels.append(wheel)
			# Balestra: tre foglie curve, una sopra l'altra.
			for leaf in 3:
				var span := 0.34 - leaf * 0.08
				var path := PackedVector3Array()
				for i in 7:
					var t := i / 6.0
					path.append(Vector3(wx + lerpf(-span, span, t), RAIL_TOP + radius + 0.3 - sin(t * PI) * 0.1 - leaf * 0.035, wz * 1.2))
				k.tube(parent, path, 0.022, Vector3.ZERO, Kit.IRON, 0.3, 4)
			k.box(parent, Vector3(0.16, 0.22, 0.1), Vector3(wx, RAIL_TOP + radius + 0.04, wz * 1.2), Kit.RUST, 0.4)
	return wheels


## Fila di chiodi lungo un contorno.
static func rivets(k: Kit, parent: Node3D, outline: PackedVector2Array, y: float, every: int, color: Color) -> void:
	for i in range(0, outline.size(), every):
		k.box(parent, Vector3(0.05, 0.05, 0.05), Vector3(outline[i].x, y, outline[i].y), color)


## Carrello da miniera: cassone svasato con bordo arrotolato, fasce e toppe.
## "body" è la parte che ondeggia.
static func cart(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var wheels := wheel_set(k, root, [-0.68, 0.68], 0.3)
	var b := k.group(root)
	# Telaio.
	for z: float in [-0.44, 0.44]:
		k.loft(b, [[Kit.rrect(2.5, 0.16, 0.04, 2), 0.66], [Kit.rrect(2.5, 0.16, 0.04, 2), 0.8]], Vector3(0, 0, z), Kit.IRON, 0.4)
	for x: float in [-1.1, 0, 1.1]:
		k.box(b, Vector3(0.14, 0.12, 1.0), Vector3(x, 0.73, 0), Kit.IRON, 0.4)
	# Respingenti torniti, gancio e catena.
	for x: float in [-1.0, 1.0]:
		k.box(b, Vector3(0.1, 0.26, 1.1), Vector3(x * 1.26, 0.78, 0), Kit.RUST, 0.5, Vector3.ZERO, 0.0, Kit.RUST_DARK)
		for z: float in [-0.36, 0.36]:
			k.lathe(b, [Vector2(0.05, 0.0), Vector2(0.05, 0.14), Vector2(0.13, 0.16), Vector2(0.13, 0.2), Vector2(0.08, 0.22)],
				Vector3(x * 1.3, 0.78, z), Kit.STEEL_DARK, 0.4, Vector3(0, 0, -x * PI / 2.0), 10)
	k.tube(b, PackedVector3Array([Vector3(1.3, 0.7, 0), Vector3(1.5, 0.7, 0), Vector3(1.6, 0.74, 0), Vector3(1.62, 0.84, 0),
		Vector3(1.54, 0.9, 0)]), 0.035, Vector3.ZERO, Kit.IRON, 0.3)
	for i in 5:
		k.ring(b, 0.07, 0.022, Vector3(-1.4 - 0.02 * i, 0.7 - i * 0.1, 0.02 * (i % 2)), Kit.IRON,
			Vector3(PI / 2.0, 0, 0) if i % 2 == 0 else Vector3(PI / 2.0, PI / 2.0, 0), 0.0, 0.4)

	# Cassone: fondo stretto, bocca larga, bordo arrotolato, interno cavo.
	k.loft(b, [[Kit.rrect(1.5, 0.82, 0.1), 0.84], [Kit.rrect(2.0, 1.2, 0.14), 1.7], [Kit.rrect(2.14, 1.34, 0.16), 1.72],
		[Kit.rrect(2.16, 1.36, 0.16), 1.78], [Kit.rrect(2.12, 1.32, 0.16), 1.83], [Kit.rrect(1.92, 1.12, 0.12), 1.83]],
		Vector3.ZERO, Kit.YELLOW, 0.8, Vector3.ZERO, true, 0.0, Kit.RUST, true, false)
	k.loft(b, [[Kit.rrect(1.5, 0.8, 0.08), 1.0], [Kit.rrect(1.92, 1.12, 0.12), 1.83]], Vector3.ZERO, Color("3a2416"), 0.5,
		Vector3.ZERO, true, 0.0, Kit.NAVY, true, false)
	# Fasce di rinforzo che seguono la svasatura, con i chiodi.
	for band: Array in [[0.9, 0.16, Kit.CORAL], [1.28, 0.08, Kit.RUST], [1.58, 0.08, Kit.RUST]]:
		var y: float = band[0]
		var t0 := (y - 0.84) / 0.86
		var t1 := (y + float(band[1]) - 0.84) / 0.86
		var low := Kit.rrect(lerpf(1.5, 2.0, t0) + 0.05, lerpf(0.82, 1.2, t0) + 0.05, 0.12)
		var high := Kit.rrect(lerpf(1.5, 2.0, t1) + 0.05, lerpf(0.82, 1.2, t1) + 0.05, 0.12)
		k.loft(b, [[low, y], [high, y + float(band[1])]], Vector3.ZERO, band[2], 0.6, Vector3.ZERO, true, 0.0, Kit.RUST_DARK, false, false)
		if band[1] < 0.1:
			rivets(k, b, Kit.rrect(lerpf(1.5, 2.0, t0) + 0.1, lerpf(0.82, 1.2, t0) + 0.1, 0.12, 6), y + 0.04, 2, Kit.CREAM)
	rivets(k, b, Kit.rrect(2.2, 1.4, 0.16, 6), 1.75, 2, Kit.CREAM)
	# Toppe e matricola sul fianco.
	k.box(b, Vector3(0.44, 0.3, 0.04), Vector3(-0.6, 1.44, 0.57), Kit.STEEL_DARK, 0.5, Vector3(-0.22, 0, 0.05))
	k.box(b, Vector3(0.3, 0.22, 0.04), Vector3(0.1, 1.14, 0.5), Kit.RUST, 0.3, Vector3(-0.22, 0, -0.1), 0.0, Kit.RUST_DARK)
	k.box(b, Vector3(0.22, 0.05, 0.03), Vector3(0.62, 1.52, 0.6), Kit.NAVY, 0.0, Vector3(-0.22, 0, 0))
	k.box(b, Vector3(0.05, 0.28, 0.03), Vector3(0.7, 1.4, 0.58), Kit.NAVY, 0.0, Vector3(-0.22, 0, -0.25))
	# Freno: leva, settore dentato, volantino.
	k.extrude(b, Kit.gear_outline(0.2, 10, 0.05), 0.05, Vector3(-1.0, 1.0, 0.62), Kit.IRON, 0.4, Kit.Z_AXIS)
	k.box(b, Vector3(0.05, 1.0, 0.05), Vector3(-1.1, 1.46, 0.66), Kit.IRON, 0.0, Vector3(0, 0, 0.22))
	k.ball(b, 0.08, Vector3(-1.21, 1.96, 0.66), Kit.CORAL)
	k.ring(b, 0.17, 0.03, Vector3(0.9, 1.2, 0.68), Kit.CORAL, Kit.Z_AXIS, 0.0, 0.5)
	for a in 3:
		k.box(b, Vector3(0.3, 0.03, 0.03), Vector3(0.9, 1.2, 0.68), Kit.IRON, 0.0, Vector3(0, 0, a * PI / 3.0))
	# Lanterna appesa a un palo ricurvo.
	var hook := PackedVector3Array()
	for i in 9:
		var t := i / 8.0
		hook.append(Vector3(0.96 + sin(t * PI * 0.6) * 0.36 * t, 1.8 + t * 1.25 - t * t * 0.3, -0.6))
	k.tube(b, hook, 0.03, Vector3.ZERO, Kit.IRON, 0.3)
	var lamp_at := hook[8] + Vector3(0, -0.32, 0)
	k.box(b, Vector3(0.02, 0.18, 0.02), lamp_at + Vector3(0, 0.24, 0), Kit.IRON)
	k.lathe(b, [Vector2(0.03, 0.14), Vector2(0.12, 0.1), Vector2(0.1, 0.08)], lamp_at, Kit.IRON, 0.3, Vector3.ZERO, 8)
	k.lathe(b, [Vector2(0.07, -0.1), Vector2(0.09, 0.0), Vector2(0.07, 0.08)], lamp_at, Kit.LAMP, 0.0, Vector3.ZERO, 8, 1.0)
	k.lathe(b, [Vector2(0.1, -0.14), Vector2(0.1, -0.1), Vector2(0.06, -0.1)], lamp_at, Kit.IRON, 0.3, Vector3.ZERO, 8)
	k.glow(b, lamp_at + Vector3(0, 0, 0.2), 1.6, Kit.LAMP, 0.5)
	k.light(b, lamp_at + Vector3(0.1, -0.1, 0.4), Kit.LAMP, 5.0, 5.5)
	# Faro tornito sul davanti.
	k.lathe(b, [Vector2(0.06, 0.0), Vector2(0.14, 0.06), Vector2(0.15, 0.12)], Vector3(0.98, 1.3, 0), Kit.IRON, 0.3,
		Vector3(0, 0, -PI / 2.0 - 0.25), 10)
	k.lathe(b, [Vector2(0.12, 0.0), Vector2(0.12, 0.02)], Vector3(1.09, 1.33, 0), Kit.CREAM, 0.0, Vector3(0, 0, -PI / 2.0 - 0.25), 10, 1.0)
	# Carico: cristalli, cassa, corda, pala.
	for c: Array in [[-0.66, 0.7, 0.2, 0.25], [-0.4, 1.0, -0.12, -0.2], [-0.7, 0.5, -0.3, 0.5],
			[-0.24, 0.56, 0.3, -0.45], [-0.86, 0.4, -0.02, 0.6], [-0.5, 0.44, 0.4, 0.7]]:
		k.crystal(b, 0.13, c[1], Vector3(c[0], 1.74 + c[1] * 0.38, c[2]), Vector3(c[3], 0.4, c[3] * 0.6))
	k.glow(b, Vector3(-0.5, 2.05, 0.1), 1.9, Kit.TEAL, 0.3)
	k.light(b, Vector3(-0.5, 2.4, 0.2), Kit.TEAL, 2.5, 3.0)
	k.box(b, Vector3(0.42, 0.3, 0.38), Vector3(0.04, 1.84, -0.32), Kit.WOOD, 0.3, Vector3(0, 0.2, 0.05), 0.0, Kit.WOOD_DARK)
	k.box(b, Vector3(0.44, 0.05, 0.08), Vector3(0.04, 1.9, -0.32), Kit.IRON, 0.0, Vector3(0, 0.2, 0.05))
	for i in 3:
		k.ring(b, 0.15 - i * 0.012, 0.035, Vector3(-0.92, 1.86 + i * 0.05, -0.36), Kit.LEATHER, Vector3.ZERO, 0.0, 0.3)
	k.cyl(b, 0.028, 0.95, Vector3(-0.86, 2.14, 0.4), Kit.WOOD, 0.0, Vector3(0.2, 0, 0.3))
	k.extrude(b, PackedVector2Array([Vector2(-0.1, -0.14), Vector2(0.1, -0.14), Vector2(0.12, 0.06), Vector2(0.0, 0.16), Vector2(-0.12, 0.06)]),
		0.025, Vector3(-1.0, 2.62, 0.5), Kit.STEEL, 0.6, Vector3(PI / 2.0 + 0.2, 0, 0.3))
	return {"root": root, "body": b, "wheels": wheels}


# --- Trivella (nemico segnaposto su rotaia) --------------------------------

## Macchina da scavo abbandonata: caldaia a fasce, cabina, riduttore con gli
## ingranaggi a vista, punta elicoidale. Invasa da cristalli. Guarda -x.
static func drill(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var wheels := wheel_set(k, root, [-0.85, 0.0, 0.85], 0.26)
	var e := k.group(root)
	for z: float in [-0.46, 0.46]:
		k.loft(e, [[Kit.rrect(2.9, 0.18, 0.04, 2), 0.6], [Kit.rrect(2.9, 0.18, 0.04, 2), 0.76]], Vector3(0, 0, z), Kit.IRON, 0.4)
	# Gonne corazzate a strisce di pericolo.
	for z: float in [-0.76, 0.76]:
		k.box(e, Vector3(2.5, 0.4, 0.06), Vector3(0.1, 0.6, z), Kit.IRON, 0.5)
		for i in 7:
			k.box(e, Vector3(0.16, 0.42, 0.07), Vector3(-0.95 + i * 0.35, 0.6, z), Kit.YELLOW, 0.6, Vector3(0, 0, 0.5))
	# Vomere a lamelle.
	for i in 5:
		k.box(e, Vector3(0.08, 0.5, 1.3 - i * 0.16), Vector3(-1.4 - i * 0.12, 0.42 - i * 0.03, 0), Kit.RUST, 0.5,
			Vector3(0, 0, -0.5), 0.0, Kit.RUST_DARK)
	# Caldaia: corpo tornito con le fasce e le selle.
	var boiler := k.group(e, Vector3(0.0, 1.52, 0), Kit.X_AXIS)
	k.lathe(boiler, [Vector2(0.56, -1.3), Vector2(0.72, -1.2), Vector2(0.72, 1.05), Vector2(0.8, 1.06), Vector2(0.8, 1.2),
		Vector2(0.7, 1.22)], Vector3.ZERO, Kit.STEEL_DARK, 0.8, Vector3.ZERO, 16)
	for y: float in [-0.9, -0.3, 0.3, 0.8]:
		k.lathe(boiler, [Vector2(0.745, 0.0), Vector2(0.745, 0.08)], Vector3(0, y, 0), Kit.YELLOW, 0.7, Vector3.ZERO, 16)
	for a in 10:
		k.cyl(boiler, 0.045, 0.1, Vector3(cos(a * TAU / 10.0) * 0.7, 1.24, sin(a * TAU / 10.0) * 0.7), Kit.CREAM, 0.0, Vector3.ZERO, -1.0, 5)
	for x: float in [-0.7, 0.5]:
		k.box(e, Vector3(0.24, 0.3, 1.1), Vector3(x, 0.88, 0), Kit.IRON, 0.4)
	# Cabina col tetto bombato.
	k.loft(e, [[Kit.rrect(1.0, 1.5, 0.1), 0.78], [Kit.rrect(1.0, 1.5, 0.1), 2.5]], Vector3(1.2, 0, 0), Kit.STEEL_DARK, 0.75)
	k.loft(e, [[Kit.rrect(1.24, 1.7, 0.14), 2.5], [Kit.rrect(1.2, 1.64, 0.14), 2.6], [Kit.rrect(0.9, 1.2, 0.2), 2.74]],
		Vector3(1.2, 0, 0), Kit.CORAL, 0.75, Vector3.ZERO, true, 0.0, Kit.RUST_DARK)
	k.box(e, Vector3(0.06, 0.24, 1.0), Vector3(0.69, 2.14, 0), Kit.CORAL, 0.0, Vector3.ZERO, 1.0)
	k.box(e, Vector3(0.6, 0.24, 0.06), Vector3(1.2, 2.14, 0.76), Kit.CORAL, 0.0, Vector3.ZERO, 1.0)
	k.box(e, Vector3(0.5, 0.7, 0.05), Vector3(1.2, 1.3, 0.77), Kit.IRON, 0.5)
	k.cyl(e, 0.03, 0.4, Vector3(1.0, 1.3, 0.8), Kit.CREAM, 0.0)
	# Manometro.
	k.lathe(e, [Vector2(0.15, 0.0), Vector2(0.15, 0.05), Vector2(0.12, 0.06)], Vector3(0.5, 1.5, 0.7), Kit.GOLD, 0.4, Kit.Z_AXIS, 10)
	k.lathe(e, [Vector2(0.11, 0.0), Vector2(0.11, 0.015)], Vector3(0.5, 1.5, 0.762), Kit.CREAM, 0.0, Kit.Z_AXIS, 10)
	k.box(e, Vector3(0.1, 0.02, 0.02), Vector3(0.53, 1.53, 0.78), Kit.CORAL, 0.0, Vector3(0, 0, 0.8))
	# Duomo, ciminiere svasate, tubo con le curve e volantino.
	k.lathe(e, [Vector2(0.26, 0.0), Vector2(0.26, 0.2), Vector2(0.2, 0.32), Vector2(0.06, 0.38)], Vector3(-0.2, 2.2, 0), Kit.YELLOW, 0.7)
	k.lathe(e, [Vector2(0.17, 0.0), Vector2(0.15, 0.9), Vector2(0.22, 1.1), Vector2(0.25, 1.14), Vector2(0.2, 1.16)],
		Vector3(0.45, 2.2, -0.15), Kit.IRON, 0.5)
	k.lathe(e, [Vector2(0.11, 0.0), Vector2(0.1, 0.55), Vector2(0.15, 0.68), Vector2(0.12, 0.7)], Vector3(0.15, 2.2, 0.25), Kit.IRON, 0.5, Vector3.ZERO, 8)
	k.tube(e, PackedVector3Array([Vector3(-0.2, 2.5, 0.2), Vector3(-0.2, 2.56, 0.5), Vector3(-0.2, 2.3, 0.78), Vector3(-0.3, 1.9, 0.84),
		Vector3(-0.9, 1.84, 0.84), Vector3(-1.2, 1.84, 0.7)]), 0.06, Vector3.ZERO, Kit.YELLOW, 0.6, 6)
	k.ring(e, 0.14, 0.03, Vector3(-0.6, 1.84, 0.94), Kit.CORAL, Kit.Z_AXIS, 0.0, 0.4)
	k.box(e, Vector3(0.26, 0.03, 0.03), Vector3(-0.6, 1.84, 0.94), Kit.IRON)
	k.box(e, Vector3(0.03, 0.26, 0.03), Vector3(-0.6, 1.84, 0.94), Kit.IRON)
	# Ingranaggi a vista sul fianco: girano.
	k.box(e, Vector3(1.3, 0.7, 0.05), Vector3(0.1, 1.12, 0.74), Kit.IRON, 0.5)
	var gears: Array = []
	for g: Array in [[-0.2, 1.16, 0.34, 12, Kit.YELLOW, 1.0], [0.3, 1.26, 0.2, 7, Kit.CORAL, -12.0 / 7.0], [0.62, 1.04, 0.2, 7, Kit.STEEL, 12.0 / 7.0]]:
		var gear := k.extrude(e, Kit.gear_outline(g[2], g[3], 0.07), 0.08, Vector3(g[0], g[1], 0.8), g[4], 0.6, Kit.Z_AXIS)
		k.cyl(gear, 0.07, 0.12, Vector3.ZERO, Kit.IRON)
		gears.append({"node": gear, "ratio": g[5]})
	# Pistoni laterali.
	for z: float in [-0.84, 0.84]:
		k.lathe(e, [Vector2(0.11, 0.0), Vector2(0.11, 0.5), Vector2(0.09, 0.52)], Vector3(-0.7, 0.98, z), Kit.STEEL_DARK, 0.5, Kit.X_AXIS, 8)
		k.cyl(e, 0.035, 0.7, Vector3(-1.4, 0.98, z), Kit.CREAM, 0.0, Kit.X_AXIS)
	# Occhio: alloggiamento tornito, palpebra, lente che cambia colore.
	k.lathe(e, [Vector2(0.4, 0.0), Vector2(0.4, 0.12), Vector2(0.34, 0.18), Vector2(0.3, 0.12)], Vector3(-0.75, 1.72, 0.52), Kit.IRON, 0.4,
		Vector3(PI / 2.0 - 0.3, 0, 0), 12)
	k.ring(e, 0.4, 0.06, Vector3(-0.75, 1.76, 0.66), Kit.YELLOW, Vector3(PI / 2.0 - 0.3, 0, 0), 0.0, 0.6)
	var eyes: Array = [k.ball(e, 0.26, Vector3(-0.75, 1.75, 0.62), Kit.CORAL, 0.0, 1.0)]
	for z: float in [-0.32, 0.0, 0.32]:
		eyes.append(k.lathe(e, [Vector2(0.08, 0.0), Vector2(0.1, 0.06)], Vector3(-1.26, 2.14 - absf(z) * 0.3, z), Kit.CORAL, 0.0, Kit.X_AXIS, 8, 1.0))
	k.box(e, Vector3(0.1, 0.3, 0.06), Vector3(-0.82, 1.82, 0.9), Kit.NAVY, 0.0, Vector3(-0.3, 0, 0))
	k.box(e, Vector3(0.66, 0.08, 0.26), Vector3(-0.75, 2.1, 0.66), Kit.IRON, 0.4, Vector3(-0.3, 0, 0.1))
	var eye_glow := k.glow(e, Vector3(-0.75, 1.8, 1.1), 2.0, Kit.CORAL, 0.35)
	var eye_light := k.light(e, Vector3(-0.9, 1.8, 1.4), Kit.CORAL, 3.0, 3.5)
	# Riduttore e punta elicoidale.
	k.lathe(boiler, [Vector2(0.84, 1.22), Vector2(0.84, 1.34), Vector2(0.7, 1.4), Vector2(0.7, 1.56), Vector2(0.78, 1.58),
		Vector2(0.78, 1.66), Vector2(0.6, 1.7)], Vector3.ZERO, Kit.IRON, 0.5, Vector3.ZERO, 16)
	k.lathe(boiler, [Vector2(0.86, 1.25), Vector2(0.86, 1.31)], Vector3.ZERO, Kit.YELLOW, 0.6, Vector3.ZERO, 16)
	var pivot := k.group(e, Vector3(-2.72, 1.52, 0), Kit.X_AXIS)
	var cone := k.lathe(pivot, [Vector2(0.62, -1.0), Vector2(0.58, -0.6), Vector2(0.46, -0.1), Vector2(0.3, 0.4),
		Vector2(0.14, 0.8), Vector2(0.02, 1.05)], Vector3.ZERO, Color("9aa6cf"), 0.45, Vector3.ZERO, 12)
	var spiral := PackedVector3Array()
	var radii: Array = []
	for i in 56:
		var t := i / 55.0
		# Raggio della punta a questa altezza, più un filo per restare in rilievo.
		var y := -1.0 + 2.05 * t
		var r := 0.04
		for q: Array in [[-1.0, 0.62, -0.6, 0.58], [-0.6, 0.58, -0.1, 0.46], [-0.1, 0.46, 0.4, 0.3], [0.4, 0.3, 0.8, 0.14], [0.8, 0.14, 1.05, 0.02]]:
			if y >= float(q[0]) and y <= float(q[2]):
				r = lerpf(q[1], q[3], (y - float(q[0])) / (float(q[2]) - float(q[0]))) + 0.03
		var a := t * TAU * 4.5
		spiral.append(Vector3(cos(a) * r, -1.0 + 2.0 * t, sin(a) * r))
		radii.append(lerpf(0.075, 0.02, t))
	k.tube(cone, spiral, radii, Vector3.ZERO, Kit.STEEL_DARK, 0.3, 5)
	# Il pianeta dentro il metallo: cristalli, cavi che pulsano.
	for c: Array in [[1.2, 3.0, 0.3, 0.7, -0.4], [1.5, 2.8, 0.56, 0.5, -0.9], [0.9, 2.86, -0.2, 0.5, 0.3],
			[1.62, 2.3, 0.7, 0.44, -1.2], [0.9, 2.0, 0.76, 0.4, -1.3], [-0.2, 2.26, -0.66, 0.5, 0.9]]:
		k.crystal(e, 0.15, c[3], Vector3(c[0], c[1], c[2]), Vector3(-c[4], 0, c[4] * 0.5))
	for cable: Array in [[1.2, 2.6, 0.7, -0.4, 2.1, 0.74], [1.5, 2.3, 0.78, 0.4, 1.0, 0.8]]:
		var path := PackedVector3Array()
		for i in 8:
			var t := i / 7.0
			path.append(Vector3(lerpf(cable[0], cable[3], t), lerpf(cable[1], cable[4], t) - sin(t * PI) * 0.35, lerpf(cable[2], cable[5], t) + sin(t * PI) * 0.12))
		k.tube(e, path, 0.035, Vector3.ZERO, Kit.FLESH_DARK, 0.3, 5, 0.0, Kit.TEAL.darkened(0.3))
		k.ball(e, 0.06, path[3], Kit.TEAL, 0.0, 1.0)
		k.ball(e, 0.05, path[5], Kit.TEAL, 0.0, 1.0)
	k.light(e, Vector3(1.3, 3.0, 1.0), Kit.TEAL, 2.5, 3.0)
	return {"root": root, "body": e, "wheels": wheels, "drill": cone, "eyes": eyes, "gears": gears,
		"eye_glow": eye_glow, "eye_light": eye_light, "smoke_at": Vector3(0.45, 3.45, -0.15)}


# --- Mostro a piedi (nemico segnaposto) ------------------------------------

## Creatura gobba cresciuta nello strato: carne viola, costole scoperte con una
## luce dentro, cristalli sulla schiena, e addosso i resti di chi c'era prima.
static func monster(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var body := k.group(root, Vector3(0, 0, 0))
	# Gambe tozze con artigli.
	for z: float in [-0.5, 0.5]:
		k.box(body, Vector3(0.42, 0.8, 0.42), Vector3(0.2, 1.0, z), Kit.FLESH, 0.6, Vector3(0, 0, 0.45), 0.0, Kit.FLESH_DARK)
		k.box(body, Vector3(0.32, 0.8, 0.32), Vector3(0.26, 0.42, z), Kit.FLESH_DARK, 0.4, Vector3(0, 0, -0.3), 0.0, Kit.ROCK)
		k.box(body, Vector3(0.6, 0.18, 0.44), Vector3(0.52, 0.09, z), Kit.FLESH_DARK, 0.4, Vector3.ZERO, 0.0, Kit.ROCK)
		for c: float in [-0.15, 0.0, 0.15]:
			k.cyl(body, 0.06, 0.3, Vector3(0.88, 0.08, z + c), Kit.BONE, 0.0, Vector3(0, 0, -1.4), 0.0, 5)
	# Torso gobbo.
	var torso := k.group(body, Vector3(0.1, 1.9, 0), Vector3(0, 0, -0.5))
	k.ball(torso, 0.95, Vector3.ZERO, Kit.FLESH, 0.7, 0.0, 2.2, Kit.FLESH_DARK)
	k.ball(torso, 0.7, Vector3(-0.3, 0.7, 0), Kit.FLESH_DARK, 0.6, 0.0, 1.3, Kit.ROCK)
	# Costole scoperte con il bagliore dentro.
	k.ball(torso, 0.42, Vector3(0.52, 0.1, 0), Kit.TEAL, 0.0, 1.0)
	for i in 4:
		for z: float in [-1.0, 1.0]:
			k.box(torso, Vector3(0.1, 0.08, 0.62), Vector3(0.74, -0.34 + i * 0.26, z * 0.3), Kit.BONE, 0.3,
				Vector3(0, -z * 0.6, 0), 0.0, Kit.FLESH_DARK)
	k.box(torso, Vector3(0.1, 1.0, 0.1), Vector3(0.9, 0.04, 0), Kit.BONE, 0.3, Vector3.ZERO, 0.0, Kit.FLESH_DARK)
	var chest_light := k.light(torso, Vector3(1.2, 0.1, 0), Kit.TEAL, 4.0, 4.0)
	var chest_glow := k.glow(torso, Vector3(0.9, 0.1, 0.4), 2.2, Kit.TEAL, 0.3)
	# Cristalli e croste di roccia sulla schiena.
	for c: Array in [[-0.5, 1.2, 0.0, 0.9, 0.5], [-0.82, 0.76, 0.3, 0.7, 0.9], [-0.86, 0.6, -0.34, 0.74, 1.0],
			[-0.2, 1.36, 0.36, 0.56, 0.2], [-0.16, 1.3, -0.4, 0.5, 0.1], [-0.96, 0.2, 0.0, 0.6, 1.3]]:
		k.crystal(torso, 0.17, c[3], Vector3(c[0], c[1], c[2]), Vector3(c[2], 0, c[4]))
	for r: Array in [[-0.6, 0.2, 0.62], [-0.3, -0.5, -0.66], [0.0, 0.9, 0.56]]:
		k.box(torso, Vector3(0.5, 0.4, 0.3), Vector3(r[0], r[1], r[2]), Kit.ROCK_LIGHT, 0.4, Vector3(0.3, 0.5, 0.2), 0.0, Kit.ROCK)
	k.light(torso, Vector3(-0.9, 1.4, 0), Kit.TEAL, 2.5, 3.5)
	# Viticci che ondeggiano.
	var tendrils: Array = []
	for t: Array in [[-0.9, -0.1, 0.4], [-0.95, 0.3, -0.3], [-0.8, -0.5, -0.1]]:
		var chain: Array[Node3D] = []
		var node := k.group(torso, Vector3(t[0], t[1], t[2]), Vector3(0, 0, 1.2))
		for i in 5:
			k.box(node, Vector3(0.16 - i * 0.02, 0.36, 0.16 - i * 0.02), Vector3(0, 0.18, 0), Kit.FLESH_DARK, 0.4,
				Vector3.ZERO, 0.0, Kit.TEAL.darkened(0.4))
			chain.append(node)
			node = k.group(node, Vector3(0, 0.36, 0))
		tendrils.append(chain)

	# Testa bassa in avanti: teschio, corna, occhi a grappolo, mascella.
	var head := k.group(body, Vector3(1.05, 1.86, 0))
	k.ball(head, 0.42, Vector3.ZERO, Kit.FLESH_DARK, 0.5, 0.0, 0.76, Kit.ROCK)
	k.box(head, Vector3(0.6, 0.26, 0.56), Vector3(0.34, 0.02, 0), Kit.BONE, 0.5, Vector3.ZERO, 0.0, Kit.FLESH_DARK)
	k.box(head, Vector3(0.5, 0.1, 0.5), Vector3(0.32, -0.16, 0), Kit.MAW, 0.0, Vector3.ZERO, 0.4)
	for z: float in [-0.2, -0.07, 0.07, 0.2]:
		k.cyl(head, 0.045, 0.2, Vector3(0.56, -0.2, z), Kit.CREAM, 0.0, Vector3(0, 0, PI), 0.0, 5)
	var jaw := k.group(head, Vector3(-0.05, -0.2, 0))
	k.box(jaw, Vector3(0.64, 0.14, 0.5), Vector3(0.34, -0.06, 0), Kit.BONE, 0.5, Vector3.ZERO, 0.0, Kit.FLESH_DARK)
	for z: float in [-0.18, -0.06, 0.06, 0.18]:
		k.cyl(jaw, 0.045, 0.2, Vector3(0.58, 0.08, z), Kit.CREAM, 0.0, Vector3.ZERO, 0.0, 5)
	var eyes: Array = []
	for o: Array in [[0.3, 0.2, 0.3, 0.1], [0.44, 0.12, 0.26, 0.06], [0.2, 0.3, 0.2, 0.06], [0.1, 0.16, 0.38, 0.07],
			[0.36, 0.22, -0.28, 0.08], [0.5, 0.14, -0.2, 0.05]]:
		eyes.append(k.ball(head, o[3], Vector3(o[0], o[1], o[2]), Color("ffd24a"), 0.0, 1.0))
	var eye_glow := k.glow(head, Vector3(0.4, 0.2, 0.5), 1.3, Color("ffd24a"), 0.35)
	for z: float in [-1.0, 1.0]:
		k.cyl(head, 0.09, 0.6, Vector3(-0.12, 0.42, z * 0.3), Kit.BONE, 0.3, Vector3(z * 0.5, 0, 0.5), 0.06, 6, 0.0, Kit.FLESH_DARK)
		k.cyl(head, 0.06, 0.5, Vector3(-0.3, 0.82, z * 0.5), Kit.BONE, 0.3, Vector3(z * 0.2, 0, -0.4), 0.0, 6, 0.0, Kit.FLESH_DARK)
	# L'elmetto di un minatore rimasto infilzato su un corno.
	k.cyl(head, 0.2, 0.14, Vector3(-0.22, 0.86, 0.5), Kit.YELLOW, 0.8, Vector3(0.5, 0, -0.5), 0.15)

	# Braccia lunghe fino a terra.
	var arms: Array[Node3D] = []
	for z: float in [-1.0, 1.0]:
		var arm := k.group(body, Vector3(0.5, 2.3, z * 0.86))
		k.ball(arm, 0.34, Vector3.ZERO, Kit.FLESH, 0.6, 0.0, -1.0, Kit.FLESH_DARK)
		k.box(arm, Vector3(0.3, 1.0, 0.3), Vector3(0.12, -0.5, 0), Kit.FLESH, 0.6, Vector3(0, 0, 0.25), 0.0, Kit.FLESH_DARK)
		k.box(arm, Vector3(0.4, 1.0, 0.4), Vector3(0.46, -1.32, 0), Kit.FLESH_DARK, 0.5, Vector3(0, 0, 0.5), 0.0, Kit.ROCK)
		k.box(arm, Vector3(0.44, 0.28, 0.48), Vector3(0.78, -1.84, 0), Kit.FLESH_DARK, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
		for c: float in [-0.17, 0.0, 0.17]:
			k.cyl(arm, 0.07, 0.56, Vector3(1.16, -1.94, c), Kit.BONE, 0.0, Vector3(0, 0, -1.3), 0.0, 5)
		if z > 0.0:
			# Ceppo e catena al polso: forse un tempo era uno di loro.
			k.ring(arm, 0.3, 0.07, Vector3(0.36, -1.1, 0), Kit.IRON, Vector3(0, 0, 0.5), 0.0, 0.5)
			for i in 4:
				k.box(arm, Vector3(0.07, 0.14, 0.09), Vector3(0.3, -1.3 - i * 0.14, 0.3), Kit.IRON, 0.5, Vector3(0, i * 0.8, 0))
		arms.append(arm)
	return {"root": root, "body": body, "torso": torso, "head": head, "jaw": jaw, "arms": arms,
		"tendrils": tendrils, "eyes": eyes, "eye_glow": eye_glow, "chest_light": chest_light,
		"chest_glow": chest_glow}


# --- Oggetti di scena ------------------------------------------------------

static func barrel(k: Kit, parent: Node3D, pos: Vector3, color: Color, fallen: bool = false) -> void:
	var g := k.group(parent, pos + Vector3(0, 0.3 if fallen else 0.45, 0), Vector3(PI / 2.0, 0.6, 0) if fallen else Vector3.ZERO)
	k.cyl(g, 0.3, 0.9, Vector3.ZERO, color, 0.75, Vector3.ZERO, -1.0, 10, 0.0, Kit.RUST_DARK)
	for y: float in [-0.28, 0.28]:
		k.cyl(g, 0.32, 0.06, Vector3(0, y, 0), Kit.IRON, 0.4)


static func crate(k: Kit, parent: Node3D, pos: Vector3, size: float, yaw: float) -> void:
	var g := k.group(parent, pos + Vector3(0, size / 2.0, 0), Vector3(0, yaw, 0))
	k.box(g, Vector3.ONE * size, Vector3.ZERO, Kit.WOOD, 0.4, Vector3.ZERO, 0.0, Kit.WOOD_DARK)
	for s: float in [-1.0, 1.0]:
		k.box(g, Vector3(size * 1.04, size * 0.14, size * 1.04), Vector3(0, s * size * 0.36, 0), Kit.WOOD_DARK)


static func bones(k: Kit, parent: Node3D, pos: Vector3) -> void:
	var g := k.group(parent, pos)
	k.ball(g, 0.16, Vector3(0, 0.14, 0), Kit.BONE, 0.3, 0.0, -1.0, Kit.ROCK)
	k.box(g, Vector3(0.14, 0.08, 0.16), Vector3(0.12, 0.06, 0), Kit.BONE)
	for i in 4:
		k.cyl(g, 0.035, 0.5, Vector3(-0.3 + i * 0.16, 0.04, 0.3 - i * 0.1), Kit.BONE, 0.3, Vector3(PI / 2.0, i * 0.7, 0), -1.0, 5, 0.0, Kit.ROCK)
	k.cyl(g, 0.19, 0.12, Vector3(-0.3, 0.07, -0.2), Kit.YELLOW, 0.8, Vector3(0.3, 0, 0.2), 0.15)


static func rubble(k: Kit, parent: Node3D, pos: Vector3, rng: RandomNumberGenerator, count: int, spread: float,
		color: Color = Kit.ROCK_LIGHT) -> void:
	for i in count:
		var s := rng.randf_range(0.14, 0.5)
		k.box(parent, Vector3(s * rng.randf_range(1.0, 1.6), s * 0.7, s),
			pos + Vector3(rng.randf_range(-spread, spread), s * 0.25, rng.randf_range(-spread, spread)),
			color, 0.4, Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0, 3), rng.randf_range(-0.3, 0.3)), 0.0, Kit.ROCK)


## Lastra di cemento spezzata con i ferri che sporgono.
static func slab(k: Kit, parent: Node3D, pos: Vector3, size: Vector3, rot: Vector3) -> void:
	var g := k.group(parent, pos, rot)
	k.box(g, size, Vector3.ZERO, Kit.CONCRETE, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
	for i in 3:
		k.cyl(g, 0.025, 0.7, Vector3(size.x / 2.0 + 0.2, (i - 1) * size.y * 0.3, (i - 1) * size.z * 0.3), Kit.RUST, 0.0,
			Vector3(0, 0, 1.3 + i * 0.3))


static func lantern_frame(k: Kit, parent: Node3D, x: float, lit: bool, broken: bool) -> void:
	k.box(parent, Vector3(0.34, 4.6, 0.34), Vector3(x, 2.3, -3.2), Kit.WOOD, 0.4, Vector3(0, 0, 0.08 if broken else 0.0), 0.0, Kit.WOOD_DARK)
	k.box(parent, Vector3(0.34, 0.34, 3.6), Vector3(x, 4.5, -1.5), Kit.WOOD_DARK, 0.3, Vector3(0.1 if broken else 0.0, 0, 0))
	k.box(parent, Vector3(0.2, 0.2, 1.6), Vector3(x, 3.8, -2.6), Kit.WOOD_DARK, 0.0, Vector3(-0.8, 0, 0))
	k.box(parent, Vector3(0.5, 0.1, 0.5), Vector3(x, 0.05, -3.2), Kit.CONCRETE, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
	k.box(parent, Vector3(0.03, 0.8, 0.03), Vector3(x, 3.95, -0.6), Kit.IRON)
	k.box(parent, Vector3(0.3, 0.06, 0.3), Vector3(x, 3.62, -0.6), Kit.IRON)
	k.box(parent, Vector3(0.22, 0.3, 0.22), Vector3(x, 3.44, -0.6), Kit.LAMP if lit else Kit.IRON, 0.0, Vector3.ZERO, 1.0 if lit else 0.0)
	k.box(parent, Vector3(0.3, 0.06, 0.3), Vector3(x, 3.26, -0.6), Kit.IRON)
	if lit:
		k.glow(parent, Vector3(x, 3.44, -0.3), 2.2, Kit.LAMP, 0.45)
		k.light(parent, Vector3(x, 3.2, -0.4), Kit.LAMP, 4.5, 7.5)
