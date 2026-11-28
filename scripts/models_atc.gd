extends RefCounted
## Modelli di Absolute Treasure Corp.: i due personaggi e i due mezzi.
## Costruiti a codice con gli stessi mattoni degli altri (kit.gd).
##
## L'aspetto è una PROPOSTA ricavata dai nomi e dagli stili di gioco: non è
## una decisione di design. Tutti guardano verso +x.
##
## Un personaggio restituisce {"root", "arm"}: "arm" è il braccio che colpisce.
## Se invece è un burattino (puppet.gd) restituisce {"root", "puppet", "moves"}:
## "moves" dice quali animazioni usa per stare fermo, colpire ed essere colpito.
## Un mezzo restituisce {"root", "body", "wheels", "seat"}: "body" ondeggia,
## "seat" è dove sta in piedi il personaggio (dentro "body").

const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")
const Tweaks := preload("res://scripts/model_tweaks.gd")
const Puppet := preload("res://scripts/puppet.gd")

const FORWARD := Vector3(0, 0, -PI / 2.0)


## Ogni modello esce da qui già con i ritocchi dell'officina (model_tweaks.gd).
static func character(k: Kit, parent: Node3D, id: String) -> Dictionary:
	var d: Dictionary
	match id:
		"junkiddo":
			d = junkiddo(k, parent)
		"junking":
			d = junking(k, parent)
		_:
			d = Models.worker(k, parent)
	Tweaks.apply(k, d, id)
	return d


static func vehicle(k: Kit, parent: Node3D, id: String) -> Dictionary:
	var d: Dictionary
	match id:
		"atsniffer42b":
			d = atsniffer42b(k, parent)
		"turbodiesel69":
			d = turbodiesel69(k, parent)
		_:
			d = Models.cart(k, parent)
			d["seat"] = Vector3(0.42, 1.0, 0.05)
	Tweaks.apply(k, d, id)
	return d


# --- Pose -------------------------------------------------------------------

## Crea un perno: restituisce [perno, interno]. Le parti si aggiungono a
## "interno" con le coordinate di sempre, e ruotano attorno al punto "at".
static func _pivot(k: Kit, parent: Node3D, at: Vector3) -> Array:
	var pivot := k.group(parent, at)
	return [pivot, k.group(pivot, -at)]


## Muove un personaggio: respiro, sguardo, peso che si sposta, e il colpo.
## "swing" segue l'animazione del colpo della scena: 0 fermo, verso 1.9 colpo
## affondato, sotto zero caricamento.
## "recoil" è il contraccolpo della scena: sale di scatto quando viene colpito.
static func pose(d: Dictionary, swing: float, time: float, recoil: float = 0.0) -> void:
	if d.has("puppet"):
		_pose_puppet(d, swing, time, recoil)
		return
	if not d.has("rig"):
		if d.has("arm"):
			d["arm"].rotation.z = -0.5 - swing
		return
	var r: Dictionary = d["rig"]
	var t := clampf(swing / 1.9, -0.4, 1.0)
	var tempo: float = r["tempo"]
	var upper: Node3D = r["upper"]
	var head: Node3D = r["head"]
	var calm := 1.0 - clampf(absf(t), 0.0, 1.0)
	# Busto: respira, si sposta di peso, e nel colpo si butta in avanti.
	upper.position.y = float(r["hip"]) + sin(time * 2.0 * tempo) * float(r["breath"])
	upper.rotation.z = sin(time * 1.1 * tempo) * float(r["sway"]) - t * 0.3
	upper.rotation.y = sin(time * 0.6 * tempo + 1.0) * 0.1 * calm + t * 0.35
	upper.rotation.x = sin(time * 0.8 * tempo) * float(r["sway"])
	# Testa: si guarda attorno; nel colpo fissa il bersaglio.
	head.rotation.y = (sin(time * 0.7 * tempo) + sin(time * 0.31 * tempo + 2.0) * 0.6) * 0.3 * calm
	head.rotation.z = sin(time * 0.9 * tempo + 0.7) * 0.06 * calm
	# Braccio dell'arma: spalla, gomito e polso passano dalla posa di riposo
	# a quella del colpo.
	var rest: Vector3 = r["rest"]
	var strike: Vector3 = r["strike"]
	var angles := rest.lerp(strike, t)
	d["arm"].rotation.z = angles.x + sin(time * 1.3 * tempo) * 0.05 * calm
	r["forearm"].rotation.z = angles.y + sin(time * 1.7 * tempo + 0.4) * 0.06 * calm
	r["weapon"].rotation.z = angles.z + sin(time * 1.1 * tempo + 1.3) * float(r["weapon_sway"]) * calm
	# L'altro braccio dondola per conto suo.
	r["off_arm"].rotation.z = sin(time * 1.2 * tempo + 2.0) * 0.12 * calm - t * 0.5
	r["off_arm"].rotation.x = sin(time * 0.9 * tempo) * 0.05


## Un burattino non si mette in posa a mano: gli si dice quando parte il colpo
## e quando viene colpito, e lo scheletro fa il resto.
static func _pose_puppet(d: Dictionary, swing: float, time: float, recoil: float) -> void:
	var p: Dictionary = d["puppet"]
	var moves: Dictionary = d["moves"]
	if absf(swing) > 0.05 and float(d.get("swing_before", 0.0)) <= 0.05:
		var strike: Array = moves["strike"]
		Puppet.act(p, strike[0], strike[1], strike[2])
	elif recoil > float(d.get("recoil_before", 0.0)) + 0.05 and absf(swing) <= 0.05:
		var hit: Array = moves["hit"]
		Puppet.act(p, hit[0], hit[1], hit[2])
	d["swing_before"] = absf(swing)
	d["recoil_before"] = recoil
	Puppet.tick(p, time)


## Muove le parti di un mezzo che hanno vita propria (parabola, muso, motore).
static func animate_vehicle(d: Dictionary, time: float, delta: float) -> void:
	for spinner: Array in d.get("spinners", []):
		spinner[0].rotate_y(delta * float(spinner[1]))
	if d.has("snout"):
		# Annusa: il muso oscilla e ogni tanto si alza di scatto.
		var sniff := maxf(0.0, sin(time * 0.9)) * sin(time * 9.0) * 0.03
		d["snout"].rotation.y = sin(time * 1.3) * 0.07
		d["snout"].rotation.z = float(d["snout_rest"]) + sin(time * 0.8) * 0.04 + sniff
	if d.has("engine"):
		# Motore al minimo: trema, e le fiamme degli scarichi pulsano.
		d["engine"].position = Vector3(sin(time * 41.0) * 0.004, sin(time * 37.0) * 0.007, 0)
		for flame: Node3D in d.get("flames", []):
			flame.scale = Vector3.ONE * (1.0 + sin(time * 23.0 + flame.position.x * 9.0) * 0.35)


# --- Junkiddo --------------------------------------------------------------

## Ragazzino magro e svelto: pentola in testa, occhialoni, felpa rossa troppo
## grande, tanica sulla schiena con le fiale dell'iniezione, piede di porco
## appoggiato alla spalla. Non sta mai fermo.
##
## Questa è la versione di prima, mossa da perni: resta solo per le tavole di
## confronto (proposte/modelli.gd) finché non si decide. Quella in uso è
## junkiddo(), più sotto, appesa a uno scheletro.
static func junkiddo_perni(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var g := k.group(root)
	g.scale = Vector3.ONE * 0.82
	for z: float in [-0.12, 0.12]:
		# Scarponi troppo grandi, gambe sottili, ginocchiere gialle.
		k.blob(g, [[0.0, 0.2, 0.11, 0.07, 0.0], [0.12, 0.2, 0.11, 0.07, 0.0], [0.2, 0.11, 0.1, 0.0, 0.0],
			[0.3, 0.1, 0.09, 0.0, 0.0]], Vector3(0, 0, z), Kit.RUBBER)
		k.blob(g, [[0.0, 0.08, 0.09, 0.0, 0.0], [0.08, 0.08, 0.09, 0.0, 0.0]], Vector3(0.2, 0.02, z), Kit.CORAL, 0.3)
		k.blob(g, [[0.26, 0.075, 0.075, 0.0, 0.0], [0.5, 0.08, 0.08, 0.02, 0.0], [0.74, 0.1, 0.095, 0.0, 0.0]],
			Vector3(0, 0, z), Kit.STEEL_DARK, 0.4)
		k.blob(g, [[0.0, 0.07, 0.085, 0.0, 0.0], [0.07, 0.09, 0.1, 0.0, 0.0], [0.15, 0.07, 0.085, 0.0, 0.0]],
			Vector3(0.07, 0.42, z), Kit.YELLOW, 0.5)
	# Pantaloncini e cintura con le bombolette.
	k.blob(g, [[0.66, 0.15, 0.2, 0.0, 0.0], [0.86, 0.16, 0.21, 0.0, 0.0]], Vector3.ZERO, Kit.CLOTH_DARK, 0.5)
	k.blob(g, [[0.82, 0.17, 0.22, 0.0, 0.0], [0.89, 0.17, 0.22, 0.0, 0.0]], Vector3.ZERO, Kit.LEATHER, 0.2)
	for i in 3:
		k.lathe(g, [Vector2(0.04, 0.0), Vector2(0.04, 0.13), Vector2(0.02, 0.16)], Vector3(0.1 - i * 0.1, 0.7, 0.24),
			[Kit.TEAL, Kit.YELLOW, Kit.CORAL][i], 0.2, Vector3.ZERO, 6)

	# Dalla vita in su tutto ruota attorno al bacino.
	var hip := 0.86
	var upper_pivot := _pivot(k, g, Vector3(0, hip, 0))
	var u: Node3D = upper_pivot[1]
	# Felpa rossa larga, col cappuccio abbassato sulla schiena.
	k.blob(u, [[0.84, 0.19, 0.24, 0.0, 0.0], [1.02, 0.2, 0.26, 0.01, 0.0], [1.2, 0.19, 0.27, 0.0, 0.0],
		[1.3, 0.14, 0.2, -0.01, 0.0], [1.36, 0.08, 0.1, 0.0, 0.0]], Vector3.ZERO, Kit.CORAL, 0.5, Vector3.ZERO, 10, 0.0, Kit.RUST_DARK)
	k.blob(u, [[0.0, 0.12, 0.19, 0.0, 0.0], [0.1, 0.16, 0.22, -0.03, 0.0], [0.2, 0.1, 0.15, -0.06, 0.0]],
		Vector3(-0.14, 1.2, 0), Kit.CORAL.darkened(0.2), 0.5, Vector3.ZERO, 8, 0.0, Kit.RUST_DARK)
	k.box(u, Vector3(0.03, 0.14, 0.22), Vector3(0.2, 0.98, 0), Kit.CORAL.darkened(0.25))
	# Tanica sulla schiena, con due fiale che brillano e il tubo fino al polso.
	k.loft(u, [[Kit.rrect(0.2, 0.34, 0.05), 0.86], [Kit.rrect(0.22, 0.36, 0.05), 1.24], [Kit.rrect(0.12, 0.2, 0.04), 1.3]],
		Vector3(-0.3, 0, 0), Kit.YELLOW, 0.7, Vector3.ZERO, true, 0.0, Kit.RUST)
	k.box(u, Vector3(0.03, 0.26, 0.04), Vector3(-0.41, 1.05, 0), Kit.NAVY, 0.0, Vector3(0.6, 0, 0))
	k.box(u, Vector3(0.03, 0.26, 0.04), Vector3(-0.41, 1.05, 0), Kit.NAVY, 0.0, Vector3(-0.6, 0, 0))
	k.cyl(u, 0.04, 0.08, Vector3(-0.3, 1.34, 0.08), Kit.CORAL)
	for z: float in [-0.21, 0.21]:
		k.lathe(u, [Vector2(0.045, 0.0), Vector2(0.045, 0.3), Vector2(0.02, 0.34)], Vector3(-0.3, 0.9, z), Kit.TEAL, 0.0,
			Vector3.ZERO, 6, 0.8)
		k.ring(u, 0.055, 0.015, Vector3(-0.3, 1.0, z), Kit.IRON, Vector3.ZERO)
	k.glow(u, Vector3(-0.3, 1.05, 0.3), 0.7, Kit.TEAL, 0.35)
	# Bandana sul muso.
	k.lathe(u, [Vector2(0.13, 0.0), Vector2(0.17, 0.05), Vector2(0.16, 0.12), Vector2(0.12, 0.15)], Vector3(0.02, 1.34, 0),
		Kit.NAVY, 0.2, Vector3.ZERO, 10)

	# Testa grande, pentola per elmetto, occhialoni accesi.
	var head_pivot := _pivot(k, u, Vector3(0.02, 1.4, 0))
	var h: Node3D = head_pivot[1]
	k.ball(h, 0.19, Vector3(0.02, 1.58, 0), Kit.SKIN)
	k.lathe(h, [Vector2(0.21, 0.0), Vector2(0.215, 0.12), Vector2(0.2, 0.2), Vector2(0.06, 0.22)], Vector3(0, 1.64, 0),
		Kit.STEEL, 0.7, Vector3(0, 0, 0.12), 12)
	k.lathe(h, [Vector2(0.235, 0.0), Vector2(0.235, 0.025)], Vector3(0, 1.64, 0), Kit.STEEL_DARK, 0.5, Vector3(0, 0, 0.12), 12)
	k.cyl(h, 0.022, 0.26, Vector3(-0.32, 1.7, 0), Kit.IRON, 0.3, Kit.X_AXIS)
	k.ring(h, 0.198, 0.03, Vector3(0.02, 1.6, 0), Kit.LEATHER, Vector3.ZERO)
	for z: float in [-1.0, 1.0]:
		k.lathe(h, [Vector2(0.085, 0.0), Vector2(0.085, 0.07), Vector2(0.07, 0.08)], Vector3(0.13, 1.6, z * 0.09), Kit.IRON, 0.2,
			FORWARD, 8)
		k.lathe(h, [Vector2(0.065, 0.0), Vector2(0.065, 0.015)], Vector3(0.21, 1.6, z * 0.09), Kit.TEAL, 0.0, FORWARD, 8, 1.0)
	k.glow(h, Vector3(0.3, 1.6, 0), 0.6, Kit.TEAL, 0.3)

	# Braccio sinistro: pende lungo il fianco, con l'iniettore al polso.
	var off_arm := k.group(u, Vector3(0, 1.26, -0.28))
	k.tube(off_arm, PackedVector3Array([Vector3.ZERO, Vector3(-0.02, -0.2, -0.03), Vector3(0.06, -0.38, -0.04)]),
		[0.08, 0.075, 0.07], Vector3.ZERO, Kit.CORAL, 0.5, 7, 0.0, Kit.RUST_DARK)
	k.lathe(off_arm, [Vector2(0.075, 0.0), Vector2(0.075, 0.16), Vector2(0.03, 0.19), Vector2(0.008, 0.36)], Vector3(0.05, -0.36, -0.05),
		Kit.STEEL, 0.3, Vector3(0.1, 0, -2.6), 7)
	k.lathe(off_arm, [Vector2(0.035, 0.0), Vector2(0.035, 0.12)], Vector3(0.05, -0.34, -0.12), Kit.TEAL, 0.0, Vector3(0.1, 0, -2.6), 6, 0.8)
	k.tube(off_arm, PackedVector3Array([Vector3(-0.3, -0.02, 0.07), Vector3(-0.2, 0.1, -0.02), Vector3(0.0, -0.06, -0.08),
		Vector3(0.05, -0.3, -0.1)]), 0.022, Vector3.ZERO, Kit.RUBBER, 0.0, 5)

	# Braccio destro: gomito piegato, piede di porco appoggiato alla spalla.
	var arm := k.group(u, Vector3(0.02, 1.26, 0.29))
	k.tube(arm, PackedVector3Array([Vector3.ZERO, Vector3(0, -0.3, 0.02)]), [0.085, 0.07], Vector3.ZERO, Kit.CORAL, 0.5, 7, 0.0,
		Kit.RUST_DARK)
	var forearm := k.group(arm, Vector3(0, -0.3, 0.02))
	k.tube(forearm, PackedVector3Array([Vector3.ZERO, Vector3(0, -0.27, 0)]), [0.075, 0.065], Vector3.ZERO, Kit.CORAL, 0.5, 7, 0.0,
		Kit.RUST_DARK)
	k.ball(forearm, 0.085, Vector3(0, -0.3, 0), Kit.RUBBER)
	var weapon := k.group(forearm, Vector3(0, -0.3, 0))
	k.tube(weapon, PackedVector3Array([Vector3(0, -0.22, 0), Vector3(0, 0.86, 0), Vector3(0.05, 0.98, 0), Vector3(0.18, 1.02, 0),
		Vector3(0.26, 0.94, 0)]), [0.03, 0.03, 0.032, 0.03, 0.012], Vector3.ZERO, Kit.YELLOW, 0.6, 5)
	k.box(weapon, Vector3(0.1, 0.05, 0.03), Vector3(-0.03, -0.21, 0), Kit.YELLOW, 0.6)
	var rig := {"upper": upper_pivot[0], "head": head_pivot[0], "forearm": forearm, "weapon": weapon, "off_arm": off_arm,
		"hip": hip, "tempo": 1.5, "breath": 0.018, "sway": 0.05, "weapon_sway": 0.07,
		"rest": Vector3(-0.2, 1.55, -0.75), "strike": Vector3(1.35, 0.35, -3.0)}
	return {"root": root, "arm": arm, "rig": rig}


## Le misure di Junkiddo per lo scheletro: magro, gambe lunghe, testa grande.
const JUNKIDDO_SHAPE := {"id": "junkiddo", "hips": Vector3(0, 0.84, 0), "spine": Vector3(0, 0.92, 0),
	"chest": Vector3(0, 1.0, 0), "head": Vector3(0.02, 1.4, 0), "shoulder": Vector3(0.02, 1.26, 0.29),
	"upper_arm": 0.3, "forearm": 0.3, "hip_joint": Vector3(0, 0.8, 0.12), "thigh": 0.33, "shin": 0.37, "arm_tuck": 0.45}


## Junkiddo com'era, ma con i pezzi appesi a uno scheletro (puppet.gd): così
## cammina, sposta il peso, colpisce con tutto il corpo e accusa i colpi.
static func junkiddo(k: Kit, parent: Node3D) -> Dictionary:
	if not Puppet.available():
		return junkiddo_perni(k, parent)
	var root := k.group(parent)
	var g := k.group(root)
	g.scale = Vector3.ONE * 0.82
	var p := Puppet.build(g, JUNKIDDO_SHAPE)
	for side: String in ["l", "r"]:
		# Scarponi troppo grandi, gambe sottili, ginocchiere gialle.
		var foot := Puppet.joint_frame(p, "foot." + side)
		k.blob(foot, [[-0.105, 0.2, 0.11, 0.08, 0.0], [0.015, 0.2, 0.11, 0.08, 0.0], [0.095, 0.11, 0.1, 0.0, 0.0]],
			Vector3.ZERO, Kit.RUBBER)
		k.blob(foot, [[0.0, 0.08, 0.09, 0.0, 0.0], [0.08, 0.08, 0.09, 0.0, 0.0]], Vector3(0.21, -0.085, 0), Kit.CORAL, 0.3)
		var shin := Puppet.limb(p, "lowerleg." + side, "foot." + side)
		k.blob(shin, [[-0.36, 0.11, 0.1, 0.0, 0.0], [-0.2, 0.1, 0.09, 0.0, 0.0]], Vector3.ZERO, Kit.RUBBER)
		k.blob(shin, [[-0.26, 0.075, 0.075, 0.0, 0.0], [0.03, 0.085, 0.085, 0.0, 0.0]], Vector3.ZERO, Kit.STEEL_DARK, 0.4)
		k.blob(shin, [[0.0, 0.07, 0.085, 0.0, 0.0], [0.07, 0.09, 0.1, 0.0, 0.0], [0.15, 0.07, 0.085, 0.0, 0.0]],
			Vector3(0.06, -0.1, 0), Kit.YELLOW, 0.5)
		var thigh := Puppet.limb(p, "upperleg." + side, "lowerleg." + side)
		k.blob(thigh, [[-0.36, 0.085, 0.085, 0.0, 0.0], [0.0, 0.1, 0.095, 0.0, 0.0]], Vector3.ZERO, Kit.STEEL_DARK, 0.4)

	# Pantaloncini e cintura con le bombolette.
	var hips := Puppet.body(p, "hips")
	k.blob(hips, [[0.66, 0.15, 0.2, 0.0, 0.0], [0.88, 0.16, 0.21, 0.0, 0.0]], Vector3.ZERO, Kit.CLOTH_DARK, 0.5)
	k.blob(hips, [[0.82, 0.17, 0.22, 0.0, 0.0], [0.89, 0.17, 0.22, 0.0, 0.0]], Vector3.ZERO, Kit.LEATHER, 0.2)
	for i in 3:
		k.lathe(hips, [Vector2(0.04, 0.0), Vector2(0.04, 0.13), Vector2(0.02, 0.16)], Vector3(0.1 - i * 0.1, 0.7, 0.24),
			[Kit.TEAL, Kit.YELLOW, Kit.CORAL][i], 0.2, Vector3.ZERO, 6)

	# Felpa rossa larga, col cappuccio abbassato sulla schiena.
	var u := Puppet.body(p, "chest")
	k.blob(u, [[0.84, 0.19, 0.24, 0.0, 0.0], [1.02, 0.2, 0.26, 0.01, 0.0], [1.2, 0.19, 0.27, 0.0, 0.0],
		[1.3, 0.14, 0.2, -0.01, 0.0], [1.36, 0.08, 0.1, 0.0, 0.0]], Vector3.ZERO, Kit.CORAL, 0.5, Vector3.ZERO, 10, 0.0, Kit.RUST_DARK)
	k.blob(u, [[0.0, 0.12, 0.19, 0.0, 0.0], [0.1, 0.16, 0.22, -0.03, 0.0], [0.2, 0.1, 0.15, -0.06, 0.0]],
		Vector3(-0.14, 1.2, 0), Kit.CORAL.darkened(0.2), 0.5, Vector3.ZERO, 8, 0.0, Kit.RUST_DARK)
	k.box(u, Vector3(0.03, 0.14, 0.22), Vector3(0.2, 0.98, 0), Kit.CORAL.darkened(0.25))
	# Tanica sulla schiena, con due fiale che brillano e il tubo fino alla spalla.
	k.loft(u, [[Kit.rrect(0.2, 0.34, 0.05), 0.86], [Kit.rrect(0.22, 0.36, 0.05), 1.24], [Kit.rrect(0.12, 0.2, 0.04), 1.3]],
		Vector3(-0.3, 0, 0), Kit.YELLOW, 0.7, Vector3.ZERO, true, 0.0, Kit.RUST)
	k.box(u, Vector3(0.03, 0.26, 0.04), Vector3(-0.41, 1.05, 0), Kit.NAVY, 0.0, Vector3(0.6, 0, 0))
	k.box(u, Vector3(0.03, 0.26, 0.04), Vector3(-0.41, 1.05, 0), Kit.NAVY, 0.0, Vector3(-0.6, 0, 0))
	k.cyl(u, 0.04, 0.08, Vector3(-0.3, 1.34, 0.08), Kit.CORAL)
	for z: float in [-0.21, 0.21]:
		k.lathe(u, [Vector2(0.045, 0.0), Vector2(0.045, 0.3), Vector2(0.02, 0.34)], Vector3(-0.3, 0.9, z), Kit.TEAL, 0.0,
			Vector3.ZERO, 6, 0.8)
		k.ring(u, 0.055, 0.015, Vector3(-0.3, 1.0, z), Kit.IRON, Vector3.ZERO)
	k.glow(u, Vector3(-0.3, 1.05, 0.3), 0.7, Kit.TEAL, 0.35)
	k.tube(u, PackedVector3Array([Vector3(-0.3, 1.24, -0.21), Vector3(-0.2, 1.36, -0.3), Vector3(0.0, 1.22, -0.37)]), 0.022,
		Vector3.ZERO, Kit.RUBBER, 0.0, 5)
	# Bandana sul muso.
	k.lathe(u, [Vector2(0.13, 0.0), Vector2(0.17, 0.05), Vector2(0.16, 0.12), Vector2(0.12, 0.15)], Vector3(0.02, 1.34, 0),
		Kit.NAVY, 0.2, Vector3.ZERO, 10)

	# Testa grande, pentola per elmetto, occhialoni accesi.
	var h := Puppet.body(p, "head")
	k.ball(h, 0.19, Vector3(0.02, 1.58, 0), Kit.SKIN)
	k.lathe(h, [Vector2(0.21, 0.0), Vector2(0.215, 0.12), Vector2(0.2, 0.2), Vector2(0.06, 0.22)], Vector3(0, 1.64, 0),
		Kit.STEEL, 0.7, Vector3(0, 0, 0.12), 12)
	k.lathe(h, [Vector2(0.235, 0.0), Vector2(0.235, 0.025)], Vector3(0, 1.64, 0), Kit.STEEL_DARK, 0.5, Vector3(0, 0, 0.12), 12)
	k.cyl(h, 0.022, 0.26, Vector3(-0.32, 1.7, 0), Kit.IRON, 0.3, Kit.X_AXIS)
	k.ring(h, 0.198, 0.03, Vector3(0.02, 1.6, 0), Kit.LEATHER, Vector3.ZERO)
	for z: float in [-1.0, 1.0]:
		k.lathe(h, [Vector2(0.085, 0.0), Vector2(0.085, 0.07), Vector2(0.07, 0.08)], Vector3(0.13, 1.6, z * 0.09), Kit.IRON, 0.2,
			FORWARD, 8)
		k.lathe(h, [Vector2(0.065, 0.0), Vector2(0.065, 0.015)], Vector3(0.21, 1.6, z * 0.09), Kit.TEAL, 0.0, FORWARD, 8, 1.0)
	k.glow(h, Vector3(0.3, 1.6, 0), 0.6, Kit.TEAL, 0.3)

	# Braccia: ciascuna è spalla-gomito e gomito-polso, come pendessero.
	for side: String in ["l", "r"]:
		var upper := Puppet.limb(p, "upperarm." + side, "lowerarm." + side)
		k.tube(upper, PackedVector3Array([Vector3.ZERO, Vector3(0, -0.3, 0)]), [0.085, 0.072], Vector3.ZERO, Kit.CORAL, 0.5, 7, 0.0,
			Kit.RUST_DARK)
		k.ball(upper, 0.088, Vector3.ZERO, Kit.CORAL, 0.5, 0.0, -1.0, Kit.RUST_DARK)
		var fore := Puppet.limb(p, "lowerarm." + side, "wrist." + side)
		k.tube(fore, PackedVector3Array([Vector3.ZERO, Vector3(0, -0.27, 0)]), [0.075, 0.065], Vector3.ZERO, Kit.CORAL, 0.5, 7, 0.0,
			Kit.RUST_DARK)
		k.ball(fore, 0.076, Vector3.ZERO, Kit.CORAL, 0.5, 0.0, -1.0, Kit.RUST_DARK)
		if side == "l":
			# L'iniettore al polso sinistro.
			k.lathe(fore, [Vector2(0.075, 0.0), Vector2(0.075, 0.16), Vector2(0.03, 0.19), Vector2(0.008, 0.36)], Vector3(0, -0.2, 0),
				Kit.STEEL, 0.3, Vector3(0, 0, PI), 7)
			k.lathe(fore, [Vector2(0.035, 0.0), Vector2(0.035, 0.12)], Vector3(0, -0.2, -0.085), Kit.TEAL, 0.0, Vector3(0, 0, PI), 6, 0.8)
		else:
			k.ball(fore, 0.085, Vector3(0, -0.3, 0), Kit.RUBBER)
	# Il piede di porco, nel pugno destro.
	var weapon := Puppet.grip(p, "r")
	k.tube(weapon, PackedVector3Array([Vector3(0, -0.22, 0), Vector3(0, 0.86, 0), Vector3(-0.05, 0.98, 0), Vector3(-0.18, 1.02, 0),
		Vector3(-0.26, 0.94, 0)]), [0.03, 0.03, 0.032, 0.03, 0.012], Vector3.ZERO, Kit.YELLOW, 0.6, 5)
	k.box(weapon, Vector3(0.1, 0.05, 0.03), Vector3(0.03, -0.21, 0), Kit.YELLOW, 0.6)

	# Da fermo tiene il piede di porco appoggiato alla spalla: braccio lungo il
	# fianco, gomito piegato in avanti, polso all'indietro.
	var down := Basis(Vector3.RIGHT, PI / 2.0)
	var wrist := Basis(Vector3.BACK, 2.16) * down
	Puppet.hold(p, "Idle", {"upperarm.r": Basis(Vector3.BACK, -0.2) * down, "lowerarm.r": Basis(Vector3.BACK, 1.35) * down,
		"wrist.r": wrist, "hand.r": wrist})
	# Non sta mai fermo: l'animazione di fondo va più svelta del normale.
	Puppet.idle(p, "Idle", 1.4)
	# Il colpo: nell'animazione il piede di porco cala a 0,63 secondi; la scena
	# vuole l'impatto 0,15 secondi dopo l'inizio, quindi si parte da 0,3 e si
	# va a velocità 2,2.
	return {"root": root, "puppet": p,
		"moves": {"strike": ["1H_Melee_Attack_Chop", 2.2, 0.3], "hit": ["Hit_A", 1.3, 0.0]}}


# --- Junking ---------------------------------------------------------------

## Il re della discarica: grosso, mantello a brandelli, pancia corazzata da un
## bidone, uno pneumatico per spallaccio, corona di ingranaggi. Sta piantato
## sullo scettro come su un bastone, e respira piano.
static func junking(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var g := k.group(root)
	g.scale = Vector3.ONE * 1.1
	var cape := Color("7a1f2b")
	for z: float in [-0.18, 0.18]:
		k.blob(g, [[0.0, 0.2, 0.13, 0.06, 0.0], [0.14, 0.2, 0.13, 0.06, 0.0], [0.2, 0.14, 0.12, 0.0, 0.0],
			[0.34, 0.13, 0.12, 0.0, 0.0]], Vector3(0, 0, z), Kit.IRON, 0.5)
		k.blob(g, [[0.3, 0.13, 0.13, 0.0, 0.0], [0.5, 0.15, 0.15, 0.02, 0.0], [0.8, 0.16, 0.16, 0.0, 0.0]],
			Vector3(0, 0, z), Kit.WOOD_DARK, 0.5)
		k.box(g, Vector3(0.06, 0.2, 0.2), Vector3(0.16, 0.48, z), Kit.STEEL_DARK, 0.6)

	var hip := 0.78
	var upper_pivot := _pivot(k, g, Vector3(0, hip, 0))
	var u: Node3D = upper_pivot[1]
	# Pancia: un bidone tagliato, con le fasce e una valvola.
	k.lathe(u, [Vector2(0.27, 0.0), Vector2(0.33, 0.06), Vector2(0.35, 0.3), Vector2(0.33, 0.52), Vector2(0.26, 0.58)],
		Vector3(0.02, 0.74, 0), Kit.YELLOW, 0.85, Vector3.ZERO, 12, 0.0, Kit.RUST)
	for y: float in [0.82, 1.24]:
		k.lathe(u, [Vector2(0.36, 0.0), Vector2(0.36, 0.05)], Vector3(0.02, y, 0), Kit.IRON, 0.4, Vector3.ZERO, 12)
	k.ring(u, 0.09, 0.022, Vector3(0.38, 1.04, 0.0), Kit.CORAL, Kit.X_AXIS)
	k.box(u, Vector3(0.04, 0.16, 0.03), Vector3(0.38, 1.04, 0), Kit.IRON)
	k.box(u, Vector3(0.04, 0.03, 0.16), Vector3(0.38, 1.04, 0), Kit.IRON)
	# Petto largo e collo di pelliccia.
	k.blob(u, [[1.28, 0.26, 0.34, 0.0, 0.0], [1.46, 0.27, 0.38, 0.0, 0.0], [1.58, 0.2, 0.3, -0.01, 0.0], [1.64, 0.1, 0.12, 0.0, 0.0]],
		Vector3.ZERO, Kit.LEATHER, 0.5)
	k.lathe(u, [Vector2(0.2, 0.0), Vector2(0.3, 0.05), Vector2(0.3, 0.13), Vector2(0.18, 0.18)], Vector3(-0.02, 1.52, 0),
		Kit.BONE, 0.4, Vector3.ZERO, 9, 0.0, Kit.ROCK)
	# Mantello: una falda dietro e brandelli che pendono.
	k.loft(u, [[Kit.rrect(0.1, 0.62, 0.04, 2), 0.36], [Kit.rrect(0.1, 0.78, 0.04, 2), 0.9], [Kit.rrect(0.14, 0.66, 0.05, 2), 1.56]],
		Vector3(-0.3, 0, 0), cape, 0.5, Vector3(0, 0, 0.08), true, 0.0, Kit.RUST_DARK)
	for i in 5:
		var z := -0.3 + i * 0.15
		k.tube(u, PackedVector3Array([Vector3(-0.33, 0.5, z), Vector3(-0.38, 0.3, z + 0.02), Vector3(-0.36, 0.1 + (i % 2) * 0.1, z)]),
			[0.07, 0.06, 0.02], Vector3.ZERO, cape, 0.5, 4, 0.0, Kit.RUST_DARK)
	# Spallacci: uno pneumatico a sinistra, un cofano d'auto a destra.
	k.ring(u, 0.24, 0.1, Vector3(0.0, 1.56, -0.4), Kit.RUBBER, Vector3(0.5, 0, 0), 0.0, 0.3)
	k.lathe(u, [Vector2(0.1, -0.04), Vector2(0.13, 0.0), Vector2(0.1, 0.04)], Vector3(0.0, 1.56, -0.4), Kit.STEEL, 0.5, Vector3(0.5, 0, 0), 8)
	k.loft(u, [[Kit.rrect(0.36, 0.3, 0.06, 2), 0.0], [Kit.rrect(0.42, 0.34, 0.08, 2), 0.05], [Kit.rrect(0.3, 0.26, 0.08, 2), 0.1]],
		Vector3(0.0, 1.54, 0.4), Kit.CORAL, 0.8, Vector3(-0.5, 0, 0), true, 0.0, Kit.RUST_DARK)

	# Testa: barba incolta, occhi accesi sotto la corona.
	var head_pivot := _pivot(k, u, Vector3(0.02, 1.64, 0))
	var h: Node3D = head_pivot[1]
	k.ball(h, 0.2, Vector3(0.04, 1.84, 0), Kit.SKIN)
	k.blob(h, [[0.0, 0.05, 0.08, 0.0, 0.0], [0.14, 0.17, 0.2, 0.0, 0.0], [0.3, 0.19, 0.21, -0.02, 0.0], [0.38, 0.12, 0.14, -0.03, 0.0]],
		Vector3(0.1, 1.5, 0), Kit.CREAM, 0.5, Vector3(0, 0, -0.25), 9, 0.0, Kit.ROCK)
	for z: float in [-0.08, 0.08]:
		k.box(h, Vector3(0.03, 0.035, 0.06), Vector3(0.22, 1.88, z), Kit.LAMP, 0.0, Vector3.ZERO, 1.0)
	k.box(h, Vector3(0.06, 0.05, 0.3), Vector3(0.2, 1.94, 0), Kit.IRON)
	# Corona: un ingranaggio d'oro con le punte fatte di forchette e cristalli.
	k.extrude(h, Kit.gear_outline(0.25, 9, 0.05), 0.1, Vector3(0.02, 2.02, 0), Kit.GOLD, 0.5)
	k.lathe(h, [Vector2(0.19, 0.0), Vector2(0.19, 0.03)], Vector3(0.02, 2.07, 0), Kit.SKIN.darkened(0.3), 0.0, Vector3.ZERO, 10)
	for i in 6:
		var a := i * TAU / 6.0
		var at := Vector3(0.02 + cos(a) * 0.2, 2.07, sin(a) * 0.2)
		if i % 2 == 0:
			k.crystal(h, 0.045, 0.24, at + Vector3(0, 0.1, 0), Vector3(sin(a) * 0.2, 0, -cos(a) * 0.2))
		else:
			k.box(h, Vector3(0.03, 0.2, 0.03), at + Vector3(0, 0.1, 0), Kit.GOLD, 0.4, Vector3(sin(a) * 0.25, 0, -cos(a) * 0.25))
	k.glow(h, Vector3(0.1, 2.2, 0.2), 0.9, Kit.TEAL, 0.25)

	# Braccio sinistro lungo il fianco, guanto di ferro.
	var off_arm := k.group(u, Vector3(0, 1.48, -0.4))
	k.tube(off_arm, PackedVector3Array([Vector3.ZERO, Vector3(-0.02, -0.28, -0.06), Vector3(0.08, -0.52, -0.04)]),
		[0.12, 0.11, 0.1], Vector3.ZERO, Kit.LEATHER, 0.5, 7)
	k.ball(off_arm, 0.125, Vector3(0.1, -0.6, -0.04), Kit.IRON, 0.4)

	# Braccio destro: tiene lo scettro piantato a terra, come un bastone.
	var arm := k.group(u, Vector3(0.02, 1.48, 0.4))
	k.tube(arm, PackedVector3Array([Vector3.ZERO, Vector3(0, -0.36, 0.02)]), [0.125, 0.11], Vector3.ZERO, Kit.LEATHER, 0.5, 7)
	var forearm := k.group(arm, Vector3(0, -0.36, 0.02))
	k.tube(forearm, PackedVector3Array([Vector3.ZERO, Vector3(0, -0.32, 0)]), [0.11, 0.1], Vector3.ZERO, Kit.LEATHER, 0.5, 7)
	k.ball(forearm, 0.125, Vector3(0, -0.36, 0), Kit.IRON, 0.4)
	var weapon := k.group(forearm, Vector3(0, -0.36, 0))
	k.lathe(weapon, [Vector2(0.05, -0.86), Vector2(0.035, -0.4), Vector2(0.035, 0.6), Vector2(0.07, 0.72)], Vector3.ZERO,
		Kit.IRON, 0.5, Vector3.ZERO, 6)
	for y: float in [0.16, 0.24]:
		k.ring(weapon, 0.055, 0.016, Vector3(0, y, 0), Kit.GOLD, Vector3.ZERO)
	k.extrude(weapon, Kit.gear_outline(0.22, 8, 0.06), 0.07, Vector3(0, 0.94, 0), Kit.GOLD, 0.6, Kit.Z_AXIS)
	k.crystal(weapon, 0.09, 0.3, Vector3(0, 0.94, 0), Kit.Z_AXIS)
	k.glow(weapon, Vector3(0, 0.94, 0.17), 0.9, Kit.TEAL, 0.35)
	var rig := {"upper": upper_pivot[0], "head": head_pivot[0], "forearm": forearm, "weapon": weapon, "off_arm": off_arm,
		"hip": hip, "tempo": 0.7, "breath": 0.022, "sway": 0.018, "weapon_sway": 0.015,
		"rest": Vector3(0.3, 0.85, -1.15), "strike": Vector3(1.5, 0.3, -3.0)}
	return {"root": root, "arm": arm, "rig": rig}


# --- ATSniffer42b ----------------------------------------------------------

## Carro corazzato col muso lungo: annusa i tesori e si chiude a riccio.
## Scafo d'acciaio a piastre, proboscide a segmenti, portellone, abbaglianti.
static func atsniffer42b(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var wheels := Models.wheel_set(k, root, [-0.72, 0.72], 0.3)
	var b := k.group(root)
	var hull := Color("4a66a8")
	for z: float in [-0.44, 0.44]:
		k.loft(b, [[Kit.rrect(2.6, 0.16, 0.04, 2), 0.66], [Kit.rrect(2.6, 0.16, 0.04, 2), 0.8]], Vector3(0, 0, z), Kit.IRON, 0.4)
	# Scafo: basso e largo, con la torretta aperta dove sta il personaggio.
	k.loft(b, [[Kit.rrect(2.3, 1.1, 0.14), 0.8], [Kit.rrect(2.5, 1.36, 0.18), 1.02], [Kit.rrect(2.5, 1.36, 0.18), 1.4],
		[Kit.rrect(2.1, 1.1, 0.16), 1.66]], Vector3(-0.1, 0, 0), hull, 0.6, Vector3.ZERO, true, 0.0, Kit.RUST_DARK)
	k.loft(b, [[Kit.rrect(1.0, 0.9, 0.2), 1.6], [Kit.rrect(1.06, 0.96, 0.22), 1.9], [Kit.rrect(1.1, 1.0, 0.22), 1.94],
		[Kit.rrect(0.9, 0.8, 0.18), 1.94]], Vector3(-0.5, 0, 0), Kit.STEEL_DARK, 0.5, Vector3.ZERO, true, 0.0, Kit.RUST_DARK, true, false)
	k.loft(b, [[Kit.rrect(0.86, 0.76, 0.16), 1.5], [Kit.rrect(0.9, 0.8, 0.18), 1.94]], Vector3(-0.5, 0, 0), Color("1a1c30"), 0.2,
		Vector3.ZERO, true, 0.0, Kit.NAVY, true, false)
	Models.rivets(k, b, Kit.rrect(1.14, 1.04, 0.22, 6), 1.9, 2, Kit.CREAM)
	Models.rivets(k, b, Kit.rrect(2.54, 1.4, 0.18, 6), 1.36, 2, Kit.CREAM)
	# Grembiuli corazzati sulle ruote, a strisce di pericolo.
	for z: float in [-1.0, 1.0]:
		k.box(b, Vector3(2.2, 0.36, 0.06), Vector3(-0.1, 0.72, z * 0.68), Kit.STEEL_DARK, 0.6, Vector3(z * 0.12, 0, 0), 0.0, Kit.RUST_DARK)
		for i in 5:
			k.box(b, Vector3(0.16, 0.34, 0.02), Vector3(-0.9 + i * 0.4, 0.72, z * 0.72), Kit.YELLOW, 0.5, Vector3(z * 0.12, 0, 0.5))
	# Portellone corazzato sul fianco, con il volantino.
	k.loft(b, [[Kit.rrect(0.7, 0.5, 0.1), 0.0], [Kit.rrect(0.7, 0.5, 0.1), 0.07]], Vector3(-0.5, 1.2, 0.68), Kit.YELLOW, 0.7,
		Kit.Z_AXIS, true, 0.0, Kit.RUST)
	k.ring(b, 0.14, 0.03, Vector3(-0.5, 1.2, 0.78), Kit.IRON, Kit.Z_AXIS, 0.0, 0.3)
	for a in 3:
		k.box(b, Vector3(0.26, 0.03, 0.03), Vector3(-0.5, 1.2, 0.78), Kit.IRON, 0.0, Vector3(0, 0, a * PI / 3.0))
	for x: float in [-0.9, -0.1]:
		k.box(b, Vector3(0.06, 0.2, 0.08), Vector3(x, 1.2, 0.7), Kit.IRON, 0.3)
	# Matricola 42b.
	k.box(b, Vector3(0.46, 0.2, 0.03), Vector3(0.5, 1.2, 0.69), Kit.CREAM, 0.4)
	for mark: Array in [[0.36, 0.16], [0.46, 0.1], [0.58, 0.16], [0.66, 0.08]]:
		k.box(b, Vector3(0.05, mark[1], 0.03), Vector3(mark[0], 1.2, 0.7), Kit.NAVY)
	# Il muso: una proboscide a segmenti che si assottiglia, con le narici.
	var snout := k.group(b, Vector3(1.05, 1.18, 0), Vector3(0, 0, -PI / 2.0 - 0.12))
	k.lathe(snout, [Vector2(0.44, 0.0), Vector2(0.4, 0.3), Vector2(0.3, 0.7), Vector2(0.22, 1.05), Vector2(0.2, 1.2)], Vector3.ZERO,
		hull.lightened(0.15), 0.6, Vector3.ZERO, 10, 0.0, Kit.RUST_DARK)
	for s in 4:
		var y := 0.24 + s * 0.26
		var r := lerpf(0.42, 0.24, s / 3.0)
		k.lathe(snout, [Vector2(r, 0.0), Vector2(r + 0.03, 0.03), Vector2(r, 0.07)], Vector3(0, y, 0), Kit.IRON, 0.4, Vector3.ZERO, 10)
	k.lathe(snout, [Vector2(0.2, 0.0), Vector2(0.27, 0.06), Vector2(0.27, 0.16), Vector2(0.18, 0.2)], Vector3(0, 1.18, 0), Kit.CORAL, 0.5,
		Vector3.ZERO, 10, 0.0, Kit.RUST_DARK)
	for z: float in [-0.1, 0.1]:
		k.lathe(snout, [Vector2(0.07, 0.0), Vector2(0.07, 0.03)], Vector3(0, 1.37, z), Kit.NAVY, 0.0, Vector3.ZERO, 8)
	k.lathe(snout, [Vector2(0.04, 0.0), Vector2(0.04, 0.03)], Vector3(0.12, 1.37, 0), Kit.TEAL, 0.0, Vector3.ZERO, 6, 1.0)
	for z: float in [-1.0, 1.0]:
		k.tube(snout, PackedVector3Array([Vector3(0, 1.2, z * 0.26), Vector3(0.1, 1.4, z * 0.4), Vector3(0.24, 1.5, z * 0.52)]),
			0.012, Vector3.ZERO, Kit.IRON, 0.0, 4)
	k.glow(b, Vector3(2.35, 1.1, 0.25), 0.8, Kit.TEAL, 0.35)
	# Paraurti: una barra grossa sotto il muso, con i ganci.
	k.box(b, Vector3(0.16, 0.24, 1.5), Vector3(1.22, 0.74, 0), Kit.CORAL, 0.6, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	for z: float in [-0.6, 0.6]:
		k.lathe(b, [Vector2(0.05, 0.0), Vector2(0.05, 0.12), Vector2(0.12, 0.14), Vector2(0.12, 0.2)], Vector3(1.28, 0.74, z),
			Kit.STEEL_DARK, 0.4, FORWARD, 8)
	k.box(b, Vector3(0.1, 0.26, 1.2), Vector3(-1.36, 0.78, 0), Kit.RUST, 0.5, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	# Abbaglianti: due fari grandi sulla torretta.
	for z: float in [-0.3, 0.3]:
		k.lathe(b, [Vector2(0.07, 0.0), Vector2(0.16, 0.07), Vector2(0.17, 0.14)], Vector3(0.02, 1.84, z), Kit.IRON, 0.3, FORWARD, 10)
		k.lathe(b, [Vector2(0.14, 0.0), Vector2(0.14, 0.02)], Vector3(0.16, 1.84, z), Kit.CREAM, 0.0, FORWARD, 10, 1.0)
		k.box(b, Vector3(0.05, 0.18, 0.05), Vector3(0.04, 1.72, z), Kit.IRON)
	k.glow(b, Vector3(0.4, 1.84, 0.3), 1.5, Kit.LAMP, 0.4)
	k.light(b, Vector3(0.6, 1.9, 0.5), Kit.LAMP, 4.0, 5.0)
	# Antenna a parabola: è con quella che fiuta.
	k.cyl(b, 0.025, 0.7, Vector3(-1.15, 2.0, -0.3), Kit.IRON, 0.3)
	var dish := k.group(b, Vector3(-1.15, 2.36, -0.3))
	k.lathe(dish, [Vector2(0.02, 0.0), Vector2(0.2, 0.05), Vector2(0.26, 0.14)], Vector3.ZERO, Kit.STEEL, 0.5,
		Vector3(0, 0, -1.0), 10)
	k.ball(dish, 0.04, Vector3(0.17, 0.11, 0), Kit.TEAL, 0.0, 1.0)
	return {"root": root, "body": b, "wheels": wheels, "seat": Vector3(-0.5, 0.86, 0.0),
		"spinners": [[dish, 1.4]], "snout": snout, "snout_rest": snout.rotation.z}


# --- TurboDiesel69 ---------------------------------------------------------

## Bolide da discarica: basso, rosso, motore scoperto col compressore, scarichi
## a canna d'organo che sputano fuoco, alettone e il numero 69.
static func turbodiesel69(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var wheels := Models.wheel_set(k, root, [0.86], 0.26)
	wheels.append_array(Models.wheel_set(k, root, [-0.74], 0.36))
	var b := k.group(root)
	var red := Kit.CORAL
	for z: float in [-0.42, 0.42]:
		k.loft(b, [[Kit.rrect(2.7, 0.14, 0.04, 2), 0.62], [Kit.rrect(2.7, 0.14, 0.04, 2), 0.76]], Vector3(0.05, 0, z), Kit.IRON, 0.4)
	# Vasca: bassa davanti, alta dietro, col bordo arrotolato.
	k.blob(b, [[0.74, 1.3, 0.52, 0.0, 0.0], [1.0, 1.36, 0.6, -0.02, 0.0], [1.22, 1.0, 0.58, -0.36, 0.0], [1.5, 0.74, 0.54, -0.6, 0.0],
		[1.56, 0.7, 0.5, -0.62, 0.0]], Vector3.ZERO, red, 0.7, Vector3.ZERO, 14, 0.0, Kit.RUST_DARK)
	k.blob(b, [[1.1, 0.56, 0.4, -0.62, 0.0], [1.57, 0.6, 0.42, -0.62, 0.0]], Vector3.ZERO, Color("2a1410"), 0.3, Vector3.ZERO, 12, 0.0, Kit.NAVY)
	# Fiamme dipinte sui fianchi e il numero.
	for z: float in [-1.0, 1.0]:
		for i in 4:
			k.box(b, Vector3(0.5 - i * 0.08, 0.07, 0.02), Vector3(0.7 - i * 0.26, 0.86 + i * 0.07, z * (0.56 + i * 0.012)), Kit.YELLOW, 0.3,
				Vector3(0, z * -0.12, 0.12))
		k.cyl(b, 0.2, 0.03, Vector3(-0.66, 1.2, z * 0.59), Kit.CREAM, 0.4, Kit.Z_AXIS, -1.0, 12)
		for mark: Array in [[-0.74, 0.2], [-0.58, 0.2]]:
			k.box(b, Vector3(0.06, mark[1], 0.03), Vector3(mark[0], 1.2, z * 0.61), Kit.NAVY)
	# Motore scoperto: blocco, testate, compressore e presa d'aria.
	var body := b
	var flames: Array = []
	b = k.group(body)
	k.box(b, Vector3(0.8, 0.34, 0.5), Vector3(0.62, 1.2, 0), Kit.IRON, 0.5)
	for z: float in [-1.0, 1.0]:
		k.box(b, Vector3(0.74, 0.16, 0.2), Vector3(0.62, 1.36, z * 0.22), Kit.STEEL_DARK, 0.5, Vector3(z * 0.5, 0, 0))
		for i in 4:
			k.cyl(b, 0.04, 0.06, Vector3(0.36 + i * 0.17, 1.46, z * 0.26), Kit.CREAM, 0.2, Vector3(z * 0.5, 0, 0))
	k.loft(b, [[Kit.rrect(0.6, 0.3, 0.06), 1.36], [Kit.rrect(0.66, 0.34, 0.08), 1.62]], Vector3(0.62, 0, 0), Kit.STEEL, 0.5)
	for i in 5:
		k.box(b, Vector3(0.03, 0.2, 0.36), Vector3(0.4 + i * 0.11, 1.5, 0), Kit.IRON)
	k.lathe(b, [Vector2(0.1, 0.0), Vector2(0.12, 0.1), Vector2(0.2, 0.24), Vector2(0.22, 0.3)], Vector3(0.62, 1.62, 0), Kit.YELLOW, 0.6,
		Vector3(0, 0, -0.5), 10)
	k.lathe(b, [Vector2(0.18, 0.0), Vector2(0.18, 0.02)], Vector3(0.75, 1.86, 0), Kit.NAVY, 0.0, Vector3(0, 0, -0.5), 10)
	# Turbina a chiocciola sul fianco.
	k.lathe(b, [Vector2(0.1, -0.08), Vector2(0.2, -0.05), Vector2(0.2, 0.05), Vector2(0.1, 0.08)], Vector3(0.2, 1.2, 0.5), Kit.STEEL, 0.6,
		Kit.Z_AXIS, 10)
	k.lathe(b, [Vector2(0.09, 0.0), Vector2(0.09, 0.04)], Vector3(0.2, 1.2, 0.58), Kit.LAMP, 0.0, Kit.Z_AXIS, 8, 0.7)
	k.tube(b, PackedVector3Array([Vector3(0.2, 1.38, 0.5), Vector3(0.3, 1.56, 0.4), Vector3(0.5, 1.6, 0.24)]), 0.06, Vector3.ZERO,
		Kit.STEEL_DARK, 0.4, 6)
	# Scarichi a canna d'organo: salgono dai lati e brillano in cima.
	for z: float in [-1.0, 1.0]:
		for i in 3:
			var x := 0.9 - i * 0.24
			var top := 1.86 + i * 0.16
			k.tube(b, PackedVector3Array([Vector3(x, 1.3, z * 0.3), Vector3(x - 0.02, 1.34, z * 0.52), Vector3(x - 0.1, 1.5, z * 0.66),
				Vector3(x - 0.22, top, z * 0.7)]), [0.05, 0.055, 0.06, 0.07], Vector3.ZERO, Kit.STEEL, 0.7, 6)
			flames.append(k.ball(b, 0.05, Vector3(x - 0.23, top + 0.02, z * 0.7), Kit.LAMP, 0.0, 1.0))
		k.glow(b, Vector3(0.4, 2.1, z * 0.7), 1.1, Kit.LAMP, 0.4)
	k.light(b, Vector3(0.4, 2.2, 0.7), Kit.LAMP, 3.5, 4.0)
	var engine := b
	b = body
	# Rostro davanti: un cuneo d'acciaio.
	k.extrude(b, PackedVector2Array([Vector2(0.0, -0.6), Vector2(0.5, 0.0), Vector2(0.0, 0.6)]), 0.3, Vector3(1.3, 0.72, 0), Kit.STEEL, 0.7)
	k.box(b, Vector3(0.1, 0.34, 1.24), Vector3(1.28, 0.72, 0), Kit.YELLOW, 0.6)
	# Faro singolo, basso.
	k.lathe(b, [Vector2(0.06, 0.0), Vector2(0.13, 0.06), Vector2(0.14, 0.11)], Vector3(1.2, 1.06, 0), Kit.IRON, 0.3, FORWARD, 10)
	k.lathe(b, [Vector2(0.11, 0.0), Vector2(0.11, 0.02)], Vector3(1.31, 1.06, 0), Kit.CREAM, 0.0, FORWARD, 10, 1.0)
	# Alettone e roll-bar dietro.
	for z: float in [-0.4, 0.4]:
		k.box(b, Vector3(0.06, 0.6, 0.06), Vector3(-1.2, 1.8, z), Kit.IRON, 0.3, Vector3(0, 0, 0.15))
	k.box(b, Vector3(0.5, 0.06, 1.3), Vector3(-1.26, 2.1, 0), Kit.NAVY, 0.3, Vector3(0, 0, 0.12))
	for z: float in [-0.66, 0.66]:
		k.box(b, Vector3(0.56, 0.26, 0.04), Vector3(-1.26, 2.16, z), red, 0.6, Vector3(0, 0, 0.12), 0.0, Kit.RUST_DARK)
	k.tube(b, Models.arc(Vector3(-0.2, 1.5, -0.5), Vector3(-0.2, 1.5, 0.5), Vector3(0, 0.9, 0), 8), 0.04, Vector3.ZERO, Kit.IRON, 0.3, 5)
	# Serbatoio del gasolio in coda.
	k.lathe(b, [Vector2(0.1, -0.5), Vector2(0.2, -0.44), Vector2(0.2, 0.44), Vector2(0.1, 0.5)], Vector3(-1.3, 1.1, 0), Kit.YELLOW, 0.8,
		Kit.Z_AXIS, 10, 0.0, Kit.RUST)
	for z: float in [-0.26, 0.26]:
		k.ring(b, 0.21, 0.025, Vector3(-1.3, 1.1, z), Kit.IRON, Kit.Z_AXIS)
	return {"root": root, "body": b, "wheels": wheels, "seat": Vector3(-0.62, 0.72, 0.0), "engine": engine, "flames": flames}
