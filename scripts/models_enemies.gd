extends RefCounted
## Modelli dei nemici nuovi (DESIGN.md §6.3, proposte da confermare), con le
## loro animazioni. Trivella e mostro restano in models.gd.
##
## Come gli altri modelli: costruiti a codice coi mattoni di kit.gd. Quelli in
## corsa guardano -x (la scena li gira), quelli a piedi guardano +x.
## Ogni modello restituisce almeno "root", "body", "eyes" (le lenti che
## cambiano colore), "eye_glow" ed "eye_light" (possono mancare).

const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")

const RAIL_TOP := Models.RAIL_TOP


# --- Carro esattore (in corsa, due caselle) ---------------------------------

## Vagone blindato della Compagnia che riscuote i debiti: cassa corazzata a
## pannelli, rostro a cuneo davanti, garitta con il faro che ti cerca, e
## dietro la gabbia con le catene per chi non paga. Guarda -x.
static func collector(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var wheels := Models.wheel_set(k, root, [-1.3, -0.4, 0.5, 1.4], 0.26)
	var b := k.group(root)
	# Telaio e gonne con le strisce della Compagnia.
	for z: float in [-0.46, 0.46]:
		k.box(b, Vector3(3.6, 0.16, 0.12), Vector3(0.05, 0.66, z), Kit.IRON, 0.4)
	for z: float in [-0.78, 0.78]:
		k.box(b, Vector3(3.3, 0.36, 0.06), Vector3(0.05, 0.64, z), Kit.STEEL_DARK, 0.5)
		k.box(b, Vector3(3.3, 0.06, 0.07), Vector3(0.05, 0.74, z), Kit.CREAM, 0.0)
	# Cassa corazzata: pianta smussata, pannelli con le borchie.
	k.loft(b, [[Kit.rrect(2.4, 1.56, 0.12), 0.74], [Kit.rrect(2.4, 1.56, 0.12), 2.0], [Kit.rrect(2.2, 1.4, 0.18), 2.16]],
		Vector3(0.45, 0, 0), Kit.STEEL_DARK, 0.7, Vector3.ZERO, false, 0.0, Kit.RUST_DARK)
	for z: float in [-0.8, 0.8]:
		for i in 3:
			var x := -0.35 + i * 0.8
			k.box(b, Vector3(0.66, 0.9, 0.04), Vector3(x, 1.36, z), Kit.STEEL, 0.6)
			for c: Vector2 in [Vector2(-0.26, -0.36), Vector2(0.26, -0.36), Vector2(-0.26, 0.36), Vector2(0.26, 0.36)]:
				k.ball(b, 0.035, Vector3(x + c.x, 1.36 + c.y, z * 1.03), Kit.CREAM)
		# Fascia corallo: il colore della Compagnia.
		k.box(b, Vector3(2.4, 0.12, 0.05), Vector3(0.45, 1.92, z * 1.01), Kit.CORAL, 0.0, Vector3.ZERO, 0.4)
	# Feritoia con la grata.
	for i in 4:
		k.box(b, Vector3(0.04, 0.26, 0.05), Vector3(0.1 + i * 0.12, 1.62, 0.84), Kit.IRON)
	# Rostro a cuneo, a lame sovrapposte.
	for i in 4:
		k.loft(b, [[PackedVector2Array([Vector2(0.0, -0.75 + i * 0.1), Vector2(-0.9 + i * 0.12, 0.0), Vector2(0.0, 0.75 - i * 0.1)]), 0.3 + i * 0.22],
			[PackedVector2Array([Vector2(0.0, -0.7 + i * 0.1), Vector2(-0.8 + i * 0.12, 0.0), Vector2(0.0, 0.7 - i * 0.1)]), 0.48 + i * 0.22]],
			Vector3(-0.8, 0, 0), Kit.IRON if i % 2 == 0 else Kit.YELLOW, 0.5, Vector3.ZERO, false)
	# Garitta del riscossore, col tetto spiovente e il faro.
	k.loft(b, [[Kit.rrect(0.9, 1.0, 0.08), 2.16], [Kit.rrect(0.9, 1.0, 0.08), 2.9]], Vector3(-0.35, 0, 0), Kit.STEEL, 0.6)
	k.loft(b, [[Kit.rrect(1.12, 1.24, 0.06), 2.9], [Kit.rrect(0.5, 0.7, 0.06), 3.24]], Vector3(-0.35, 0, 0), Kit.CORAL, 0.5,
		Vector3.ZERO, false, 0.0, Kit.RUST_DARK)
	k.box(b, Vector3(0.05, 0.2, 0.7), Vector3(-0.81, 2.58, 0), Kit.NAVY, 0.0, Vector3.ZERO, 0.3)
	var lamp := k.group(b, Vector3(-0.85, 2.42, 0.32))
	k.lathe(lamp, [Vector2(0.18, -0.12), Vector2(0.24, 0.0), Vector2(0.24, 0.06), Vector2(0.2, 0.08)], Vector3.ZERO, Kit.IRON, 0.4,
		Vector3(0, 0, PI / 2.0), 12)
	var eyes: Array = [k.ball(lamp, 0.19, Vector3(-0.07, 0, 0), Kit.CORAL, 0.0, 1.0, 0.18)]
	# Due fanali bassi, ai lati del rostro.
	for z: float in [-0.56, 0.56]:
		k.cyl(b, 0.09, 0.12, Vector3(-0.85, 1.0, z), Kit.IRON, 0.3, Kit.X_AXIS)
		eyes.append(k.ball(b, 0.07, Vector3(-0.92, 1.0, z), Kit.CORAL, 0.0, 1.0))
	var eye_glow := k.glow(b, Vector3(-1.1, 2.4, 0.6), 1.6, Kit.CORAL, 0.35)
	var eye_light := k.light(b, Vector3(-1.4, 2.2, 0.8), Kit.CORAL, 3.0, 3.5)
	# Ciminiera e altoparlante a tromba per le intimazioni.
	k.lathe(b, [Vector2(0.14, 0.0), Vector2(0.12, 0.7), Vector2(0.2, 0.84), Vector2(0.17, 0.86)], Vector3(0.9, 2.16, -0.4), Kit.IRON, 0.5, Vector3.ZERO, 8)
	k.lathe(b, [Vector2(0.04, 0.0), Vector2(0.06, 0.3), Vector2(0.22, 0.5)], Vector3(0.1, 2.5, 0.42), Kit.GOLD, 0.4, Vector3(0, 0, PI / 2.0 + 0.3), 10)
	k.cyl(b, 0.025, 0.4, Vector3(0.2, 2.3, 0.42), Kit.IRON)
	# La gabbia dietro, con le catene appese.
	var cage := k.group(b, Vector3(1.95, 0.74, 0))
	k.box(cage, Vector3(0.9, 0.06, 1.5), Vector3(0, 0.0, 0), Kit.IRON, 0.4)
	k.box(cage, Vector3(0.9, 0.06, 1.5), Vector3(0, 1.1, 0), Kit.IRON, 0.4)
	for i in 4:
		for z: float in [-0.72, 0.72]:
			k.cyl(cage, 0.03, 1.1, Vector3(-0.4 + i * 0.27, 0.55, z), Kit.STEEL, 0.3)
	for i in 5:
		k.cyl(cage, 0.03, 1.1, Vector3(0.43, 0.55, -0.6 + i * 0.3), Kit.STEEL, 0.3)
	var chains: Array[Node3D] = []
	for z: float in [-0.3, 0.3]:
		var chain := k.group(cage, Vector3(0.0, 1.06, z))
		for i in 5:
			k.ring(chain, 0.07, 0.02, Vector3(0, -0.08 - i * 0.11, 0), Kit.IRON,
				Vector3(PI / 2.0, 0, 0) if i % 2 == 0 else Vector3(PI / 2.0, PI / 2.0, 0), 0.0, 0.4)
		chains.append(chain)
	# Il pianeta si fa strada anche qui: cristalli tra le lamiere.
	for c: Array in [[1.2, 2.16, 0.5, 0.5, -0.5], [1.4, 2.16, 0.2, 0.36, 0.3], [-0.6, 0.9, -0.82, 0.34, 1.2]]:
		k.crystal(b, 0.12, c[3], Vector3(c[0], c[1], c[2]), Vector3(c[4], 0, c[4] * 0.5))
	return {"root": root, "body": b, "wheels": wheels, "eyes": eyes, "eye_glow": eye_glow, "eye_light": eye_light,
		"lamp": lamp, "chains": chains, "smoke_at": Vector3(0.9, 3.1, -0.4)}


# --- Carrello predone (in corsa, una casella, in gruppo) --------------------

## Draisina di scavatori rivali: pianale, leva a bilanciere da pompare, un
## predone incappucciato con gli occhialoni che brillano, sacchi di bottino e
## un'asse chiodata davanti. Guarda -x.
static func raider(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var wheels := Models.wheel_set(k, root, [-0.5, 0.5], 0.22)
	var b := k.group(root)
	# Pianale di assi.
	for i in 6:
		k.box(b, Vector3(0.24, 0.08, 1.4), Vector3(-0.62 + i * 0.25, 0.66, 0), Kit.WOOD if i % 2 == 0 else Kit.WOOD_DARK, 0.5)
	for z: float in [-0.66, 0.66]:
		k.box(b, Vector3(1.6, 0.14, 0.08), Vector3(0, 0.6, z), Kit.IRON, 0.4)
	# Asse chiodata davanti.
	k.box(b, Vector3(0.1, 0.36, 1.5), Vector3(-0.86, 0.62, 0), Kit.WOOD_DARK, 0.6, Vector3(0, 0, 0.25))
	for z: float in [-0.56, -0.28, 0.0, 0.28, 0.56]:
		k.lathe(b, [Vector2(0.04, 0.0), Vector2(0.005, 0.26)], Vector3(-0.92, 0.62, z), Kit.STEEL, 0.2, Vector3(0, 0, PI / 2.0), 5)
	# Bilanciere: il perno, e la leva che va su e giù.
	k.box(b, Vector3(0.12, 0.8, 0.12), Vector3(0.0, 1.06, 0), Kit.IRON, 0.4)
	var lever := k.group(b, Vector3(0.0, 1.48, 0))
	k.box(lever, Vector3(1.5, 0.07, 0.07), Vector3.ZERO, Kit.RUST, 0.5)
	for x: float in [-0.72, 0.72]:
		k.cyl(lever, 0.04, 0.9, Vector3(x, 0, 0), Kit.YELLOW, 0.4, Kit.Z_AXIS)
	# Sacchi del bottino e un fanale rubato.
	k.blob(b, [[0.0, 0.26, 0.24, 0.0, 0.0], [0.24, 0.3, 0.28, 0.0, 0.0], [0.44, 0.12, 0.14, 0.05, 0.0]], Vector3(0.52, 0.7, -0.36),
		Kit.CLOTH, 0.5, Vector3.ZERO, 8, 0.0, Kit.CLOTH_DARK)
	k.blob(b, [[0.0, 0.2, 0.2, 0.0, 0.0], [0.2, 0.24, 0.22, 0.0, 0.0], [0.36, 0.1, 0.1, 0.0, 0.0]], Vector3(0.58, 0.7, 0.3),
		Kit.LEATHER, 0.5, Vector3(0, 0, 0.2), 8)
	k.crystal(b, 0.08, 0.3, Vector3(0.66, 1.1, 0.3), Vector3(0.3, 0, -0.3))
	# Il predone: gambe larghe, cappuccio, sciarpa, occhialoni.
	var rider := k.group(b, Vector3(0.4, 0.7, 0))
	for z: float in [-0.18, 0.18]:
		k.tube(rider, PackedVector3Array([Vector3(0, 0.0, z * 1.4), Vector3(-0.04, 0.3, z * 1.2), Vector3(0, 0.62, z)]), [0.08, 0.09, 0.1],
			Vector3.ZERO, Kit.CLOTH_DARK, 0.4, 6)
	k.blob(rider, [[0.6, 0.2, 0.24, 0.0, 0.0], [0.9, 0.26, 0.3, -0.03, 0.0], [1.14, 0.22, 0.26, -0.05, 0.0], [1.2, 0.12, 0.16, -0.04, 0.0]],
		Vector3.ZERO, Kit.LEATHER, 0.5, Vector3.ZERO, 9, 0.0, Kit.WOOD_DARK)
	var head := k.group(rider, Vector3(-0.06, 1.34, 0))
	k.blob(head, [[-0.18, 0.16, 0.16, 0.0, 0.0], [0.0, 0.22, 0.22, 0.0, 0.0], [0.18, 0.2, 0.2, 0.02, 0.0], [0.3, 0.08, 0.08, 0.06, 0.0]],
		Vector3.ZERO, Kit.CLOTH, 0.5, Vector3.ZERO, 9, 0.0, Kit.CLOTH_DARK)
	k.ring(head, 0.2, 0.06, Vector3(0, -0.12, 0), Kit.CORAL, Vector3.ZERO, 0.0, 0.3)
	var eyes: Array = []
	for z: float in [-0.09, 0.09]:
		k.cyl(head, 0.075, 0.08, Vector3(-0.19, 0.02, z), Kit.IRON, 0.2, Kit.X_AXIS)
		eyes.append(k.ball(head, 0.06, Vector3(-0.23, 0.02, z), Kit.CORAL, 0.0, 1.0))
	k.box(head, Vector3(0.04, 0.03, 0.42), Vector3(-0.12, 0.02, 0), Kit.LEATHER)
	# Le braccia vanno alla leva; nell'altra mano un uncino.
	var arms: Array[Node3D] = []
	for z: float in [-0.24, 0.24]:
		var arm := k.group(rider, Vector3(-0.02, 1.08, z))
		k.tube(arm, PackedVector3Array([Vector3.ZERO, Vector3(-0.2, -0.12, z * 0.3), Vector3(-0.36, 0.04, z * 0.2)]), [0.07, 0.06, 0.05],
			Vector3.ZERO, Kit.LEATHER, 0.4, 6)
		arms.append(arm)
	k.cyl(arms[1], 0.025, 0.8, Vector3(-0.4, 0.3, 0.05), Kit.WOOD, 0.3)
	k.tube(arms[1], Models.arc(Vector3(-0.4, 0.7, 0.05), Vector3(-0.62, 0.62, 0.05), Vector3(-0.06, 0.18, 0), 5), 0.025, Vector3.ZERO, Kit.STEEL, 0.2, 5)
	var eye_glow := k.glow(head, Vector3(-0.4, 0.04, 0.2), 0.8, Kit.CORAL, 0.35)
	return {"root": root, "body": b, "wheels": wheels, "eyes": eyes, "eye_glow": eye_glow, "eye_light": null,
		"lever": lever, "rider": rider, "head": head, "arms": arms}


# --- Custode di ottone (a piedi) ---------------------------------------------

## Automa di una civiltà sepolta negli strati: tronco a botte di ottone con le
## fasce incise, testa a cupola con una sola fessura accesa, spalle a
## campana, pugni a maglio. Il pianeta lo ha ricoperto di cristalli e roccia.
## Guarda +x.
static func keeper(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var body := k.group(root)
	var brass := Kit.GOLD
	var brass_light := Kit.YELLOW
	# Gambe corte e massicce su piedi a zoccolo.
	for z: float in [-0.5, 0.5]:
		k.lathe(body, [Vector2(0.3, 0.0), Vector2(0.34, 0.2), Vector2(0.22, 0.3), Vector2(0.22, 0.86), Vector2(0.3, 1.0), Vector2(0.24, 1.1)],
			Vector3(0, 0, z), brass, 0.6, Vector3.ZERO, 10, 0.0, Kit.RUST_DARK)
		k.box(body, Vector3(0.7, 0.16, 0.5), Vector3(0.1, 0.08, z), Kit.IRON, 0.5)
	# Tronco a botte.
	var torso := k.group(body, Vector3(0, 1.1, 0))
	k.lathe(torso, [Vector2(0.5, 0.0), Vector2(0.74, 0.3), Vector2(0.82, 0.8), Vector2(0.78, 1.3), Vector2(0.6, 1.56), Vector2(0.3, 1.66)],
		Vector3.ZERO, brass, 0.7, Vector3.ZERO, 14, 0.0, Kit.RUST_DARK)
	for y: float in [0.3, 0.8, 1.3]:
		k.lathe(torso, [Vector2(0.77 + (0.05 if y == 0.8 else 0.0), 0.0), Vector2(0.77 + (0.05 if y == 0.8 else 0.0), 0.07)], Vector3(0, y - 0.03, 0),
			Kit.IRON, 0.4, Vector3.ZERO, 14)
	# Il nucleo: una grata davanti, con la luce dentro.
	var core := k.ball(torso, 0.26, Vector3(0.66, 0.84, 0), Kit.TEAL, 0.0, 1.0)
	for i in 4:
		k.box(torso, Vector3(0.05, 0.54, 0.05), Vector3(0.84, 0.84, -0.18 + i * 0.12), Kit.IRON, 0.3)
	var core_light := k.light(torso, Vector3(1.3, 0.9, 0), Kit.TEAL, 3.0, 3.5)
	var core_glow := k.glow(torso, Vector3(1.0, 0.84, 0.3), 1.6, Kit.TEAL, 0.3)
	# Glifi della civiltà di prima, incisi sulla fascia.
	for i in 6:
		var a := -1.0 + i * 0.4
		k.box(torso, Vector3(0.04, 0.16, 0.08), Vector3(cos(a) * 0.86, 1.3, sin(a) * 0.86), Kit.TEAL, 0.0, Vector3(0, -a, 0), 0.8)
	# Testa a cupola con la fessura.
	var head := k.group(torso, Vector3(0, 1.62, 0))
	k.lathe(head, [Vector2(0.36, 0.0), Vector2(0.42, 0.14), Vector2(0.42, 0.34), Vector2(0.32, 0.54), Vector2(0.06, 0.64)],
		Vector3.ZERO, brass_light, 0.6, Vector3.ZERO, 12, 0.0, Kit.RUST)
	k.box(head, Vector3(0.1, 0.08, 0.5), Vector3(0.38, 0.28, 0), Kit.NAVY)
	var eyes: Array = [k.box(head, Vector3(0.06, 0.05, 0.42), Vector3(0.42, 0.28, 0), Color("ffd24a"), 0.0, Vector3.ZERO, 1.0)]
	var eye_glow := k.glow(head, Vector3(0.7, 0.3, 0.3), 1.1, Color("ffd24a"), 0.35)
	k.ring(head, 0.42, 0.05, Vector3(0, 0.14, 0), Kit.IRON, Vector3.ZERO, 0.0, 0.4)
	for z: float in [-0.3, 0.3]:
		k.lathe(head, [Vector2(0.05, 0.0), Vector2(0.03, 0.34), Vector2(0.06, 0.4)], Vector3(-0.1, 0.4, z), Kit.IRON, 0.4, Vector3(z * 1.2, 0, 0), 6)
	# Braccia: spalla a campana, avambraccio lungo, pugno a maglio.
	var arms: Array[Node3D] = []
	for z: float in [-1.0, 1.0]:
		var arm := k.group(torso, Vector3(0, 1.36, z * 0.92))
		k.lathe(arm, [Vector2(0.12, -0.3), Vector2(0.42, -0.2), Vector2(0.46, 0.0), Vector2(0.34, 0.2), Vector2(0.1, 0.26)], Vector3.ZERO,
			brass_light, 0.6, Vector3(z * 0.3, 0, 0), 12, 0.0, Kit.RUST)
		k.tube(arm, PackedVector3Array([Vector3(0, -0.2, z * 0.1), Vector3(0.1, -0.7, z * 0.14), Vector3(0.3, -1.1, z * 0.1)]), [0.14, 0.12, 0.13],
			Vector3.ZERO, Kit.STEEL_DARK, 0.5, 8)
		k.lathe(arm, [Vector2(0.2, 0.0), Vector2(0.28, 0.12), Vector2(0.28, 0.42), Vector2(0.22, 0.5)], Vector3(0.34, -1.6, z * 0.1),
			brass, 0.7, Vector3.ZERO, 10, 0.0, Kit.RUST_DARK)
		k.ring(arm, 0.29, 0.05, Vector3(0.34, -1.3, z * 0.1), Kit.IRON, Vector3.ZERO, 0.0, 0.4)
		arms.append(arm)
	# Il pianeta addosso: croste di roccia e cristalli sulla schiena.
	for c: Array in [[-0.6, 1.2, 0.3, 0.6, -0.6], [-0.7, 0.8, -0.3, 0.5, -0.9], [-0.5, 1.5, -0.1, 0.44, -0.3], [0.1, 1.66, 0.5, 0.36, 0.6]]:
		k.crystal(torso, 0.13, c[3], Vector3(c[0], c[1], c[2]), Vector3(c[2], 0, c[4]))
	for r: Array in [[-0.6, 0.4, 0.4], [-0.5, 1.0, -0.6], [0.2, 0.1, 0.7]]:
		k.blob(torso, [[0.0, 0.18, 0.24, 0.0, 0.0], [0.12, 0.26, 0.3, 0.02, 0.0], [0.22, 0.12, 0.16, 0.0, 0.0]], Vector3(r[0], r[1], r[2]),
			Kit.ROCK_LIGHT, 0.4, Vector3(0.5, r[0] * 2.0, 1.2), 6, 0.0, Kit.ROCK, false)
	return {"root": root, "body": body, "torso": torso, "head": head, "arms": arms, "eyes": eyes, "eye_glow": eye_glow,
		"eye_light": null, "core": core, "core_light": core_light, "core_glow": core_glow}


# --- Larva dell'avidità (a piedi, in gruppo) ---------------------------------

## Verme della vena viva del pianeta: anelli di carne viola con monete e
## schegge d'oro incastrate, bocca tonda a corona di denti, occhietti a
## grappolo. Si alza sulla parte davanti. Guarda +x.
static func larva(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var body := k.group(root)
	var segments: Array[Node3D] = []
	var node := k.group(body, Vector3(-0.9, 0.18, 0))
	for i in 7:
		var t := i / 6.0
		var r := lerpf(0.16, 0.3, sin(t * PI * 0.8 + 0.3))
		k.ball(node, r, Vector3.ZERO, Kit.FLESH if i % 2 == 0 else Kit.FLESH_DARK, 0.5, 0.0, r * 1.7, Kit.ROCK)
		k.ring(node, r * 0.96, 0.04, Vector3(0, 0, 0), Kit.FLESH_DARK, Vector3(0, 0, PI / 2.0), 0.0, 0.4)
		if i in [2, 4]:
			# Una moneta incastrata nella carne.
			k.cyl(node, 0.07, 0.03, Vector3(0.02, r * 0.8, r * 0.35), Kit.YELLOW, 0.3, Vector3(0.5, 0, 0.3), -1.0, 8)
		if i in [1, 3, 5]:
			k.crystal(node, 0.05, 0.2, Vector3(0, r * 0.9, -r * 0.3), Vector3(-0.5, 0, 0.2), Kit.GOLD)
		segments.append(node)
		# Ogni anello è figlio del precedente: la testa si alza.
		node = k.group(node, Vector3(0.26, 0.04 + t * 0.07, 0))
	var head := node
	k.blob(head, [[-0.1, 0.24, 0.24, 0.0, 0.0], [0.08, 0.28, 0.28, 0.0, 0.0], [0.2, 0.2, 0.2, 0.0, 0.0]], Vector3.ZERO, Kit.FLESH, 0.5,
		Vector3(0, 0, -PI / 2.0), 10, 0.0, Kit.FLESH_DARK)
	# Bocca tonda: anello rosso e denti tutto intorno.
	k.cyl(head, 0.16, 0.04, Vector3(0.22, 0, 0), Kit.MAW, 0.0, Vector3(0, 0, PI / 2.0), -1.0, 10, 0.4)
	for a in 8:
		var ang := a * TAU / 8.0
		k.lathe(head, [Vector2(0.03, 0.0), Vector2(0.004, 0.1)], Vector3(0.22, cos(ang) * 0.15, sin(ang) * 0.15), Kit.CREAM, 0.0,
			Vector3(ang, 0, PI / 2.0 + 0.6), 4)
	var eyes: Array = []
	for o: Array in [[0.12, 0.2, 0.12, 0.05], [0.08, 0.24, -0.06, 0.04], [0.14, 0.16, -0.16, 0.035]]:
		eyes.append(k.ball(head, o[3], Vector3(o[0], o[1], o[2]), Color("ffd24a"), 0.0, 1.0))
	var eye_glow := k.glow(head, Vector3(0.3, 0.2, 0.2), 0.7, Color("ffd24a"), 0.3)
	return {"root": root, "body": body, "segments": segments, "head": head, "eyes": eyes, "eye_glow": eye_glow, "eye_light": null}


# --- Animazioni ----------------------------------------------------------------

## Muove le parti di un modello nuovo. "lunge" e "swipe" sono l'attacco (vedi
## stage3d.gd), "spin" quanto girano le ruote in questo fotogramma, "phase"
## sfasa i membri di un gruppo perché non si muovano all'unisono.
static func animate(model: String, d: Dictionary, time: float, lunge: float, swipe: float, spin: float, phase: float) -> void:
	var t := time + phase
	match model:
		"esattore":
			for wheel: Node3D in d["wheels"]:
				wheel.rotate_object_local(Vector3.UP, -spin)
			# Il faro spazza avanti e indietro, e punta dritto quando attacca.
			(d["lamp"] as Node3D).rotation.y = sin(t * 1.3) * 0.5 * (1.0 - clampf(absf(lunge), 0.0, 1.0))
			for i in (d["chains"] as Array).size():
				var chain: Node3D = d["chains"][i]
				chain.rotation.z = sin(t * 4.0 + i) * 0.18 + lunge * 0.3
		"predone":
			for wheel: Node3D in d["wheels"]:
				wheel.rotate_object_local(Vector3.UP, -spin)
			# Pompa la leva; quando attacca si sporge con l'uncino.
			var pump := sin(t * 7.0)
			(d["lever"] as Node3D).rotation.z = pump * 0.32
			var rider: Node3D = d["rider"]
			rider.rotation.z = pump * 0.08 + lunge * 0.35
			rider.position.y = 0.7 + absf(pump) * 0.04
			var arms: Array = d["arms"]
			(arms[0] as Node3D).rotation.z = pump * 0.3
			(arms[1] as Node3D).rotation.z = pump * 0.3 + swipe * 1.4
			(d["head"] as Node3D).rotation.y = sin(t * 0.9) * 0.3
		"custode":
			var breath := sin(t * 1.2)
			var torso: Node3D = d["torso"]
			torso.rotation.z = -lunge * 0.25 + breath * 0.02
			(d["head"] as Node3D).rotation.y = sin(t * 0.6) * 0.25
			var arms: Array = d["arms"]
			(arms[0] as Node3D).rotation.z = sin(t * 1.2) * 0.05
			(arms[1] as Node3D).rotation.z = sin(t * 1.2 + 1.0) * 0.05 + swipe * 1.5
			var pulse := 0.7 + 0.3 * sin(t * 2.0)
			(d["core_light"] as OmniLight3D).light_energy = 3.0 * pulse
			(d["core_glow"] as MeshInstance3D).material_override.set_shader_parameter("strength", 0.3 * pulse)
		"larva":
			# Un'onda corre lungo gli anelli; all'attacco la testa scatta avanti.
			var segments: Array = d["segments"]
			for i in segments.size():
				var s: Node3D = segments[i]
				s.rotation.y = sin(t * 3.0 - i * 0.7) * 0.18
				s.rotation.z = sin(t * 2.2 - i * 0.6) * 0.06 + (0.12 * lunge if i >= 4 else 0.0)
				s.scale = Vector3.ONE * (1.0 + sin(t * 3.0 - i * 0.9) * 0.05)
			(d["head"] as Node3D).rotation.z = -0.3 * swipe
