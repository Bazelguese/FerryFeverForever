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

static func wheel_set(k: Kit, parent: Node3D, xs: Array, radius: float) -> Array[Node3D]:
	var wheels: Array[Node3D] = []
	for wx: float in xs:
		k.cyl(parent, 0.06, 1.16, Vector3(wx, RAIL_TOP + radius, 0), Kit.IRON, 0.3, Kit.Z_AXIS)
		for wz: float in [-0.5, 0.5]:
			var wheel := k.cyl(parent, radius, 0.12, Vector3(wx, RAIL_TOP + radius, wz), Kit.STEEL, 0.5, Kit.Z_AXIS, -1.0, 10)
			k.cyl(wheel, radius + 0.06, 0.04, Vector3(0, -signf(wz) * 0.07, 0), Kit.IRON, 0.3)
			k.cyl(wheel, radius * 0.36, 0.2, Vector3.ZERO, Kit.YELLOW, 0.5)
			k.box(wheel, Vector3(radius * 1.7, 0.14, 0.08), Vector3.ZERO, Kit.IRON)
			k.box(wheel, Vector3(0.08, 0.14, radius * 1.7), Vector3.ZERO, Kit.IRON)
			wheels.append(wheel)
			# Balestra e boccola.
			k.box(parent, Vector3(0.5, 0.05, 0.08), Vector3(wx, RAIL_TOP + radius + 0.2, wz * 1.16), Kit.IRON)
			k.box(parent, Vector3(0.34, 0.05, 0.08), Vector3(wx, RAIL_TOP + radius + 0.26, wz * 1.16), Kit.IRON)
			k.box(parent, Vector3(0.16, 0.2, 0.1), Vector3(wx, RAIL_TOP + radius + 0.02, wz * 1.16), Kit.RUST, 0.4)
	return wheels


## Carrello da miniera rattoppato. "body" è la parte che ondeggia.
static func cart(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var wheels := wheel_set(k, root, [-0.68, 0.68], 0.3)
	var b := k.group(root)
	# Telaio, respingenti, gancio.
	for z: float in [-0.44, 0.44]:
		k.box(b, Vector3(2.5, 0.14, 0.14), Vector3(0, 0.72, z), Kit.IRON, 0.4)
	for x: float in [-1.1, 0, 1.1]:
		k.box(b, Vector3(0.14, 0.12, 1.0), Vector3(x, 0.72, 0), Kit.IRON, 0.4)
	for x: float in [-1.34, 1.34]:
		k.box(b, Vector3(0.1, 0.24, 1.1), Vector3(x * 0.94, 0.76, 0), Kit.RUST, 0.5, Vector3.ZERO, 0.0, Kit.RUST_DARK)
		for z: float in [-0.36, 0.36]:
			k.cyl(b, 0.1, 0.16, Vector3(x, 0.76, z), Kit.STEEL_DARK, 0.4, Kit.X_AXIS)
	k.box(b, Vector3(0.3, 0.08, 0.1), Vector3(1.45, 0.66, 0), Kit.IRON)
	k.box(b, Vector3(0.08, 0.2, 0.1), Vector3(1.58, 0.72, 0), Kit.IRON)
	for i in 4:
		k.box(b, Vector3(0.07, 0.11, 0.05), Vector3(-1.36, 0.6 - i * 0.1, 0.12 * (i % 2)), Kit.IRON, 0.5, Vector3(0, i * 0.8, 0))

	# Cassone: lamiera gialla consumata, costole, toppe imbullonate.
	k.box(b, Vector3(2.0, 0.92, 1.2), Vector3(0, 1.28, 0), Kit.YELLOW, 0.75)
	k.box(b, Vector3(2.03, 0.2, 1.23), Vector3(0, 0.96, 0), Kit.CORAL, 0.6, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	for x: float in [-0.98, -0.5, 0, 0.5, 0.98]:
		for z: float in [-0.62, 0.62]:
			k.box(b, Vector3(0.09, 0.94, 0.06), Vector3(x, 1.28, z), Kit.GOLD, 0.7)
	for z: float in [-0.4, 0, 0.4]:
		for x: float in [-1.02, 1.02]:
			k.box(b, Vector3(0.06, 0.94, 0.09), Vector3(x, 1.28, z), Kit.GOLD, 0.7)
	k.box(b, Vector3(2.2, 0.1, 0.14), Vector3(0, 1.78, 0.62), Kit.RUST, 0.4, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	k.box(b, Vector3(2.2, 0.1, 0.14), Vector3(0, 1.78, -0.62), Kit.RUST, 0.4, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	k.box(b, Vector3(0.14, 0.1, 1.38), Vector3(1.03, 1.78, 0), Kit.RUST, 0.4, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	k.box(b, Vector3(0.14, 0.1, 1.38), Vector3(-1.03, 1.78, 0), Kit.RUST, 0.4, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	k.box(b, Vector3(1.9, 0.04, 1.12), Vector3(0, 1.7, 0), Kit.NAVY)
	# Toppe.
	k.box(b, Vector3(0.44, 0.36, 0.04), Vector3(-0.72, 1.36, 0.63), Kit.STEEL_DARK, 0.5)
	k.box(b, Vector3(0.36, 0.3, 0.04), Vector3(0.26, 1.2, 0.63), Kit.RUST, 0.3, Vector3(0, 0, 0.12), 0.0, Kit.RUST_DARK)
	for p: Vector2 in [Vector2(-0.9, 1.5), Vector2(-0.54, 1.5), Vector2(-0.9, 1.22), Vector2(-0.54, 1.22),
			Vector2(0.12, 1.3), Vector2(0.4, 1.32), Vector2(0.14, 1.08), Vector2(0.4, 1.1)]:
		k.box(b, Vector3(0.05, 0.05, 0.05), Vector3(p.x, p.y, 0.65), Kit.CREAM)
	# Numero di matricola a stampino.
	k.box(b, Vector3(0.22, 0.05, 0.03), Vector3(0.72, 1.52, 0.63), Kit.NAVY)
	k.box(b, Vector3(0.05, 0.3, 0.03), Vector3(0.8, 1.38, 0.63), Kit.NAVY, 0.0, Vector3(0, 0, -0.25))
	# Leva del freno.
	k.box(b, Vector3(0.06, 0.9, 0.06), Vector3(-1.12, 1.5, 0.5), Kit.IRON, 0.0, Vector3(0, 0, 0.25))
	k.ball(b, 0.08, Vector3(-1.24, 1.94, 0.5), Kit.CORAL)
	# Palo con lanterna sul davanti.
	k.cyl(b, 0.035, 1.3, Vector3(1.0, 2.3, -0.58), Kit.IRON)
	k.box(b, Vector3(0.36, 0.04, 0.04), Vector3(1.16, 2.92, -0.58), Kit.IRON)
	k.box(b, Vector3(0.2, 0.04, 0.2), Vector3(1.3, 2.84, -0.58), Kit.IRON)
	k.box(b, Vector3(0.14, 0.2, 0.14), Vector3(1.3, 2.72, -0.58), Kit.LAMP, 0.0, Vector3.ZERO, 1.0)
	k.box(b, Vector3(0.2, 0.04, 0.2), Vector3(1.3, 2.6, -0.58), Kit.IRON)
	k.glow(b, Vector3(1.3, 2.72, -0.4), 1.6, Kit.LAMP, 0.5)
	k.light(b, Vector3(1.4, 2.6, -0.2), Kit.LAMP, 5.0, 5.5)
	# Faro.
	k.box(b, Vector3(0.12, 0.2, 0.3), Vector3(1.06, 1.46, 0), Kit.IRON)
	k.box(b, Vector3(0.04, 0.14, 0.22), Vector3(1.13, 1.46, 0), Kit.CREAM, 0.0, Vector3.ZERO, 1.0)
	# Carico: cristalli, cassa, telo, pala.
	for c: Array in [[-0.72, 0.6, 0.22, 0.25], [-0.46, 0.86, -0.12, -0.2], [-0.74, 0.44, -0.34, 0.5],
			[-0.28, 0.5, 0.34, -0.45], [-0.94, 0.36, -0.05, 0.6]]:
		k.crystal(b, 0.14, c[1], Vector3(c[0], 1.72 + c[1] * 0.42, c[2]), Vector3(c[3], 0.4, c[3] * 0.6))
	k.glow(b, Vector3(-0.55, 2.0, 0.1), 1.9, Kit.TEAL, 0.3)
	k.light(b, Vector3(-0.55, 2.3, 0.2), Kit.TEAL, 2.5, 3.0)
	k.box(b, Vector3(0.44, 0.3, 0.4), Vector3(0.02, 1.8, -0.34), Kit.WOOD, 0.3, Vector3(0, 0.2, 0), 0.0, Kit.WOOD_DARK)
	k.box(b, Vector3(0.46, 0.05, 0.08), Vector3(0.02, 1.86, -0.34), Kit.IRON, 0.0, Vector3(0, 0.2, 0))
	k.cyl(b, 0.11, 0.7, Vector3(-0.1, 1.82, 0.5), Kit.CLOTH_DARK, 0.4, Kit.X_AXIS)
	k.cyl(b, 0.03, 0.9, Vector3(-0.92, 2.1, 0.42), Kit.WOOD, 0.0, Vector3(0.2, 0, 0.3))
	k.box(b, Vector3(0.2, 0.26, 0.03), Vector3(-1.06, 2.56, 0.5), Kit.STEEL, 0.6, Vector3(0.2, 0, 0.3))
	return {"root": root, "body": b, "wheels": wheels}


# --- Trivella (nemico segnaposto su rotaia) --------------------------------

## Macchina da scavo abbandonata, corazzata e invasa da cristalli. Guarda -x.
static func drill(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var wheels := wheel_set(k, root, [-0.85, 0.0, 0.85], 0.26)
	var e := k.group(root)
	for z: float in [-0.46, 0.46]:
		k.box(e, Vector3(2.9, 0.16, 0.16), Vector3(0, 0.66, z), Kit.IRON, 0.4)
	# Gonne corazzate a strisce di pericolo.
	for z: float in [-0.74, 0.74]:
		k.box(e, Vector3(2.5, 0.42, 0.06), Vector3(0.1, 0.62, z), Kit.IRON, 0.5)
		for i in 7:
			k.box(e, Vector3(0.16, 0.44, 0.07), Vector3(-0.95 + i * 0.35, 0.62, z), Kit.YELLOW, 0.6, Vector3(0, 0, 0.5))
	# Vomere sotto la trivella.
	k.box(e, Vector3(0.7, 0.34, 1.3), Vector3(-1.5, 0.5, 0), Kit.RUST, 0.5, Vector3(0, 0, -0.5), 0.0, Kit.RUST_DARK)
	# Scafo, cabina, piastre.
	k.box(e, Vector3(2.4, 1.2, 1.4), Vector3(0.1, 1.4, 0), Kit.STEEL_DARK, 0.75)
	k.box(e, Vector3(2.46, 0.2, 1.46), Vector3(0.1, 1.0, 0), Kit.CORAL, 0.6, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	k.box(e, Vector3(1.2, 0.62, 1.2), Vector3(0.66, 2.3, 0), Kit.STEEL_DARK, 0.7)
	k.box(e, Vector3(1.34, 0.1, 1.34), Vector3(0.66, 2.64, 0), Kit.IRON, 0.5)
	k.box(e, Vector3(0.05, 0.16, 0.9), Vector3(0.05, 2.34, 0), Kit.CORAL, 0.0, Vector3.ZERO, 1.0)
	k.box(e, Vector3(0.8, 0.16, 0.05), Vector3(0.6, 2.34, 0.61), Kit.CORAL, 0.0, Vector3.ZERO, 1.0)
	k.box(e, Vector3(0.9, 0.7, 0.06), Vector3(-0.5, 1.5, 0.72), Kit.IRON, 0.5, Vector3(0, 0, 0.06))
	k.box(e, Vector3(0.8, 0.5, 0.06), Vector3(0.7, 1.62, 0.72), Kit.RUST, 0.3, Vector3(0, 0, -0.08), 0.0, Kit.RUST_DARK)
	for p: Vector2 in [Vector2(-0.9, 1.8), Vector2(-0.1, 1.8), Vector2(-0.9, 1.2), Vector2(-0.1, 1.2),
			Vector2(0.36, 1.82), Vector2(1.04, 1.8), Vector2(0.36, 1.42), Vector2(1.04, 1.4)]:
		k.box(e, Vector3(0.06, 0.06, 0.06), Vector3(p.x, p.y, 0.76), Kit.CREAM)
	# Tubi, serbatoio, ciminiere.
	k.cyl(e, 0.08, 2.0, Vector3(-0.1, 2.08, 0.5), Kit.YELLOW, 0.6, Kit.X_AXIS)
	k.cyl(e, 0.06, 1.6, Vector3(-0.2, 2.08, -0.5), Kit.RUST, 0.3, Kit.X_AXIS)
	k.cyl(e, 0.11, 0.1, Vector3(-0.6, 2.08, 0.5), Kit.IRON, 0.0, Kit.X_AXIS)
	k.cyl(e, 0.3, 1.2, Vector3(1.5, 1.5, 0), Kit.CORAL, 0.7, Kit.Z_AXIS, -1.0, 10, 0.0, Kit.RUST_DARK)
	for z: float in [-0.4, 0.4]:
		k.cyl(e, 0.32, 0.07, Vector3(1.5, 1.5, z), Kit.IRON, 0.0, Kit.Z_AXIS)
	k.cyl(e, 0.16, 1.1, Vector3(1.0, 3.2, -0.3), Kit.IRON, 0.5)
	k.cyl(e, 0.2, 0.12, Vector3(1.0, 3.76, -0.3), Kit.YELLOW, 0.6)
	k.cyl(e, 0.11, 0.7, Vector3(0.6, 3.0, -0.42), Kit.IRON, 0.5)
	# Pistoni verso il collare.
	for z: float in [-0.5, 0.5]:
		k.cyl(e, 0.06, 1.0, Vector3(-0.95, 1.86, z), Kit.STEEL, 0.3, Vector3(0, 0, 1.25))
		k.cyl(e, 0.09, 0.4, Vector3(-0.7, 1.94, z), Kit.IRON, 0.0, Vector3(0, 0, 1.25))
	# Occhio sul fianco e occhi piccoli sul muso.
	k.cyl(e, 0.42, 0.1, Vector3(-0.42, 1.52, 0.72), Kit.IRON, 0.3, Kit.Z_AXIS)
	k.ring(e, 0.44, 0.07, Vector3(-0.42, 1.52, 0.78), Kit.YELLOW, Kit.Z_AXIS, 0.0, 0.6)
	var eyes: Array = [k.ball(e, 0.28, Vector3(-0.42, 1.52, 0.76), Kit.CORAL, 0.0, 1.0)]
	for z: float in [-0.3, 0.05, 0.38]:
		eyes.append(k.cyl(e, 0.09, 0.08, Vector3(-1.12, 2.02 + absf(z) * 0.2, z), Kit.CORAL, 0.0, Kit.X_AXIS, -1.0, 8, 1.0))
	k.box(e, Vector3(0.1, 0.34, 0.06), Vector3(-0.5, 1.52, 1.03), Kit.NAVY)
	k.box(e, Vector3(0.62, 0.08, 0.2), Vector3(-0.42, 1.86, 0.84), Kit.IRON, 0.4, Vector3(0, 0, 0.12))
	var eye_glow := k.glow(e, Vector3(-0.42, 1.52, 1.2), 2.0, Kit.CORAL, 0.35)
	var eye_light := k.light(e, Vector3(-0.7, 1.6, 1.4), Kit.CORAL, 3.0, 3.5)
	# Trivella: collare e cono con la spirale.
	k.cyl(e, 0.72, 0.34, Vector3(-1.2, 1.44, 0), Kit.IRON, 0.5, Kit.X_AXIS, -1.0, 12)
	k.cyl(e, 0.76, 0.1, Vector3(-1.38, 1.44, 0), Kit.YELLOW, 0.6, Kit.X_AXIS, -1.0, 12)
	var pivot := k.group(e, Vector3(-2.4, 1.44, 0), Kit.X_AXIS)
	var cone := k.cyl(pivot, 0.64, 2.0, Vector3.ZERO, Color("c3cbe6"), 0.45, Vector3.ZERO, 0.02, 8)
	for i in 14:
		var t := i / 14.0
		var a := i * 1.1
		var r := 0.64 * (1.0 - t) + 0.03
		k.box(cone, Vector3(0.12, 0.1, r * 0.9), Vector3(cos(a) * r * 0.85, -1.0 + 2.0 * t, sin(a) * r * 0.85),
			Kit.STEEL_DARK, 0.3, Vector3(0, -a, 0))
	# Il pianeta dentro il metallo: cristalli e vene.
	for c: Array in [[1.0, 2.2, 0.6, 0.5, -0.5], [1.26, 1.9, 0.72, 0.36, -0.9], [0.8, 2.74, 0.4, 0.4, -0.3],
			[1.42, 2.3, 0.2, 0.44, 0.7], [0.3, 2.2, -0.66, 0.5, 0.9]]:
		k.crystal(e, 0.15, c[3], Vector3(c[0], c[1], c[2]), Vector3(-c[4], 0, c[4] * 0.6))
	for v: Array in [[0.56, 1.3, 0.42, 0.5], [0.2, 1.16, 0.36, -0.6], [0.84, 1.1, 0.3, 0.9], [-0.9, 1.1, 0.3, -0.4],
			[0.1, 1.7, 0.3, 0.3]]:
		k.box(e, Vector3(v[2], 0.05, 0.03), Vector3(v[0], v[1], 0.74), Kit.TEAL, 0.0, Vector3(0, 0, v[3]), 1.0)
	k.light(e, Vector3(1.1, 2.6, 0.9), Kit.TEAL, 2.5, 3.0)
	return {"root": root, "body": e, "wheels": wheels, "drill": cone, "eyes": eyes,
		"eye_glow": eye_glow, "eye_light": eye_light, "smoke_at": Vector3(1.0, 3.9, -0.3)}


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
