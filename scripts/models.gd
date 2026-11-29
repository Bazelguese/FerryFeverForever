extends RefCounted
## I modelli, costruiti a codice con i mattoni di kit.gd.
## Tutti guardano verso +x (il nemico viene poi girato) e hanno l'origine a terra.
## Aspetto e dettagli sono PROPOSTE visive, non decisioni di design.

const Kit := preload("res://scripts/kit.gd")

const RAIL_TOP := 0.22


# --- Aiuti per le forme organiche ------------------------------------------

## Curva morbida da "from" a "to", spinta di lato da "bulge".
static func arc(from: Vector3, to: Vector3, bulge: Vector3, steps: int = 8) -> PackedVector3Array:
	var path := PackedVector3Array()
	var control := (from + to) / 2.0 + bulge
	for i in steps + 1:
		var t := float(i) / steps
		path.append(from.lerp(control, t).lerp(control.lerp(to, t), t))
	return path


## Raggi che passano da "a" a "b" lungo un percorso.
static func taper(a: float, b: float, count: int) -> Array:
	var radii: Array = []
	for i in count:
		radii.append(lerpf(a, b, float(i) / maxf(1.0, count - 1.0)))
	return radii


# --- Lavoratore ------------------------------------------------------------

## Minatore con maschera, zaino con bombola e un ceppo spezzato alla caviglia.
static func worker(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	for z: float in [-0.13, 0.13]:
		# Scarpone con suola e puntale, gamba larga con ginocchiera.
		k.blob(root, [[0.0, 0.17, 0.095, 0.06, 0.0], [0.1, 0.17, 0.095, 0.06, 0.0], [0.15, 0.11, 0.09, 0.0, 0.0],
			[0.3, 0.1, 0.09, 0.0, 0.0]], Vector3(0, 0, z), Kit.RUBBER)
		k.blob(root, [[0.0, 0.075, 0.08, 0.0, 0.0], [0.07, 0.075, 0.08, 0.0, 0.0]], Vector3(0.16, 0.02, z), Kit.STEEL, 0.4)
		k.blob(root, [[0.26, 0.1, 0.095, 0.0, 0.0], [0.42, 0.12, 0.105, 0.02, 0.0], [0.5, 0.115, 0.105, 0.03, 0.0],
			[0.66, 0.13, 0.115, 0.0, 0.0], [0.82, 0.12, 0.11, -0.01, 0.0]], Vector3(0, 0, z), Kit.CLOTH_DARK, 0.5)
		k.blob(root, [[0.0, 0.07, 0.085, 0.0, 0.0], [0.06, 0.085, 0.095, 0.0, 0.0], [0.14, 0.07, 0.085, 0.0, 0.0]],
			Vector3(0.08, 0.4, z), Kit.LEATHER, 0.3)
	# Ceppo da schiavo, con la catena spezzata.
	k.ring(root, 0.13, 0.035, Vector3(0, 0.3, 0.13), Kit.IRON, Vector3.ZERO, 0.0, 0.4)
	for i in 4:
		k.ring(root, 0.05, 0.016, Vector3(-0.14 - i * 0.075, 0.26 - i * 0.07 if i < 3 else 0.04, 0.18 + i * 0.03), Kit.IRON,
			Vector3(PI / 2.0, i * 1.2, 0) if i % 2 == 0 else Vector3(0, i * 1.2, 0))

	# Bacino, cintura con fibbia, borse, borraccia.
	k.blob(root, [[0.74, 0.17, 0.22, 0.0, 0.0], [0.9, 0.18, 0.23, 0.0, 0.0]], Vector3.ZERO, Kit.CLOTH_DARK, 0.4)
	k.blob(root, [[0.84, 0.19, 0.24, 0.0, 0.0], [0.92, 0.19, 0.24, 0.0, 0.0]], Vector3.ZERO, Kit.LEATHER, 0.2)
	k.box(root, Vector3(0.04, 0.09, 0.1), Vector3(0.19, 0.88, 0), Kit.GOLD)
	k.loft(root, [[Kit.rrect(0.13, 0.11, 0.03, 2), 0.66], [Kit.rrect(0.14, 0.12, 0.03, 2), 0.84]], Vector3(0.05, 0, 0.27), Kit.LEATHER.darkened(0.2), 0.3)
	k.lathe(root, [Vector2(0.03, 0.0), Vector2(0.085, 0.03), Vector2(0.085, 0.16), Vector2(0.03, 0.2), Vector2(0.025, 0.25)],
		Vector3(-0.1, 0.62, -0.26), Kit.STEEL, 0.5, Vector3.ZERO, 8)
	# Busto: giacca, bretelle incrociate, piastra sul petto.
	k.blob(root, [[0.9, 0.17, 0.21, 0.0, 0.0], [1.08, 0.19, 0.24, 0.01, 0.0], [1.24, 0.2, 0.27, 0.0, 0.0],
		[1.34, 0.17, 0.25, -0.01, 0.0], [1.4, 0.09, 0.11, 0.0, 0.0]], Vector3.ZERO, Kit.CLOTH, 0.5)
	for z: float in [-1.0, 1.0]:
		k.tube(root, PackedVector3Array([Vector3(-0.19, 1.0, -z * 0.1), Vector3(-0.2, 1.3, z * 0.12), Vector3(-0.02, 1.4, z * 0.16),
			Vector3(0.17, 1.3, z * 0.13), Vector3(0.2, 1.1, -z * 0.02), Vector3(0.18, 0.94, -z * 0.14)]), 0.03, Vector3.ZERO, Kit.LEATHER, 0.2, 5)
	k.loft(root, [[Kit.rrect(0.06, 0.22, 0.02, 2), 1.08], [Kit.rrect(0.06, 0.26, 0.02, 2), 1.28]], Vector3(0.2, 0, 0), Kit.STEEL_DARK, 0.5)
	# Zaino con patta, coperta arrotolata, bombola con valvola e tubo fino alla maschera.
	k.loft(root, [[Kit.rrect(0.22, 0.36, 0.06), 0.9], [Kit.rrect(0.26, 0.4, 0.07), 1.2], [Kit.rrect(0.2, 0.36, 0.07), 1.36]],
		Vector3(-0.3, 0, 0), Kit.RUST, 0.5, Vector3.ZERO, true, 0.0, Kit.RUST_DARK)
	k.loft(root, [[Kit.rrect(0.05, 0.3, 0.02, 2), 1.14], [Kit.rrect(0.05, 0.34, 0.02, 2), 1.34]], Vector3(-0.44, 0, 0), Kit.LEATHER, 0.3)
	k.lathe(root, [Vector2(0.04, -0.24), Vector2(0.11, -0.2), Vector2(0.11, 0.2), Vector2(0.04, 0.24)], Vector3(-0.3, 1.46, 0),
		Kit.CLOTH_DARK, 0.4, Kit.Z_AXIS, 8)
	for z: float in [-0.12, 0.12]:
		k.ring(root, 0.12, 0.02, Vector3(-0.3, 1.46, z), Kit.LEATHER, Vector3(PI / 2.0, 0, 0))
	k.lathe(root, [Vector2(0.03, 0.0), Vector2(0.09, 0.05), Vector2(0.09, 0.44), Vector2(0.05, 0.5), Vector2(0.03, 0.56)],
		Vector3(-0.47, 0.86, 0.1), Kit.YELLOW, 0.6, Vector3.ZERO, 8)
	k.ring(root, 0.05, 0.015, Vector3(-0.47, 1.45, 0.1), Kit.CORAL, Vector3.ZERO)
	k.tube(root, PackedVector3Array([Vector3(-0.47, 1.42, 0.1), Vector3(-0.4, 1.56, 0.2), Vector3(-0.1, 1.5, 0.26), Vector3(0.12, 1.42, 0.18),
		Vector3(0.19, 1.44, 0.08)]), 0.028, Vector3.ZERO, Kit.RUBBER, 0.0, 5)
	# Sciarpa rossa con il lembo che pende.
	k.lathe(root, [Vector2(0.15, 0.0), Vector2(0.19, 0.04), Vector2(0.18, 0.1), Vector2(0.13, 0.13)], Vector3(0, 1.36, 0),
		Kit.CORAL, 0.3, Vector3.ZERO, 10, 0.0, Kit.RUST_DARK)
	k.tube(root, PackedVector3Array([Vector3(-0.1, 1.42, -0.16), Vector3(-0.2, 1.3, -0.24), Vector3(-0.22, 1.1, -0.27), Vector3(-0.3, 0.94, -0.3)]),
		[0.06, 0.07, 0.06, 0.03], Vector3.ZERO, Kit.CORAL, 0.3, 5, 0.0, Kit.RUST_DARK)
	# Testa, maschera con due filtri, occhiali che brillano.
	k.ball(root, 0.165, Vector3(0.02, 1.55, 0), Kit.SKIN)
	k.blob(root, [[0.0, 0.1, 0.11, 0.0, 0.0], [0.08, 0.085, 0.1, 0.0, 0.0], [0.14, 0.05, 0.06, 0.0, 0.0]], Vector3(0.1, 1.48, 0),
		Kit.IRON, 0.3, Vector3(0, 0, -PI / 2.0), 8)
	for z: float in [-1.0, 1.0]:
		k.lathe(root, [Vector2(0.04, 0.0), Vector2(0.065, 0.02), Vector2(0.065, 0.1), Vector2(0.05, 0.12)], Vector3(0.17, 1.44, z * 0.09),
			Kit.STEEL_DARK, 0.4, Vector3(z * 1.1, 0, -0.9), 8)
		k.lathe(root, [Vector2(0.065, 0.0), Vector2(0.065, 0.05), Vector2(0.05, 0.06)], Vector3(0.14, 1.59, z * 0.075), Kit.IRON, 0.0, Vector3(0, 0, -PI / 2.0), 8)
		k.lathe(root, [Vector2(0.045, 0.0), Vector2(0.045, 0.015)], Vector3(0.195, 1.59, z * 0.075), Color("ffd070"), 0.0, Vector3(0, 0, -PI / 2.0), 8, 1.0)
	k.ring(root, 0.172, 0.025, Vector3(0.02, 1.59, 0), Kit.LEATHER, Vector3.ZERO)
	# Elmetto a calotta con falda, cresta e lampada.
	k.lathe(root, [Vector2(0.205, 0.0), Vector2(0.21, 0.04), Vector2(0.19, 0.11), Vector2(0.13, 0.17), Vector2(0.04, 0.2)],
		Vector3(0, 1.63, 0), Kit.YELLOW, 0.6, Vector3.ZERO, 12)
	k.lathe(root, [Vector2(0.28, 0.0), Vector2(0.28, 0.025), Vector2(0.2, 0.04)], Vector3(0.03, 1.625, 0), Kit.YELLOW, 0.6, Vector3.ZERO, 12)
	k.tube(root, arc(Vector3(-0.2, 1.67, 0), Vector3(0.2, 1.67, 0), Vector3(0, 0.34, 0), 6), 0.025, Vector3.ZERO, Kit.GOLD, 0.4, 4)
	k.lathe(root, [Vector2(0.04, 0.0), Vector2(0.07, 0.03), Vector2(0.075, 0.09)], Vector3(0.17, 1.74, 0), Kit.IRON, 0.3, Vector3(0, 0, -PI / 2.0), 8)
	k.lathe(root, [Vector2(0.06, 0.0), Vector2(0.06, 0.015)], Vector3(0.262, 1.74, 0), Kit.CREAM, 0.0, Vector3(0, 0, -PI / 2.0), 8, 1.0)
	k.glow(root, Vector3(0.4, 1.74, 0), 0.8, Kit.LAMP, 0.5)
	# Braccio sinistro piegato lungo il fianco, con spallaccio e guanto.
	k.lathe(root, [Vector2(0.13, 0.0), Vector2(0.12, 0.06), Vector2(0.05, 0.1)], Vector3(0, 1.3, -0.3), Kit.STEEL_DARK, 0.5, Vector3(-0.3, 0, 0), 8)
	k.tube(root, PackedVector3Array([Vector3(0, 1.3, -0.3), Vector3(-0.02, 1.08, -0.33), Vector3(0.06, 0.9, -0.31), Vector3(0.16, 0.78, -0.28)]),
		[0.085, 0.075, 0.07, 0.065], Vector3.ZERO, Kit.CLOTH, 0.5, 7)
	k.blob(root, [[0.0, 0.075, 0.07, 0.0, 0.0], [0.07, 0.085, 0.08, 0.0, 0.0], [0.15, 0.06, 0.06, 0.0, 0.0]], Vector3(0.14, 0.8, -0.28),
		Kit.RUBBER, 0.0, Vector3(0, 0, -2.2), 7)
	# Braccio destro col piccone: ruota per colpire.
	var arm := k.group(root, Vector3(0.02, 1.3, 0.31))
	k.lathe(arm, [Vector2(0.13, 0.0), Vector2(0.12, 0.06), Vector2(0.05, 0.1)], Vector3.ZERO, Kit.STEEL_DARK, 0.5, Vector3(0.3, 0, 0), 8)
	k.tube(arm, PackedVector3Array([Vector3.ZERO, Vector3(-0.02, 0.2, 0.02), Vector3(0.0, 0.4, 0.02)]), [0.085, 0.075, 0.065], Vector3.ZERO, Kit.CLOTH, 0.5, 7)
	k.blob(arm, [[0.0, 0.07, 0.07, 0.0, 0.0], [0.08, 0.09, 0.085, 0.0, 0.0], [0.17, 0.07, 0.07, 0.0, 0.0]], Vector3(0, 0.38, 0.02), Kit.RUBBER, 0.0, Vector3.ZERO, 7)
	k.lathe(arm, [Vector2(0.045, 0.0), Vector2(0.036, 0.5), Vector2(0.04, 1.0), Vector2(0.05, 1.06)], Vector3(0, 0.3, 0.03), Kit.WOOD, 0.3, Vector3.ZERO, 6)
	for y: float in [0.4, 0.46, 0.52]:
		k.ring(arm, 0.05, 0.014, Vector3(0, y, 0.03), Kit.LEATHER, Vector3.ZERO)
	k.loft(arm, [[Kit.rrect(0.14, 0.11, 0.03, 2), 1.3], [Kit.rrect(0.12, 0.1, 0.03, 2), 1.42]], Vector3(0, 0, 0.03), Kit.IRON, 0.4)
	for side: float in [-1.0, 1.0]:
		k.tube(arm, arc(Vector3(side * 0.05, 1.37, 0.03), Vector3(side * 0.52, 1.16, 0.03), Vector3(side * 0.08, 0.16, 0), 6),
			[0.055, 0.055, 0.05, 0.045, 0.035, 0.022, 0.008], Vector3.ZERO, Kit.STEEL, 0.5, 5)
	return {"root": root, "arm": arm}


# --- Prova con un pacchetto esterno (Synty POLYGON Starter) ----------------
# I file del pacchetto NON sono nel repository: la licenza non permette di
# ridistribuirli. Se la cartella Assets/ manca, queste funzioni non fanno nulla.

const SYNTY := "res://Assets/Synty/PolygonStarter/Prefabs/"


static func synty_available() -> bool:
	return ResourceLoader.exists(SYNTY + "Characters/SM_Character_Male_01.tscn")


static func synty_prop(k: Kit, parent: Node3D, name: String, pos: Vector3, yaw: float = 0.0, size: float = 1.0,
		grime: float = 0.4) -> Node3D:
	var node: Node3D = load(SYNTY + name + ".tscn").instantiate()
	parent.add_child(node)
	node.position = pos
	node.rotation.y = yaw
	node.scale = Vector3.ONE * size
	k.toonify(node, grime, 0.55, Color(0.9, 0.78, 0.7), Kit.RUST_DARK, 0.42, 0.0)
	return node


## Personaggio del pacchetto al posto del lavoratore. Con "reworked" viene
## ritinto, sporcato e vestito con la nostra attrezzatura.
static func synty_worker(k: Kit, parent: Node3D, reworked: bool) -> Dictionary:
	var root := k.group(parent)
	var model: Node3D = load(SYNTY + "Characters/SM_Character_Male_01.tscn").instantiate()
	model.rotation.y = PI / 2.0
	root.add_child(model)
	var skeleton: Skeleton3D = model.get_node("Skeleton3D")
	# Nel pacchetto le mesh non dichiarano il loro scheletro: senza questo
	# restano ferme a braccia aperte qualunque posa si imposti.
	for mesh in skeleton.find_children("*", "MeshInstance3D", false, false):
		mesh.skeleton = NodePath("..")
	if reworked:
		k.toonify(model, 0.45, 1.0, Color(0.62, 0.72, 0.46), Kit.CLOTH_DARK, 1.0, 0.0)
	else:
		k.toonify(model, 0.0, 0.0, Color.WHITE, Kit.RUST, 1.0)
	var gear := k.group(root, Vector3(0, 0.09, 0))
	var pick := k.group(root)
	# Piccone: lo stesso del nostro lavoratore.
	k.lathe(pick, [Vector2(0.045, 0.0), Vector2(0.036, 0.5), Vector2(0.04, 1.0), Vector2(0.05, 1.06)], Vector3(0, -0.3, 0), Kit.WOOD, 0.3, Vector3.ZERO, 6)
	k.loft(pick, [[Kit.rrect(0.14, 0.11, 0.03, 2), 0.7], [Kit.rrect(0.12, 0.1, 0.03, 2), 0.82]], Vector3.ZERO, Kit.IRON, 0.4)
	for side: float in [-1.0, 1.0]:
		k.tube(pick, arc(Vector3(side * 0.05, 0.77, 0), Vector3(side * 0.52, 0.56, 0), Vector3(side * 0.08, 0.16, 0), 6),
			[0.055, 0.055, 0.05, 0.045, 0.035, 0.022, 0.008], Vector3.ZERO, Kit.STEEL, 0.5, 5)
	if reworked:
		_worker_gear(k, gear)
	var result := {"root": root, "arm": k.group(root), "skeleton": skeleton, "pick": pick, "model": model}
	synty_pose(result, 0.0)
	return result


## Posa di riposo di un osso nello spazio dello scheletro, calcolata risalendo
## i genitori (la funzione del motore, in questa versione, lascia lo scheletro
## in uno stato che ignora le pose impostate dopo).
static func _global_rest(skeleton: Skeleton3D, bone: int) -> Transform3D:
	var t := skeleton.get_bone_rest(bone)
	var parent := skeleton.get_bone_parent(bone)
	while parent >= 0:
		t = skeleton.get_bone_rest(parent) * t
		parent = skeleton.get_bone_parent(parent)
	return t


## Direzione data nello spazio del personaggio (x avanti, z verso destra)
## portata nello spazio dello scheletro del pacchetto (z avanti, x a sinistra).
static func _to_skeleton(v: Vector3) -> Vector3:
	return Vector3(-v.z, v.y, v.x)


## Mette in posa un braccio: "upper" è la direzione dell'omero, "fore" quella
## dell'avambraccio, nello spazio del personaggio. Restituisce la posizione
## della mano nello spazio dello scheletro.
static func _pose_arm(skeleton: Skeleton3D, side: String, upper: Vector3, fore: Vector3) -> Vector3:
	var shoulder := skeleton.find_bone("Shoulder_" + side)
	var elbow := skeleton.find_bone("Elbow_" + side)
	var hand := skeleton.find_bone("Hand_" + side)
	var shoulder_rest := _global_rest(skeleton, shoulder)
	var elbow_rest := _global_rest(skeleton, elbow)
	var hand_rest := _global_rest(skeleton, hand)
	var upper_rest := elbow_rest.origin - shoulder_rest.origin
	var fore_rest := hand_rest.origin - elbow_rest.origin
	var upper_dir := _to_skeleton(upper).normalized()
	var fore_dir := _to_skeleton(fore).normalized()
	var q_upper := Quaternion(upper_rest.normalized(), upper_dir)
	var q_fore := Quaternion(fore_rest.normalized(), fore_dir)
	var parent_rot := _global_rest(skeleton, skeleton.get_bone_parent(shoulder)).basis.get_rotation_quaternion()
	var shoulder_rot := q_upper * shoulder_rest.basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(shoulder, parent_rot.inverse() * shoulder_rot)
	skeleton.set_bone_pose_rotation(elbow, shoulder_rot.inverse() * q_fore * elbow_rest.basis.get_rotation_quaternion())
	return shoulder_rest.origin + upper_dir * upper_rest.length() + fore_dir * fore_rest.length()


## Posa del lavoratore importato. "swing" segue l'animazione del colpo:
## 0 fermo in guardia, verso 1.9 colpo affondato, sotto zero caricamento.
static func synty_pose(d: Dictionary, swing: float) -> void:
	var skeleton: Skeleton3D = d["skeleton"]
	var t := clampf(swing / 1.9, -0.4, 1.0)
	# Sinistro: lungo il fianco, appena piegato.
	_pose_arm(skeleton, "L", Vector3(0.08, -1.0, -0.22), Vector3(0.4, -0.85, -0.05))
	# Destro: in guardia col gomito piegato; nel colpo si stende in avanti e in basso.
	var upper := Vector3(0.2, -0.9, 0.3).lerp(Vector3(0.75, -0.25, 0.2), t)
	var fore := Vector3(0.75, 0.6, -0.1).lerp(Vector3(0.95, -0.25, -0.05), t)
	var hand := _pose_arm(skeleton, "R", upper, fore)
	# Piccone impugnato dal manico: in guardia sta quasi dritto, nel colpo cala.
	var angle := lerpf(deg_to_rad(72.0), deg_to_rad(-25.0), t)
	var handle := Vector3(cos(angle), sin(angle), 0.0)
	var side := Vector3(0, 0, 1)
	var model: Node3D = d["model"]
	var pick: Node3D = d["pick"]
	pick.transform = Transform3D(Basis(handle.cross(side).normalized(), handle, side), model.transform * hand)


## La nostra attrezzatura, da mettere addosso a un personaggio importato.
static func _worker_gear(k: Kit, g: Node3D) -> void:
	# Elmetto con falda, cresta e lampada.
	k.lathe(g, [Vector2(0.215, 0.0), Vector2(0.22, 0.04), Vector2(0.2, 0.11), Vector2(0.13, 0.17), Vector2(0.04, 0.2)],
		Vector3(0, 1.64, 0), Kit.YELLOW, 0.6, Vector3.ZERO, 12)
	k.lathe(g, [Vector2(0.29, 0.0), Vector2(0.29, 0.025), Vector2(0.2, 0.04)], Vector3(0.03, 1.635, 0), Kit.YELLOW, 0.6, Vector3.ZERO, 12)
	k.tube(g, arc(Vector3(-0.21, 1.68, 0), Vector3(0.21, 1.68, 0), Vector3(0, 0.34, 0), 6), 0.025, Vector3.ZERO, Kit.GOLD, 0.4, 4)
	k.lathe(g, [Vector2(0.04, 0.0), Vector2(0.07, 0.03), Vector2(0.075, 0.09)], Vector3(0.18, 1.75, 0), Kit.IRON, 0.3, Vector3(0, 0, -PI / 2.0), 8)
	k.lathe(g, [Vector2(0.06, 0.0), Vector2(0.06, 0.015)], Vector3(0.272, 1.75, 0), Kit.CREAM, 0.0, Vector3(0, 0, -PI / 2.0), 8, 1.0)
	k.glow(g, Vector3(0.4, 1.75, 0), 0.8, Kit.LAMP, 0.5)
	# Maschera con due filtri e occhiali.
	k.blob(g, [[0.0, 0.1, 0.11, 0.0, 0.0], [0.08, 0.085, 0.1, 0.0, 0.0], [0.14, 0.05, 0.06, 0.0, 0.0]], Vector3(0.1, 1.5, 0),
		Kit.IRON, 0.3, Vector3(0, 0, -PI / 2.0), 8)
	for z: float in [-1.0, 1.0]:
		k.lathe(g, [Vector2(0.04, 0.0), Vector2(0.065, 0.02), Vector2(0.065, 0.1), Vector2(0.05, 0.12)], Vector3(0.17, 1.46, z * 0.09),
			Kit.STEEL_DARK, 0.4, Vector3(z * 1.1, 0, -0.9), 8)
		k.lathe(g, [Vector2(0.065, 0.0), Vector2(0.065, 0.05), Vector2(0.05, 0.06)], Vector3(0.12, 1.6, z * 0.075), Kit.IRON, 0.0, Vector3(0, 0, -PI / 2.0), 8)
		k.lathe(g, [Vector2(0.045, 0.0), Vector2(0.045, 0.015)], Vector3(0.175, 1.6, z * 0.075), Color("ffd070"), 0.0, Vector3(0, 0, -PI / 2.0), 8, 1.0)
	# Sciarpa rossa.
	k.lathe(g, [Vector2(0.15, 0.0), Vector2(0.19, 0.04), Vector2(0.18, 0.1), Vector2(0.13, 0.13)], Vector3(0, 1.36, 0),
		Kit.CORAL, 0.3, Vector3.ZERO, 10, 0.0, Kit.RUST_DARK)
	k.tube(g, PackedVector3Array([Vector3(-0.1, 1.42, -0.16), Vector3(-0.2, 1.3, -0.24), Vector3(-0.22, 1.1, -0.27), Vector3(-0.3, 0.94, -0.3)]),
		[0.06, 0.07, 0.06, 0.03], Vector3.ZERO, Kit.CORAL, 0.3, 5, 0.0, Kit.RUST_DARK)
	# Zaino, coperta, bombola e tubo.
	k.loft(g, [[Kit.rrect(0.22, 0.36, 0.06), 0.9], [Kit.rrect(0.26, 0.4, 0.07), 1.2], [Kit.rrect(0.2, 0.36, 0.07), 1.36]],
		Vector3(-0.26, 0, 0), Kit.RUST, 0.5, Vector3.ZERO, true, 0.0, Kit.RUST_DARK)
	k.lathe(g, [Vector2(0.04, -0.24), Vector2(0.11, -0.2), Vector2(0.11, 0.2), Vector2(0.04, 0.24)], Vector3(-0.26, 1.46, 0),
		Kit.CLOTH_DARK, 0.4, Kit.Z_AXIS, 8)
	k.lathe(g, [Vector2(0.03, 0.0), Vector2(0.09, 0.05), Vector2(0.09, 0.44), Vector2(0.05, 0.5), Vector2(0.03, 0.56)],
		Vector3(-0.43, 0.86, 0.1), Kit.YELLOW, 0.6, Vector3.ZERO, 8)
	k.tube(g, PackedVector3Array([Vector3(-0.43, 1.42, 0.1), Vector3(-0.36, 1.56, 0.2), Vector3(-0.1, 1.5, 0.26), Vector3(0.12, 1.44, 0.18),
		Vector3(0.19, 1.46, 0.08)]), 0.028, Vector3.ZERO, Kit.RUBBER, 0.0, 5)
	# Cintura con borsa e ceppo alla caviglia.
	k.blob(g, [[0.84, 0.2, 0.25, 0.0, 0.0], [0.92, 0.2, 0.25, 0.0, 0.0]], Vector3.ZERO, Kit.LEATHER, 0.2)
	k.loft(g, [[Kit.rrect(0.13, 0.11, 0.03, 2), 0.66], [Kit.rrect(0.14, 0.12, 0.03, 2), 0.84]], Vector3(0.05, 0, 0.28), Kit.LEATHER.darkened(0.2), 0.3)
	k.ring(g, 0.13, 0.035, Vector3(-0.02, 0.1, 0.12), Kit.IRON, Vector3.ZERO, 0.0, 0.4)
	for i in 4:
		k.ring(g, 0.05, 0.016, Vector3(-0.16 - i * 0.075, 0.06 - i * 0.03, 0.17 + i * 0.03), Kit.IRON,
			Vector3(PI / 2.0, i * 1.2, 0) if i % 2 == 0 else Vector3(0, i * 1.2, 0))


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
	# Tutta la macchina, ruote comprese: è questo che si rovescia quando deraglia.
	var all := k.group(root)
	var wheels := wheel_set(k, all, [-0.85, 0.0, 0.85], 0.26)
	# La cassa, che balla sulle sospensioni.
	var e := k.group(all)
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
	var needle := k.box(e, Vector3(0.1, 0.02, 0.02), Vector3(0.53, 1.53, 0.78), Kit.CORAL, 0.0, Vector3(0, 0, 0.8))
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
	# Pistoni laterali: gli steli vanno avanti e indietro con le ruote.
	var rods: Array = []
	for z: float in [-0.84, 0.84]:
		k.lathe(e, [Vector2(0.11, 0.0), Vector2(0.11, 0.5), Vector2(0.09, 0.52)], Vector3(-0.7, 0.98, z), Kit.STEEL_DARK, 0.5, Kit.X_AXIS, 8)
		rods.append(k.cyl(e, 0.035, 0.7, Vector3(-1.4, 0.98, z), Kit.CREAM, 0.0, Kit.X_AXIS))
	# Occhio: alloggiamento tornito, palpebra, lente che cambia colore.
	k.lathe(e, [Vector2(0.4, 0.0), Vector2(0.4, 0.12), Vector2(0.34, 0.18), Vector2(0.3, 0.12)], Vector3(-0.75, 1.72, 0.52), Kit.IRON, 0.4,
		Vector3(PI / 2.0 - 0.3, 0, 0), 12)
	k.ring(e, 0.4, 0.06, Vector3(-0.75, 1.76, 0.66), Kit.YELLOW, Vector3(PI / 2.0 - 0.3, 0, 0), 0.0, 0.6)
	var eyes: Array = [k.ball(e, 0.26, Vector3(-0.75, 1.75, 0.62), Kit.CORAL, 0.0, 1.0)]
	for z: float in [-0.32, 0.0, 0.32]:
		eyes.append(k.lathe(e, [Vector2(0.08, 0.0), Vector2(0.1, 0.06)], Vector3(-1.26, 2.14 - absf(z) * 0.3, z), Kit.CORAL, 0.0, Kit.X_AXIS, 8, 1.0))
	k.box(e, Vector3(0.1, 0.3, 0.06), Vector3(-0.82, 1.82, 0.9), Kit.NAVY, 0.0, Vector3(-0.3, 0, 0))
	k.box(e, Vector3(0.66, 0.08, 0.26), Vector3(-0.75, 2.1, 0.66), Kit.IRON, 0.4, Vector3(-0.3, 0, 0.1))
	var eye_glows: Array = [k.glow(e, Vector3(-0.75, 1.8, 1.1), 2.0, Kit.CORAL, 0.35)]

	# L'altro fianco, quello che si vede negli scontri: un secondo occhio, un
	# volano col suo pignone, la scaletta e il finestrino della cabina, una
	# lanterna, un tubo con la valvola, una targa di pericolo.
	k.lathe(e, [Vector2(0.4, 0.0), Vector2(0.4, 0.12), Vector2(0.34, 0.18), Vector2(0.3, 0.12)], Vector3(-0.75, 1.72, -0.52), Kit.IRON, 0.4,
		Vector3(-(PI / 2.0 - 0.3), 0, 0), 12)
	k.ring(e, 0.4, 0.06, Vector3(-0.75, 1.76, -0.66), Kit.YELLOW, Vector3(-(PI / 2.0 - 0.3), 0, 0), 0.0, 0.6)
	eyes.append(k.ball(e, 0.26, Vector3(-0.75, 1.75, -0.62), Kit.CORAL, 0.0, 1.0))
	k.box(e, Vector3(0.1, 0.3, 0.06), Vector3(-0.82, 1.82, -0.9), Kit.NAVY, 0.0, Vector3(0.3, 0, 0))
	k.box(e, Vector3(0.66, 0.08, 0.26), Vector3(-0.75, 2.1, -0.66), Kit.IRON, 0.4, Vector3(0.3, 0, 0.1))
	eye_glows.append(k.glow(e, Vector3(-0.75, 1.8, -1.1), 2.0, Kit.CORAL, 0.35))
	# La luce dell'occhio sta da questa parte: è quella che la telecamera vede.
	var eye_light := k.light(e, Vector3(-0.9, 1.8, -1.4), Kit.CORAL, 3.0, 3.5)
	k.box(e, Vector3(1.3, 0.7, 0.05), Vector3(0.1, 1.12, -0.74), Kit.IRON, 0.5)
	for g: Array in [[-0.05, 1.18, 0.42, 16, Kit.YELLOW, 0.6], [0.52, 1.02, 0.19, 7, Kit.STEEL, -0.6 * 16.0 / 7.0]]:
		var wheel := k.extrude(e, Kit.gear_outline(g[2], g[3], 0.06), 0.08, Vector3(g[0], g[1], -0.8), g[4], 0.6, Kit.Z_AXIS)
		k.cyl(wheel, 0.08, 0.14, Vector3.ZERO, Kit.IRON)
		gears.append({"node": wheel, "ratio": g[5]})
	# Il volano ha un perno fuori centro: girando si vede.
	k.cyl(gears[3]["node"], 0.05, 0.16, Vector3(0.26, 0, 0), Kit.CORAL, 0.4)
	for x: float in [0.96, 1.44]:
		k.box(e, Vector3(0.04, 1.5, 0.04), Vector3(x, 1.55, -0.79), Kit.YELLOW, 0.6)
	for i in 5:
		k.box(e, Vector3(0.5, 0.04, 0.04), Vector3(1.2, 0.95 + i * 0.3, -0.79), Kit.YELLOW, 0.6)
	k.box(e, Vector3(0.6, 0.24, 0.06), Vector3(1.2, 2.3, -0.76), Kit.CORAL, 0.0, Vector3.ZERO, 1.0)
	k.box(e, Vector3(0.05, 0.05, 0.3), Vector3(-1.2, 1.36, -0.82), Kit.IRON, 0.4)
	k.lathe(e, [Vector2(0.09, 0.0), Vector2(0.11, 0.05), Vector2(0.11, 0.2), Vector2(0.04, 0.26)], Vector3(-1.2, 1.08, -0.95), Kit.IRON, 0.4,
		Vector3.ZERO, 6)
	k.ball(e, 0.08, Vector3(-1.2, 1.2, -0.95), Kit.LAMP, 0.0, 1.0)
	k.glow(e, Vector3(-1.2, 1.2, -1.2), 1.1, Kit.LAMP, 0.3)
	k.tube(e, PackedVector3Array([Vector3(0.7, 1.74, -0.8), Vector3(0.3, 1.96, -0.8), Vector3(-0.5, 1.96, -0.78), Vector3(-0.9, 2.2, -0.5)]),
		0.055, Vector3.ZERO, Kit.CORAL, 0.6, 6, 0.0, Kit.RUST_DARK)
	k.ring(e, 0.13, 0.03, Vector3(-0.1, 1.96, -0.9), Kit.YELLOW, Kit.Z_AXIS, 0.0, 0.4)
	k.box(e, Vector3(0.24, 0.03, 0.03), Vector3(-0.1, 1.96, -0.9), Kit.IRON)
	k.box(e, Vector3(0.03, 0.24, 0.03), Vector3(-0.1, 1.96, -0.9), Kit.IRON)
	k.box(e, Vector3(0.44, 0.26, 0.04), Vector3(-0.72, 1.3, -0.75), Kit.YELLOW, 0.5)
	for i in 3:
		k.box(e, Vector3(0.06, 0.3, 0.05), Vector3(-0.86 + i * 0.14, 1.3, -0.76), Kit.NAVY, 0.0, Vector3(0, 0, 0.5))
	for cable: Array in [[1.5, 2.6, -0.72, 0.5, 1.6, -0.8]]:
		var sag := PackedVector3Array()
		for i in 8:
			var t := i / 7.0
			sag.append(Vector3(lerpf(cable[0], cable[3], t), lerpf(cable[1], cable[4], t) - sin(t * PI) * 0.3, lerpf(cable[2], cable[5], t) - sin(t * PI) * 0.1))
		k.tube(e, sag, 0.035, Vector3.ZERO, Kit.FLESH_DARK, 0.3, 5, 0.0, Kit.TEAL.darkened(0.3))
		k.ball(e, 0.06, sag[3], Kit.TEAL, 0.0, 1.0)
		k.ball(e, 0.05, sag[5], Kit.TEAL, 0.0, 1.0)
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
	return {"root": root, "all": all, "body": e, "wheels": wheels, "drill": cone, "ram": pivot, "rods": rods, "needle": needle,
		"eyes": eyes, "gears": gears, "eye_glows": eye_glows, "eye_light": eye_light, "smoke_at": Vector3(0.45, 3.45, -0.15)}


## Quanto è avanti la fine ("death", da 0 a 1) nel momento in cui la trivella,
## deragliata, tocca terra: la scena lo usa per la scossa di quell'istante.
const DRILL_LANDS := 0.6

## Muove la trivella: è una macchina su rotaia, e si muove da macchina.
##   time, delta  il tempo della scena e quanto ne è passato
##   speed        la velocità della corsa
##   bob, spin    quanto sobbalza e quanto gira la punta (dall'officina)
##   rear         quanto sta caricando il colpo (0-1)
##   lunge        l'affondo della scena: sotto zero mentre arretra, 1 all'impatto
##   recoil       il contraccolpo di un colpo subito
##   death        quanto è avanti la fine dopo essere stata battuta (0-1)
##   side         da che parte si rovescia: 1 verso il suo fianco destro, -1 l'altro
static func pose_drill(d: Dictionary, time: float, delta: float, speed: float, bob: float, spin: float, rear: float,
		lunge: float, recoil: float, death: float, side: float) -> void:
	# Battuta: la punta si inceppa e tutto vibra forte, poi esce dal binario,
	# si corica su un fianco, rimbalza appena e resta lì spenta.
	var run := 1.0 - smoothstep(0.0, 0.12, death)
	var seize := smoothstep(0.0, 0.08, death) * (1.0 - smoothstep(0.2, 0.5, death))
	var fall := clampf((death - 0.2) / (DRILL_LANDS - 0.2), 0.0, 1.0)
	var after := maxf(0.0, death - DRILL_LANDS)
	var roll := (fall * fall * 1.4 - sin(after * 24.0) * 0.08 * exp(-after * 8.0)) * side
	var all: Node3D = d["all"]
	all.rotation.x = roll
	all.position = Vector3(0, absf(sin(roll)) * 0.7, -sin(roll) * 0.9)

	# Ruote e pistoni vanno insieme; la punta sale di giri mentre carica e
	# nell'affondo, cala se viene colpita; gli ingranaggi a un colpo si
	# impuntano e scattano all'indietro.
	var slam := maxf(lunge, 0.0)
	var turn := (4.0 + speed * 2.5) * delta * run
	for wheel: Node3D in d["wheels"]:
		wheel.rotate_object_local(Vector3.UP, -turn)
	d["stroke"] = float(d.get("stroke", 0.0)) + turn
	var rods: Array = d["rods"]
	for i in rods.size():
		(rods[i] as Node3D).position.x = -1.4 + sin(float(d["stroke"]) + i * PI) * 0.13
	var rev := maxf(1.0 + rear * 2.5 + slam * 1.5 - recoil * 0.7, 0.15)
	(d["drill"] as Node3D).rotate_object_local(Vector3.UP, delta * (5.0 + speed * 1.2) * spin * rev * run)
	for gear: Dictionary in d["gears"]:
		(gear["node"] as Node3D).rotate_object_local(Vector3.UP,
			delta * (2.0 + speed * 0.5) * float(gear["ratio"]) * maxf(1.0 - recoil * 1.6, -0.4) * run)
	# La punta rientra mentre carica ed esce di scatto nell'affondo.
	(d["ram"] as Node3D).position.x = -2.72 + rear * 0.14 - slam * 0.4
	# Il manometro: la pressione sale mentre carica, e crolla quando si ferma.
	(d["needle"] as Node3D).rotation.z = 0.8 - rear * 1.3 + sin(time * 23.0) * 0.12 * run + (1.0 - run) * 1.5

	# La cassa sulle sospensioni: trema col motore, si siede indietro per
	# caricare, picchia col muso nell'affondo, sbanda via da chi la colpisce.
	var body: Node3D = d["body"]
	var shudder := sin(time * 61.0) * (0.004 * run + 0.035 * seize)
	body.position = Vector3(shudder, sin(time * 8.0 + 1.0) * 0.012 * bob * run + recoil * 0.05, 0)
	body.rotation = Vector3(sin(time * 2.1) * 0.008 * run + recoil * 0.07 * side, 0,
		sin(time * 3.3) * 0.006 * run - rear * 0.06 + slam * 0.05)


# --- Mostro a piedi (nemico segnaposto) ------------------------------------

## Creatura gobba cresciuta nello strato: muscoli viola, teschio lungo con le
## corna, gabbia toracica aperta con una luce dentro, cristalli sulla schiena,
## e addosso i resti di chi c'era prima. Guarda +x (la scena lo gira).
static func monster(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var body := k.group(root)
	var belly := Color("c58bc0")
	# Zampe piegate all'indietro, piede largo, artigli ricurvi.
	for z: float in [-0.52, 0.52]:
		k.tube(body, PackedVector3Array([Vector3(-0.1, 1.5, z), Vector3(0.36, 1.05, z * 1.1), Vector3(0.1, 0.5, z * 1.15),
			Vector3(0.3, 0.14, z * 1.15)]), [0.36, 0.3, 0.19, 0.17], Vector3.ZERO, Kit.FLESH, 0.6, 9, 0.0, Kit.FLESH_DARK)
		k.blob(body, [[0.0, 0.34, 0.24, 0.0, 0.0], [0.1, 0.34, 0.24, 0.0, 0.0], [0.2, 0.2, 0.18, -0.08, 0.0]], Vector3(0.46, 0, z * 1.15),
			Kit.FLESH_DARK, 0.4, Vector3.ZERO, 9, 0.0, Kit.ROCK)
		k.blob(body, [[0.0, 0.1, 0.12, 0.0, 0.0], [0.2, 0.16, 0.16, 0.0, 0.0], [0.34, 0.08, 0.1, 0.0, 0.0]], Vector3(0.36, 0.92, z * 1.12),
			Kit.BONE, 0.4, Vector3(0, 0, -1.2), 7, 0.0, Kit.FLESH_DARK)
		for c: float in [-0.17, 0.0, 0.17]:
			k.tube(body, arc(Vector3(0.74, 0.1, z * 1.15 + c), Vector3(1.12, 0.02, z * 1.15 + c * 1.3), Vector3(0.04, 0.16, 0), 5),
				taper(0.07, 0.008, 6), Vector3.ZERO, Kit.BONE, 0.0, 5)

	# Tutto ciò che sta sopra le zampe gira attorno al bacino: così può
	# impennarsi restando piantato a terra. I pezzi si aggiungono a "u" con le
	# coordinate di sempre.
	var hip := Vector3(-0.1, 1.5, 0)
	var upper := k.group(body, hip)
	var u := k.group(upper, -hip)
	# Torso: bacino stretto, petto enorme, gobba che sale dietro.
	var torso := k.group(u, Vector3(0.1, 1.9, 0), Vector3(0, 0, -0.5))
	k.blob(torso, [[-1.05, 0.34, 0.4, 0.0, 0.0], [-0.7, 0.62, 0.7, 0.0, 0.0], [-0.2, 0.9, 1.0, -0.04, 0.0], [0.3, 0.98, 1.08, -0.12, 0.0],
		[0.75, 0.8, 0.9, -0.26, 0.0], [1.05, 0.48, 0.56, -0.34, 0.0], [1.2, 0.16, 0.2, -0.36, 0.0]], Vector3.ZERO, Kit.FLESH, 0.6,
		Vector3.ZERO, 14, 0.0, Kit.FLESH_DARK)
	k.blob(torso, [[-0.9, 0.26, 0.32, 0.26, 0.0], [-0.5, 0.42, 0.52, 0.36, 0.0], [-0.1, 0.36, 0.44, 0.5, 0.0]], Vector3.ZERO, belly, 0.4,
		Vector3.ZERO, 10, 0.0, Kit.FLESH)
	# Gabbia toracica aperta: costole curve attorno a un nucleo che pulsa.
	k.ball(torso, 0.44, Vector3(0.5, 0.3, 0), Kit.TEAL, 0.0, 1.0)
	for i in 5:
		var y := -0.06 + i * 0.2
		var reach := 0.74 - absf(i - 2.0) * 0.07
		for z: float in [-1.0, 1.0]:
			k.tube(torso, arc(Vector3(0.36, y + 0.06, z * reach), Vector3(0.98, y - 0.04, z * 0.07), Vector3(0.34, 0.0, z * 0.3), 7),
				taper(0.075, 0.03, 8), Vector3.ZERO, Kit.BONE, 0.35, 5, 0.0, Kit.FLESH_DARK)
	k.tube(torso, PackedVector3Array([Vector3(0.96, -0.2, 0), Vector3(1.02, 0.3, 0), Vector3(0.96, 0.84, 0)]), [0.05, 0.07, 0.05], Vector3.ZERO,
		Kit.BONE, 0.35, 5, 0.0, Kit.FLESH_DARK)
	var chest_light := k.light(torso, Vector3(1.3, 0.3, 0), Kit.TEAL, 4.0, 4.0)
	var chest_glow := k.glow(torso, Vector3(0.95, 0.3, 0.4), 2.2, Kit.TEAL, 0.3)
	# Cresta di spine d'osso lungo la schiena, cristalli, croste di roccia.
	for i in 7:
		var t := i / 6.0
		var at := Vector3(-0.86 - sin(t * PI) * 0.34 + t * 0.2, -0.5 + t * 1.6, 0)
		k.tube(torso, arc(at, at + Vector3(-0.5 + t * 0.2, 0.36 - absf(t - 0.5) * 0.2, 0), Vector3(0, 0.12, 0), 4),
			taper(0.09, 0.008, 5), Vector3.ZERO, Kit.BONE, 0.3, 5, 0.0, Kit.FLESH_DARK)
	for c: Array in [[-0.56, 1.1, 0.36, 1.0, 0.5], [-0.8, 0.66, 0.5, 0.8, 0.9], [-0.84, 0.5, -0.5, 0.84, 1.0],
			[-0.3, 1.2, -0.36, 0.6, 0.2], [-0.94, 0.1, 0.4, 0.66, 1.3], [-0.9, -0.2, -0.36, 0.56, 1.4]]:
		k.crystal(torso, 0.17, c[3], Vector3(c[0], c[1], c[2]), Vector3(c[2], 0, c[4]))
	for r: Array in [[-0.5, 0.2, 0.84], [-0.3, -0.4, -0.86], [0.0, 0.86, 0.74], [-0.76, 0.4, 0.0]]:
		k.blob(torso, [[0.0, 0.2, 0.26, 0.0, 0.0], [0.14, 0.3, 0.34, 0.03, 0.0], [0.26, 0.14, 0.2, 0.0, 0.03]], Vector3(r[0], r[1], r[2]),
			Kit.ROCK_LIGHT, 0.4, Vector3(0.6, r[0] * 3.0, 1.3), 6, 0.0, Kit.ROCK, false)
	k.light(torso, Vector3(-0.9, 1.4, 0), Kit.TEAL, 2.5, 3.5)
	# Coda che striscia a terra: gira attorno alla sua radice.
	var tail := k.group(body, Vector3(-0.5, 1.3, 0))
	k.tube(tail, PackedVector3Array([Vector3.ZERO, Vector3(-0.6, -0.5, 0.1), Vector3(-1.1, -1.0, 0.3), Vector3(-1.6, -1.16, 0.2),
		Vector3(-2.1, -1.2, -0.1), Vector3(-2.4, -1.14, -0.4)]), [0.36, 0.3, 0.22, 0.16, 0.1, 0.03], Vector3.ZERO, Kit.FLESH, 0.6, 8, 0.0, Kit.FLESH_DARK)
	k.crystal(tail, 0.1, 0.5, Vector3(-2.46, -1.0, -0.46), Vector3(0.6, 0, 0.9))
	# Viticci che ondeggiano, con la punta che brilla.
	var tendrils: Array = []
	for t: Array in [[-0.9, -0.1, 0.5], [-0.95, 0.4, -0.4], [-0.8, -0.5, -0.1]]:
		var chain: Array[Node3D] = []
		var node := k.group(torso, Vector3(t[0], t[1], t[2]), Vector3(0, 0, 1.2))
		for i in 6:
			var r0 := 0.085 - i * 0.012
			k.lathe(node, [Vector2(r0, 0.0), Vector2(r0 + 0.012, 0.16), Vector2(r0 - 0.012, 0.32)], Vector3.ZERO, Kit.FLESH_DARK, 0.4,
				Vector3.ZERO, 6, 0.0, Kit.TEAL.darkened(0.4))
			chain.append(node)
			node = k.group(node, Vector3(0, 0.32, 0))
		k.ball(node, 0.07, Vector3.ZERO, Kit.TEAL, 0.0, 1.0)
		tendrils.append(chain)
	# Collo.
	k.tube(u, PackedVector3Array([Vector3(0.5, 2.3, 0), Vector3(0.8, 2.1, 0), Vector3(1.0, 1.9, 0)]), [0.4, 0.34, 0.3], Vector3.ZERO,
		Kit.FLESH_DARK, 0.5, 9, 0.0, Kit.ROCK)

	# Testa: teschio allungato, orbite, occhi a grappolo, zanne, mascella.
	var head := k.group(u, Vector3(1.05, 1.86, 0))
	var forward := Vector3(0, 0, -PI / 2.0)
	k.blob(head, [[-0.4, 0.26, 0.3, 0.0, 0.0], [-0.1, 0.4, 0.42, 0.04, 0.0], [0.25, 0.36, 0.38, 0.03, 0.0], [0.55, 0.24, 0.28, -0.03, 0.0],
		[0.8, 0.17, 0.2, -0.06, 0.0], [0.9, 0.08, 0.1, -0.07, 0.0]], Vector3.ZERO, Kit.BONE, 0.45, forward, 12, 0.0, Kit.FLESH_DARK)
	k.blob(head, [[0.0, 0.2, 0.26, 0.0, 0.0], [0.3, 0.26, 0.3, 0.0, 0.0], [0.5, 0.14, 0.2, 0.0, 0.0]], Vector3(-0.1, 0.22, 0), Kit.FLESH_DARK, 0.4,
		forward, 8, 0.0, Kit.ROCK)
	k.box(head, Vector3(0.6, 0.12, 0.34), Vector3(0.42, -0.2, 0), Kit.MAW, 0.0, Vector3.ZERO, 0.4)
	for z: float in [-0.19, -0.1, 0.0, 0.1, 0.19]:
		k.lathe(head, [Vector2(0.05, 0.0), Vector2(0.005, 0.26 - absf(z) * 0.5)], Vector3(0.66 + absf(z) * 0.3, -0.16, z), Kit.CREAM, 0.0, Vector3(0, 0, PI), 5)
	for z: float in [-0.26, 0.26]:
		k.lathe(head, [Vector2(0.05, 0.0), Vector2(0.005, 0.2)], Vector3(0.36, -0.2, z), Kit.CREAM, 0.0, Vector3(0, 0, PI), 5)
		k.ball(head, 0.13, Vector3(0.2, 0.14, z * 1.3), Kit.NAVY)
	var jaw := k.group(head, Vector3(-0.1, -0.24, 0))
	k.blob(jaw, [[0.0, 0.14, 0.3, 0.0, 0.0], [0.4, 0.14, 0.28, 0.0, 0.0], [0.72, 0.1, 0.2, 0.02, 0.0], [0.86, 0.05, 0.1, 0.03, 0.0]], Vector3(0, -0.06, 0),
		Kit.BONE, 0.45, forward, 10, 0.0, Kit.FLESH_DARK)
	for z: float in [-0.17, -0.08, 0.02, 0.12]:
		k.lathe(jaw, [Vector2(0.045, 0.0), Vector2(0.005, 0.22)], Vector3(0.7 - absf(z) * 0.4, 0.02, z), Kit.CREAM, 0.0, Vector3.ZERO, 5)
	var eyes: Array = []
	for o: Array in [[0.2, 0.15, 0.36, 0.11], [0.4, 0.22, 0.3, 0.07], [0.06, 0.32, 0.3, 0.07], [0.5, 0.1, 0.27, 0.05],
			[0.2, 0.15, -0.36, 0.11], [0.42, 0.24, -0.28, 0.06], [0.3, 0.38, 0.1, 0.05]]:
		eyes.append(k.ball(head, o[3], Vector3(o[0], o[1], o[2]), Color("ffd24a"), 0.0, 1.0))
	var eye_glow := k.glow(head, Vector3(0.4, 0.2, 0.55), 1.3, Color("ffd24a"), 0.35)
	# Corna che girano all'indietro e un paio più piccolo.
	for z: float in [-1.0, 1.0]:
		k.tube(head, PackedVector3Array([Vector3(-0.1, 0.34, z * 0.26), Vector3(-0.3, 0.7, z * 0.5), Vector3(-0.7, 0.86, z * 0.66),
			Vector3(-1.0, 0.66, z * 0.7), Vector3(-1.06, 0.36, z * 0.62)]), [0.13, 0.115, 0.09, 0.06, 0.015], Vector3.ZERO, Kit.BONE, 0.4, 6, 0.0, Kit.FLESH_DARK)
		k.tube(head, arc(Vector3(0.14, 0.36, z * 0.2), Vector3(0.3, 0.76, z * 0.36), Vector3(-0.1, 0.1, 0), 4), taper(0.06, 0.008, 5),
			Vector3.ZERO, Kit.BONE, 0.3, 5, 0.0, Kit.FLESH_DARK)
	# L'elmetto di un minatore rimasto infilzato su un corno.
	k.lathe(head, [Vector2(0.2, 0.0), Vector2(0.2, 0.04), Vector2(0.17, 0.11), Vector2(0.05, 0.17)], Vector3(-0.66, 0.92, 0.7), Kit.YELLOW, 0.9,
		Vector3(0.6, 0, 0.7), 10)

	# Braccia da gorilla: spalla grossa, avambraccio più largo, mano con artigli.
	var arms: Array[Node3D] = []
	for z: float in [-1.0, 1.0]:
		var arm := k.group(u, Vector3(0.5, 2.3, z * 0.96))
		k.ball(arm, 0.4, Vector3.ZERO, Kit.FLESH, 0.6, 0.0, -1.0, Kit.FLESH_DARK)
		k.tube(arm, PackedVector3Array([Vector3.ZERO, Vector3(0.1, -0.5, z * 0.06), Vector3(0.24, -0.96, z * 0.08), Vector3(0.5, -1.4, z * 0.04),
			Vector3(0.74, -1.8, 0)]), [0.34, 0.27, 0.24, 0.34, 0.3], Vector3.ZERO, Kit.FLESH, 0.6, 9, 0.0, Kit.FLESH_DARK)
		k.tube(arm, arc(Vector3(0.2, -0.96, z * 0.08), Vector3(-0.2, -0.7, z * 0.3), Vector3(-0.1, -0.16, 0), 4), taper(0.1, 0.008, 5),
			Vector3.ZERO, Kit.BONE, 0.3, 5, 0.0, Kit.FLESH_DARK)
		k.blob(arm, [[0.0, 0.26, 0.3, 0.0, 0.0], [0.16, 0.3, 0.32, 0.04, 0.0], [0.3, 0.2, 0.26, 0.1, 0.0]], Vector3(0.7, -2.1, 0), Kit.FLESH_DARK, 0.5,
			Vector3.ZERO, 9, 0.0, Kit.ROCK)
		for c: float in [-0.2, 0.0, 0.2]:
			k.tube(arm, arc(Vector3(0.96, -1.96, c), Vector3(1.5, -2.24, c * 1.4), Vector3(0.12, 0.2, 0), 6), taper(0.09, 0.008, 7),
				Vector3.ZERO, Kit.BONE, 0.0, 5)
		if z > 0.0:
			# Ceppo e catena al polso: forse un tempo era uno di loro.
			k.ring(arm, 0.4, 0.07, Vector3(0.5, -1.4, 0.04), Kit.IRON, Vector3(0, 0, 0.5), 0.0, 0.5)
			for i in 5:
				k.ring(arm, 0.08, 0.025, Vector3(0.4, -1.56 - i * 0.12, 0.4), Kit.IRON,
					Vector3(PI / 2.0, 0, 0) if i % 2 == 0 else Vector3(PI / 2.0, PI / 2.0, 0), 0.0, 0.5)
		arms.append(arm)
	return {"root": root, "body": body, "upper": upper, "hip": hip, "torso": torso, "head": head, "jaw": jaw, "arms": arms,
		"tail": tail, "tendrils": tendrils, "eyes": eyes, "eye_glow": eye_glow, "chest_light": chest_light,
		"chest_glow": chest_glow}


## Quanto è avanti la caduta ("death", da 0 a 1) nel momento in cui il mostro
## tocca terra: la scena lo usa per far tremare tutto in quell'istante.
const MONSTER_LANDS := 0.56

## Muove il mostro. Sta su quattro appoggi, con le mani a terra: i suoi
## movimenti sono scritti qui apposta, non vengono da uno scheletro umano.
##   time     il tempo della scena
##   breath   quanto respira, "wave" quanto ondeggiano i viticci (dall'officina)
##   rear     quanto è impennato per caricare il colpo (0-1)
##   lunge    l'affondo della scena: sotto zero mentre arretra, 1 all'impatto
##   recoil   il contraccolpo di un colpo subito
##   death    quanto è avanti la caduta dopo essere stato battuto (0-1)
##   raise    quanto alza le braccia quando si impenna (dall'officina)
static func pose_monster(d: Dictionary, time: float, breath: float, wave: float, rear: float, lunge: float, recoil: float,
		death: float, raise: float) -> void:
	var body: Node3D = d["body"]
	var upper: Node3D = d["upper"]
	var head: Node3D = d["head"]
	var jaw: Node3D = d["jaw"]
	var tail: Node3D = d["tail"]
	var arms: Array = d["arms"]
	# Battuto: un ultimo sussulto con la testa in alto, poi si rovescia su un
	# fianco come un albero abbattuto, rimbalza appena e resta lì, molle.
	var alive := 1.0 - smoothstep(0.0, 0.18, death)
	var gasp := smoothstep(0.0, 0.14, death) * (1.0 - smoothstep(0.26, 0.46, death))
	var fall := clampf((death - 0.2) / (MONSTER_LANDS - 0.2), 0.0, 1.0)
	var after := maxf(0.0, death - MONSTER_LANDS)
	var roll := fall * fall * 1.42 - sin(after * 26.0) * 0.07 * exp(-after * 9.0)
	var limp := smoothstep(0.45, 0.9, death)
	body.rotation.x = roll
	body.position = Vector3(0, sin(roll) * 0.8, -sin(roll) * 1.2)

	# Da vivo: respira, sposta il peso da un lato all'altro, ogni tanto ringhia.
	var air := sin(time * 1.6) * breath * alive
	var sway := sin(time * 0.8) * alive
	var beat := fmod(time, 7.0)
	var snarl := (sin(beat / 0.7 * PI) if beat < 0.7 else 0.0) * alive * (1.0 - clampf(absf(lunge) * 4.0 + rear, 0.0, 1.0))
	var slam := maxf(lunge, 0.0)
	rear = maxf(rear, gasp * 0.8)
	(d["torso"] as Node3D).scale = Vector3(1.0 + air * 0.025, 1.0 + air * 0.035, 1.0 + air * 0.025)
	# Il busto: si impenna per caricare, si schiaccia nell'impatto, sobbalza
	# all'indietro se colpito.
	upper.position = (d["hip"] as Vector3) + Vector3(snarl * 0.1, air * 0.02, sway * 0.04)
	upper.rotation = Vector3(sway * 0.035, 0, rear * 0.34 - slam * 0.16 + recoil * 0.2 - snarl * 0.05)
	# Le braccia: piantate a terra da fermo (restano dritte mentre il busto
	# dondola), in alto tutte e due quando si impenna, giù di schianto.
	for i in arms.size():
		var arm: Node3D = arms[i]
		arm.rotation = Vector3(-sway * 0.035 + limp * (0.5 if i == 1 else -0.2), 0,
			sin(time * 1.3 + i) * 0.04 * alive + rear * raise - slam * 0.22 + recoil * 0.3 + limp * 0.45)
	# Testa e mascella.
	head.position.y = 1.86 + air * 0.04
	head.rotation = Vector3(limp * 0.35, 0,
		sin(time * 0.9) * 0.08 * alive - lunge * 0.3 + rear * 0.3 + recoil * 0.45 - snarl * 0.18 - limp * 0.3)
	jaw.rotation.z = -0.12 - absf(sin(time * 1.1)) * 0.12 * alive - maxf(lunge, 0.0) * 0.7 - rear * 0.55 - recoil * 0.35 \
		- snarl * 0.55 - limp * 0.4
	# La coda spazza il terreno, e frusta quando viene colpito.
	tail.rotation = Vector3(0, sin(time * 0.9 + 1.0) * 0.12 * alive + sin(time * 31.0) * recoil * 0.22 - rear * 0.2, -rear * 0.1)
	# I viticci ondeggiano; da battuto si afflosciano.
	var tendrils: Array = d["tendrils"]
	for t in tendrils.size():
		var chain: Array = tendrils[t]
		for i in chain.size():
			if i > 0:
				chain[i].rotation.z = sin(time * 1.7 + i * 0.7 + t * 2.0) * 0.3 * wave * alive - limp * 0.3
				chain[i].rotation.x = cos(time * 1.3 + i * 0.6 + t) * 0.25 * wave * alive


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
