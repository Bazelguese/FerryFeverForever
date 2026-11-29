extends RefCounted
## Modelli di Absolute Treasure Corp.: i due personaggi e i due mezzi.
## Costruiti a codice con gli stessi mattoni degli altri (kit.gd).
##
## L'aspetto è una PROPOSTA ricavata dai nomi e dagli stili di gioco: non è
## una decisione di design. Tutti guardano verso +x.
##
## Un personaggio è un burattino (puppet.gd) e restituisce {"root", "puppet",
## "moves"}: "moves" dice quali animazioni usa per colpire ("strike"), essere
## colpito ("hit", e "hit_seated" a bordo di un mezzo), cadere a piedi
## ("fall"), accasciarsi sul mezzo ("slump"),
## ciascuna come [nome, velocità, secondo da cui parte]; per esultare
## ("cheer"), una serie di animazioni scritte allo stesso modo; e poi per
## stare fermo ("idle") e camminare ("walk").
## Un mezzo restituisce {"root", "body", "wheels", "seat"}: "body" ondeggia,
## "seat" è dove sta il bacino del pilota seduto (dentro "body"). Lo muove
## drive(). A bordo il pilota sta seduto: board() lo fa sedere e lo mette al
## suo posto, con i piedi più o meno in basso secondo la statura.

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
			d["seat"] = Vector3(0.1, 1.68, 0.05)
	Tweaks.apply(k, d, id)
	return d


# --- A bordo ---------------------------------------------------------------

## Quanto sta in basso, rispetto al bacino, il personaggio che non è un
## burattino (il lavoratore generico): in piedi.
const STANDING_HIPS := 0.68


## Fa sedere un personaggio sul mezzo "ride" e lo mette al suo posto: il
## bacino su "seat", i piedi dove arrivano. Il personaggio resta della scala
## che ha il suo nodo (vedi stage3d._seat_worker).
static func board(d: Dictionary, ride: Dictionary) -> void:
	sit(d)
	var root: Node3D = d["root"]
	var hips := float(d.get("sat", STANDING_HIPS))
	root.position = (ride["seat"] as Vector3) - Vector3(0, hips * root.scale.y, 0)


## Da qui in poi il personaggio sta seduto: le sue animazioni diventano le
## varianti sedute (busto e braccia come prima, bacino e gambe da seduto).
static func sit(d: Dictionary) -> void:
	if not d.has("puppet") or d.has("seated_moves"):
		return
	var p: Dictionary = d["puppet"]
	var moves: Dictionary = d["moves"]
	var seated := {}
	for key: String in ["strike", "hit_seated" if moves.has("hit_seated") else "hit"]:
		var move: Array = (moves[key] as Array).duplicate()
		move[0] = Puppet.seated(p, move[0])
		seated["strike" if key == "strike" else "hit"] = move
	var cheer: Array = []
	for clip: Array in moves["cheer"]:
		var move := clip.duplicate()
		move[0] = Puppet.seated(p, move[0])
		cheer.append(move)
	seated["cheer"] = cheer
	seated["slump"] = [_slumped_in_seat(p), 1.0, 0.0]
	var idle: Array = moves["idle"]
	Puppet.idle(p, Puppet.seated(p, idle[0]), idle[1], true)
	d["seated_moves"] = seated
	d["sat"] = float(p["seated_hips"]) * float(d["scale"])


## Battuto ma ancora seduto: piegato in avanti, la testa giù, le braccia a
## penzoloni.
static func _slumped_in_seat(p: Dictionary) -> String:
	var tip := Vector3(0, 0, -1)
	var turns := {"spine": Basis(tip, 0.3), "chest": Basis(tip, 0.65), "head": Basis(tip, 1.05)}
	for side: String in ["l", "r"]:
		var hang := Basis(Vector3.RIGHT, PI / 2.0 if side == "r" else -PI / 2.0)
		turns["upperarm." + side] = Basis(-tip, 0.25) * hang
		turns["lowerarm." + side] = Basis(-tip, 0.45) * hang
	Puppet.make_pose(p, "Accasciato", turns)
	return Puppet.seated(p, "Accasciato")


# --- Pose -------------------------------------------------------------------

## Muove un personaggio. "swing" segue l'animazione del colpo della scena: 0
## fermo, verso 1.9 colpo affondato, sotto zero caricamento. "recoil" è il
## contraccolpo della scena: sale di scatto quando viene colpito. "down" dice
## quanto è avanti la resa dopo una sconfitta (0-1): a piedi cade; a bordo di
## un mezzo ("ride", il mezzo stesso) si accascia al suo posto, oppure, se
## così sparirebbe dietro il bordo del mezzo ("rim"), ci si piega sopra.
static func pose(d: Dictionary, swing: float, time: float, recoil: float = 0.0, down: float = 0.0, ride: Dictionary = {}) -> void:
	if d.has("puppet"):
		_pose_puppet(d, swing, time, recoil, down, ride)
	elif d.has("arm"):
		# Il lavoratore generico ha solo un braccio che gira.
		d["arm"].rotation.z = -0.5 - swing


## Un burattino non si mette in posa a mano: gli si dice quando parte il colpo,
## quando viene colpito e quando è battuto, e lo scheletro fa il resto.
static func _pose_puppet(d: Dictionary, swing: float, time: float, recoil: float, down: float, ride: Dictionary) -> void:
	var p: Dictionary = d["puppet"]
	var seated := not ride.is_empty()
	var moves: Dictionary = d["seated_moves"] if seated and d.has("seated_moves") else d["moves"]
	if seated and d.has("sat") and ride.has("rim"):
		# Il bordo è misurato dal bacino; qui serve dai piedi del personaggio.
		ride = ride.duplicate()
		ride["rim"] = (ride["rim"] as Vector3) + Vector3(0, float(d["sat"]), 0)
	# Sul mezzo aspetta lo scossone prima di accasciarsi.
	var fallen := down > (0.12 if seated else 0.02)
	if fallen and not bool(d.get("fallen", false)):
		d.erase("then")
		# Se sedendosi sparirebbe dietro il bordo del mezzo, ci si piega sopra.
		if ride.has("rim") and d.has("shape") and _hidden_if_slumped(d, ride):
			Puppet.act(p, _lean_on_rim(d, ride), 1.0, 0.0, 0.3, true)
		else:
			var end: Array = moves["slump" if seated else "fall"]
			Puppet.act(p, end[0], end[1], end[2], 0.12, true)
	elif not fallen and bool(d.get("fallen", false)):
		# Si ricomincia: di nuovo in piedi.
		Puppet.idle(p, p["idle"], float(p.get("idle_speed", 1.0)), true)
	elif not fallen:
		if absf(swing) > 0.05 and float(d.get("swing_before", 0.0)) <= 0.05:
			var strike: Array = moves["strike"]
			Puppet.act(p, strike[0], strike[1], strike[2])
			d.erase("then")
		elif recoil > float(d.get("recoil_before", 0.0)) + 0.05 and absf(swing) <= 0.05:
			# A bordo accusa il colpo in un altro modo: quello a piedi abbassa
			# l'arma, che attraverserebbe il mezzo.
			var hit: Array = moves["hit_seated" if seated and moves.has("hit_seated") else "hit"]
			Puppet.act(p, hit[0], hit[1], hit[2])
			d.erase("then")
		elif not (d.get("then", []) as Array).is_empty() and float(p["busy"]) <= 0.12:
			# Finita un'animazione di una serie (l'esultanza), parte la seguente.
			var next: Array = (d["then"] as Array).pop_front()
			Puppet.act(p, next[0], next[1], next[2], 0.12)
	var passed := clampf(time - float(d.get("time_before", time)), 0.0, 0.1)
	d["fallen"] = fallen
	d["swing_before"] = absf(swing)
	d["recoil_before"] = recoil
	d["time_before"] = time
	Puppet.tick(p, time)
	if d.has("cape"):
		_hang_cape(d, passed)
	var slide := float(d.get("slide", 0.0)) / float(d.get("scale", 1.0))
	if not fallen and not seated and absf(slide) > 0.002:
		# Il passo nel colpo: caricando resta piantato il piede davanti,
		# affondando quello dietro (che si lascia un po' trascinare).
		var front := Vector3(-slide if slide < 0.0 else 0.0, 0, 0)
		var back := Vector3(-slide * 0.6 if slide > 0.0 else 0.0, 0, 0)
		Puppet.plant(p, {"l": front, "r": back}, float(d.get("tilt", 0.0)))


## Il mantello pende dalle spalle come stoffa, invece di girare tutto insieme
## col petto: segue il busto quando si volta e quando si piega in avanti (gli
## resta steso sulla schiena, e dalla vita in giù ricade), ma se il busto si
## piega all'indietro o di lato resta appeso dritto. Oltre una certa piega
## (una caduta) torna a seguire il corpo, per non finire dove non deve.
## "cape" è {"top": il gruppo appeso alle spalle, "low": la metà di sotto}.
static func _hang_cape(d: Dictionary, passed: float) -> void:
	var cape: Dictionary = d["cape"]
	var chest := Puppet.turned(d["puppet"], "chest")
	# Di quanto è voltato (y), piegato avanti o indietro (z: sotto zero è in
	# avanti) e di lato (x).
	var bend := chest.get_euler(EULER_ORDER_YZX)
	var back := bend.z * smoothstep(0.5, 1.0, bend.z) if bend.z > 0.0 else bend.z
	var side := bend.x * smoothstep(0.5, 1.0, absf(bend.x))
	var want := Basis(Vector3.UP, bend.y) * Basis(Vector3.BACK, back) * Basis(Vector3.RIGHT, side)
	var top: Node3D = cape["top"]
	var follow := minf(1.0, passed * 14.0) if passed > 0.0 else 1.0
	top.quaternion = top.quaternion.slerp((chest.inverse() * want).get_rotation_quaternion(), follow)
	var low: Node3D = cape["low"]
	low.rotation.z = lerpf(low.rotation.z, maxf(-back, 0.0) * 0.76, follow)


## Dice a un personaggio a piedi di quanto la scena lo ha spostato in avanti
## dal suo posto ("slide", in unità della scena) e inclinato ("tilt", la sua
## rotazione z in radianti) per il colpo: alla prossima pose terrà i piedi a
## terra invece di scivolare. Va chiamata prima di pose.
static func stride(d: Dictionary, slide: float, tilt: float) -> void:
	d["slide"] = slide
	d["tilt"] = tilt


## Fa camminare un personaggio, o lo ferma. Lo sposta chi chiama: qui cambia
## solo l'animazione. La velocità giusta per non far scivolare i piedi è
## walk_pace.
static func walk(d: Dictionary, on: bool) -> void:
	if not d.has("puppet"):
		return
	var clip: Array = d["moves"]["walk" if on else "idle"]
	Puppet.idle(d["puppet"], clip[0], clip[1], true)


## A che velocità cammina, in unità della scena al secondo.
static func walk_pace(d: Dictionary) -> float:
	return float(d["moves"]["walk"][2]) if d.has("puppet") else 1.4


## Esulta una volta, poi torna com'era: un salto, poi l'arma alzata (le
## animazioni di "cheer", una dopo l'altra). A bordo di un mezzo ("seated")
## non salta: nel salto l'arma scende e attraverserebbe il mezzo.
static func cheer(d: Dictionary, seated: bool = false) -> void:
	if d.has("puppet") and not bool(d.get("fallen", false)):
		var moves: Dictionary = d["seated_moves"] if seated and d.has("seated_moves") else d["moves"]
		var clips: Array = (moves["cheer"] as Array).duplicate()
		if seated and clips.size() > 1:
			clips.pop_front()
		var first: Array = clips.pop_front()
		Puppet.act(d["puppet"], first[0], first[1], first[2], 0.15)
		d["then"] = clips


## Di quanto si piega in avanti chi resta sul bordo del mezzo (radianti).
const RIM_LEAN := 1.05


## Vero se, accasciandosi seduto, il personaggio sparirebbe dietro il bordo
## del mezzo: la testa gli resterebbe più in basso del bordo.
static func _hidden_if_slumped(d: Dictionary, ride: Dictionary) -> bool:
	var shape: Dictionary = d["shape"]
	var torso := ((shape["head"] as Vector3).y - (shape["hips"] as Vector3).y) * float(d["scale"])
	if d.has("sat"):
		# Seduto, piegato in avanti: la testa scende a metà busto, sopra il
		# bacino. Se resta appena sopra il bordo non si vede lo stesso.
		return float(d["sat"]) + torso * 0.55 < (ride["rim"] as Vector3).y + 0.2
	return torso < (ride["rim"] as Vector3).y


## La posa di chi, battuto, resta piegato sul bordo del mezzo: petto sul
## bordo, testa giù dall'altra parte, braccia fuori. Del mezzo ("ride")
## servono "rim", il punto del bordo misurato da dove sta in piedi il
## personaggio (davanti, o di fianco: ci si piega da quella parte), e
## "rim_wall", quanto è alta la parete sotto il bordo, dal lato di fuori: se è
## bassa gli avambracci si appoggiano su quello che c'è sotto (un tetto), se
## è alta le braccia pendono. Il bacino si sposta quanto serve perché le
## spalle arrivino oltre il bordo, qualunque sia la statura. Restituisce il
## nome della posa, da dare a Puppet.act.
static func _lean_on_rim(d: Dictionary, ride: Dictionary) -> String:
	var shape: Dictionary = d["shape"]
	var scale: float = d["scale"]
	var rim: Vector3 = ride["rim"]
	# Una posa per ogni bordo (il nome di un'animazione non può avere virgole).
	var name := "Sul bordo %.2f %.2f %.2f" % [rim.x, rim.y, rim.z]
	var hips: Vector3 = shape["hips"]
	var torso := (shape["shoulder"] as Vector3).y - hips.y
	# Da che parte sta il bordo, e l'asse attorno a cui ci si piega per andarci.
	var out := Vector3(rim.x, 0, rim.z).normalized()
	var tip := Vector3.UP.cross(out)
	var shoulders := out * (Vector2(rim.x, rim.z).length() / scale + 0.12) + Vector3.UP * (rim.y / scale + 0.14)
	var seat := shoulders - (out * sin(RIM_LEAN) + Vector3.UP * cos(RIM_LEAN)) * torso
	var bent := Basis(tip, RIM_LEAN)
	var turns := {"spine": bent, "chest": bent, "head": Basis(tip, RIM_LEAN + 0.55)}
	# Quanto stanno le spalle sopra quello che c'è fuori dal bordo, nelle misure del personaggio.
	var above := shoulders.y - rim.y / scale + float(ride.get("rim_wall", 0.3)) / scale
	var limp := above - 0.1 >= float(shape["upper_arm"]) + float(shape["forearm"])
	for side: String in ["l", "r"]:
		# A braccia aperte puntano di lato: prima giù lungo il fianco, poi verso il bordo.
		var hang := Basis(Vector3.RIGHT, PI / 2.0 if side == "r" else -PI / 2.0)
		var upper := 0.15
		var fore := 0.35
		if not limp:
			# Il braccio scende fuori dalla parete finché c'è posto, poi
			# l'avambraccio si stende sul tetto. La destra impugna: tiene la
			# mano piatta, così l'arma si stende sul tetto senza entrarci.
			upper = maxf(0.3, acos(clampf((above - 0.1) / float(shape["upper_arm"]), 0.0, 1.0)))
			fore = PI / 2.0 if side == "r" else 1.35
		var arm := Basis(-tip, upper) * hang
		var forearm := Basis(-tip, fore) * hang
		if (out.z > 0.5 and side == "l") or (out.z < -0.5 and side == "r"):
			# Piegato di fianco, il braccio di sopra ricade davanti al petto.
			arm = Basis(Vector3.BACK, 0.55) * arm
			forearm = Basis(Vector3.BACK, 0.9) * forearm
		turns["upperarm." + side] = arm
		turns["lowerarm." + side] = forearm
		if side == "r" and not limp:
			turns["wrist.r"] = hang
	Puppet.make_pose(d["puppet"], name, turns, seat - Vector3(0, hips.y, 0))
	return name


## Muove un mezzo del giocatore. "s" dice cosa sta succedendo; quello che
## manca vale zero:
##   time, delta   il tempo della scena e quanto ne è passato (obbligatori)
##   rolling       vero se sta correndo: le ruote girano
##   speed         la velocità della corsa
##   bob, sway     quanto sobbalza e quanto rolla (dall'officina; 1 se mancano)
##   swing         il colpo della scena: sotto zero mentre carica, verso 2 quando affonda
##   recoil        il contraccolpo di un colpo subito
##   guard         quanto è in guardia, cioè ha scudo (0-1)
##   turbo, fault  quanto Turbo e quanto Guasto ha addosso
##   down          quanto è avanti la resa dopo una sconfitta (0-1)
## Ognuno dei due mezzi ha il suo carattere: l'ATSniffer42b annusa e si chiude
## a riccio, il TurboDiesel69 impenna e sputa fiamme.
static func drive(d: Dictionary, s: Dictionary) -> void:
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
	# Sconfitto: uno scossone, poi si accascia da un lato e si spegne.
	var alive := 1.0 - smoothstep(0.0, 0.35, down)
	var jolt := smoothstep(0.0, 0.08, down) * (1.0 - smoothstep(0.2, 0.5, down))
	var sag := smoothstep(0.15, 0.8, down)
	# Guasto: ogni tanto perde un colpo, e per un attimo tutto cala.
	var miss := 1.0 if float(s.get("fault", 0.0)) > 0.0 and fmod(time * 3.1, 1.0) < 0.22 else 0.0

	if bool(s.get("rolling", false)):
		for wheel: Node3D in d["wheels"]:
			wheel.rotate_object_local(Vector3.UP, -(4.0 + speed * 2.5) * delta * alive)
	# La cassa sulle sospensioni: sobbalza e rolla con la corsa, si siede
	# indietro per caricare, picchia col muso nel colpo, sbanda se colpita,
	# si abbassa quando è in guardia.
	var body: Node3D = d["body"]
	var bob := float(s.get("bob", 1.0))
	var sway := float(s.get("sway", 1.0))
	body.position = Vector3(sin(time * 55.0) * 0.02 * jolt,
		sin(time * (9.0 + speed * 2.0)) * (0.012 + speed * 0.004) * bob * alive - guard * 0.05 - sag * 0.07 - miss * 0.012, 0)
	body.rotation = Vector3(sin(time * 2.1) * 0.008 * (1.0 + speed * 0.4) * sway * alive + recoil * 0.06 + sag * 0.11, 0,
		sin(time * 3.3) * 0.01 * (1.0 + speed * 0.4) * sway * alive + wind * 0.05 - strike * 0.06 + recoil * 0.05 - sag * 0.04)

	var power := alive * (1.0 - miss * 0.7)
	if d.has("snout"):
		# ATSniffer42b. Annusa: il muso oscilla e ogni tanto si alza di scatto.
		# Per colpire lo alza e lo cala; in guardia lo ripiega sotto di sé e
		# abbassa la parabola, come un riccio; colpito, lo sbatte di lato.
		var calm := alive * (1.0 - guard)
		var sniff := maxf(0.0, sin(time * 0.9)) * sin(time * 9.0) * 0.03 * calm
		var snout: Node3D = d["snout"]
		snout.rotation.y = sin(time * 1.3) * 0.07 * calm + sin(time * 38.0) * recoil * 0.25
		snout.rotation.z = float(d["snout_rest"]) + sin(time * 0.8) * 0.04 * calm + sniff + wind * 0.45 - strike * 0.4 \
			+ recoil * 0.3 - guard * 0.75 - sag * 0.85
		(d["dish"] as Node3D).rotate_y(delta * 1.4 * (1.0 + turbo * 1.5) * calm)
		(d["mast"] as Node3D).rotation.z = -guard * 1.2 - sag * 0.9 + sin(time * 33.0) * recoil * 0.2
	if d.has("engine"):
		# TurboDiesel69. Il motore trema e le fiamme degli scarichi seguono i
		# giri: più velocità e più Turbo, più fuoco; nel colpo una vampata;
		# colpito, tossisce e sbanda di coda. Con la spinta alza il muso.
		var rpm := maxf(1.0 + speed * 0.12 + turbo * 1.2 + strike * 1.5 - recoil * 0.8, 0.2) * power
		(d["engine"] as Node3D).position = Vector3(sin(time * 41.0) * 0.004, sin(time * 37.0) * 0.007, 0) * (0.6 + rpm * 0.5)
		for flame: Node3D in d.get("flames", []):
			var flicker := 1.0 + sin(time * 23.0 + flame.position.x * 9.0) * 0.35
			flame.scale = Vector3(0.9 + rpm * 0.5, 0.5 + rpm * 2.2, 0.9 + rpm * 0.5) * flicker * minf(rpm, 1.0)
		body.rotation.z += (minf(speed, 10.0) * 0.006 + turbo * 0.09 + wind * 0.12) * alive
		body.rotation.y = sin(time * 17.0) * recoil * 0.1
		power *= clampf(0.5 + rpm * 0.4, 0.0, 1.5)
	# Luci e aloni si abbassano con i colpi persi e si spengono alla resa.
	for glow: Array in d.get("glows", []):
		((glow[0] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("strength", float(glow[1]) * power)
	for lamp: Array in d.get("lamps", []):
		(lamp[0] as OmniLight3D).light_energy = float(lamp[1]) * power


# --- Junkiddo --------------------------------------------------------------

## Ragazzino magro e svelto: pentola in testa, occhialoni, felpa rossa troppo
## grande, tanica sulla schiena con le fiale dell'iniezione, piede di porco
## appoggiato alla spalla. Non sta mai fermo.
## Le sue misure per lo scheletro: magro, gambe lunghe, testa grande.
const JUNKIDDO_SHAPE := {"id": "junkiddo", "hips": Vector3(0, 0.84, 0), "spine": Vector3(0, 0.92, 0),
	"chest": Vector3(0, 1.0, 0), "head": Vector3(0.02, 1.4, 0), "shoulder": Vector3(0.02, 1.26, 0.29),
	"upper_arm": 0.3, "forearm": 0.3, "hip_joint": Vector3(0, 0.8, 0.12), "thigh": 0.33, "shin": 0.37, "arm_tuck": 0.45}


## I pezzi sono appesi a uno scheletro (puppet.gd): così sposta il peso,
## colpisce con tutto il corpo e accusa i colpi.
static func junkiddo(k: Kit, parent: Node3D) -> Dictionary:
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
	var shouldered := {"upperarm.r": Basis(Vector3.BACK, -0.2) * down, "lowerarm.r": Basis(Vector3.BACK, 1.35) * down,
		"wrist.r": wrist, "hand.r": wrist}
	Puppet.hold(p, "Idle", shouldered)
	# A bordo di un mezzo, quando è colpito il corpo accusa il colpo ma il
	# piede di porco gli resta sulla spalla: abbassandolo attraverserebbe il mezzo.
	Puppet.copy(p, "Hit_A", "Colpito a bordo")
	Puppet.hold(p, "Colpito a bordo", shouldered)
	# Non sta mai fermo: l'animazione di fondo va più svelta del normale.
	Puppet.idle(p, "Idle", 1.4)
	# Il colpo: nell'animazione il piede di porco cala a 0,63 secondi; la scena
	# vuole l'impatto 0,15 secondi dopo l'inizio, quindi si parte da 0,3 e si
	# va a velocità 2,2.
	return {"root": root, "puppet": p, "shape": JUNKIDDO_SHAPE, "scale": 0.82,
		"moves": {"strike": ["1H_Melee_Attack_Chop", 2.2, 0.3], "hit": ["Hit_A", 1.3, 0.0], "hit_seated": ["Colpito a bordo", 1.3, 0.0],
			"fall": ["Death_A", 1.0, 0.0], "slump": ["Sit_Floor_Down", 1.2, 0.0],
			# "walk": animazione, velocità, e a che passo va (unità al secondo) perché i piedi non scivolino.
			"idle": ["Idle", 1.4], "walk": ["Walking_A", 1.5, 1.4],
			"cheer": [["Jump_Full_Short", 1.3, 0.0], ["Spellcast_Raise", 1.0, 0.0]]}}


# --- Junking ---------------------------------------------------------------

## Il re della discarica: grosso, mantello a brandelli, pancia corazzata da un
## bidone, uno pneumatico per spallaccio, corona di ingranaggi. Sta piantato
## sullo scettro come su un bastone, e respira piano.
## Le sue misure per lo scheletro: grosso, gambe corte, spalle larghe.
const JUNKING_SHAPE := {"id": "junking", "hips": Vector3(0, 0.78, 0), "spine": Vector3(0, 1.1, 0),
	"chest": Vector3(0, 1.26, 0), "head": Vector3(0.02, 1.64, 0), "shoulder": Vector3(0.02, 1.48, 0.4),
	"upper_arm": 0.36, "forearm": 0.36, "hip_joint": Vector3(0, 0.74, 0.18), "thigh": 0.3, "shin": 0.32, "arm_tuck": 0.25}


static func junking(k: Kit, parent: Node3D) -> Dictionary:
	var root := k.group(parent)
	var g := k.group(root)
	g.scale = Vector3.ONE * 1.1
	var p := Puppet.build(g, JUNKING_SHAPE)
	var cape := Color("7a1f2b")
	for side: String in ["l", "r"]:
		# Stivali di ferro, gambe tozze, una piastra sul ginocchio.
		var foot := Puppet.joint_frame(p, "foot." + side)
		k.blob(foot, [[-0.12, 0.2, 0.13, 0.06, 0.0], [0.02, 0.2, 0.13, 0.06, 0.0], [0.09, 0.14, 0.12, 0.0, 0.0]],
			Vector3.ZERO, Kit.IRON, 0.5)
		var shin := Puppet.limb(p, "lowerleg." + side, "foot." + side)
		k.blob(shin, [[-0.3, 0.14, 0.12, 0.0, 0.0], [-0.1, 0.13, 0.12, 0.0, 0.0]], Vector3.ZERO, Kit.IRON, 0.5)
		k.blob(shin, [[-0.2, 0.13, 0.13, 0.0, 0.0], [0.05, 0.15, 0.15, 0.0, 0.0]], Vector3.ZERO, Kit.WOOD_DARK, 0.5)
		k.box(shin, Vector3(0.06, 0.2, 0.2), Vector3(0.15, 0.0, 0), Kit.STEEL_DARK, 0.6)
		var thigh := Puppet.limb(p, "upperleg." + side, "lowerleg." + side)
		k.blob(thigh, [[-0.32, 0.15, 0.15, 0.0, 0.0], [0.06, 0.16, 0.16, 0.0, 0.0]], Vector3.ZERO, Kit.WOOD_DARK, 0.5)

	# Pancia: un bidone tagliato, con le fasce e una valvola. Sta sul bacino.
	var belly := Puppet.body(p, "hips")
	k.lathe(belly, [Vector2(0.27, 0.0), Vector2(0.33, 0.06), Vector2(0.35, 0.3), Vector2(0.33, 0.52), Vector2(0.26, 0.58)],
		Vector3(0.02, 0.74, 0), Kit.YELLOW, 0.85, Vector3.ZERO, 12, 0.0, Kit.RUST)
	for y: float in [0.82, 1.24]:
		k.lathe(belly, [Vector2(0.36, 0.0), Vector2(0.36, 0.05)], Vector3(0.02, y, 0), Kit.IRON, 0.4, Vector3.ZERO, 12)
	k.ring(belly, 0.09, 0.022, Vector3(0.38, 1.04, 0.0), Kit.CORAL, Kit.X_AXIS)
	k.box(belly, Vector3(0.04, 0.16, 0.03), Vector3(0.38, 1.04, 0), Kit.IRON)
	k.box(belly, Vector3(0.04, 0.03, 0.16), Vector3(0.38, 1.04, 0), Kit.IRON)

	# Petto largo e collo di pelliccia.
	var u := Puppet.body(p, "chest")
	k.blob(u, [[1.22, 0.25, 0.33, 0.0, 0.0], [1.46, 0.27, 0.38, 0.0, 0.0], [1.58, 0.2, 0.3, -0.01, 0.0], [1.64, 0.1, 0.12, 0.0, 0.0]],
		Vector3.ZERO, Kit.LEATHER, 0.5)
	k.lathe(u, [Vector2(0.2, 0.0), Vector2(0.3, 0.05), Vector2(0.3, 0.13), Vector2(0.18, 0.18)], Vector3(-0.02, 1.52, 0),
		Kit.BONE, 0.4, Vector3.ZERO, 9, 0.0, Kit.ROCK)
	# Mantello: una falda dietro e brandelli che pendono. È appeso in alto,
	# dietro il collo ("top"), e snodato all'altezza della vita ("low"): così
	# può pendere come stoffa (vedi _hang_cape) invece di girare col petto.
	var cape_at := Vector3(-0.3, 0, 0)
	var cape_up := Vector3(-sin(0.08), cos(0.08), 0)
	var cape_top := k.group(u, cape_at + cape_up * 1.56)
	k.loft(cape_top, [[Kit.rrect(0.1, 0.78, 0.04, 2), 0.9], [Kit.rrect(0.14, 0.66, 0.05, 2), 1.56]],
		-cape_up * 1.56, cape, 0.5, Vector3(0, 0, 0.08), true, 0.0, Kit.RUST_DARK)
	var cape_low := k.group(cape_top, -cape_up * 0.66)
	k.loft(cape_low, [[Kit.rrect(0.1, 0.62, 0.04, 2), 0.36], [Kit.rrect(0.1, 0.78, 0.04, 2), 0.9]],
		-cape_up * 0.9, cape, 0.5, Vector3(0, 0, 0.08), true, 0.0, Kit.RUST_DARK)
	for i in 5:
		var z := -0.3 + i * 0.15
		k.tube(cape_low, PackedVector3Array([Vector3(-0.33, 0.5, z), Vector3(-0.38, 0.3, z + 0.02), Vector3(-0.36, 0.1 + (i % 2) * 0.1, z)]),
			[0.07, 0.06, 0.02], -cape_at - cape_up * 0.9, cape, 0.5, 4, 0.0, Kit.RUST_DARK)
	# Spallacci: uno pneumatico a sinistra, un cofano d'auto a destra.
	k.ring(u, 0.24, 0.1, Vector3(0.0, 1.56, -0.4), Kit.RUBBER, Vector3(0.5, 0, 0), 0.0, 0.3)
	k.lathe(u, [Vector2(0.1, -0.04), Vector2(0.13, 0.0), Vector2(0.1, 0.04)], Vector3(0.0, 1.56, -0.4), Kit.STEEL, 0.5, Vector3(0.5, 0, 0), 8)
	k.loft(u, [[Kit.rrect(0.36, 0.3, 0.06, 2), 0.0], [Kit.rrect(0.42, 0.34, 0.08, 2), 0.05], [Kit.rrect(0.3, 0.26, 0.08, 2), 0.1]],
		Vector3(0.0, 1.54, 0.4), Kit.CORAL, 0.8, Vector3(-0.5, 0, 0), true, 0.0, Kit.RUST_DARK)

	# Testa: barba incolta, occhi accesi sotto la corona.
	var h := Puppet.body(p, "head")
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

	# Braccia grosse, guanti di ferro.
	for side: String in ["l", "r"]:
		var upper := Puppet.limb(p, "upperarm." + side, "lowerarm." + side)
		k.tube(upper, PackedVector3Array([Vector3.ZERO, Vector3(0, -0.36, 0)]), [0.125, 0.11], Vector3.ZERO, Kit.LEATHER, 0.5, 7)
		var fore := Puppet.limb(p, "lowerarm." + side, "wrist." + side)
		k.tube(fore, PackedVector3Array([Vector3.ZERO, Vector3(0, -0.32, 0)]), [0.11, 0.1], Vector3.ZERO, Kit.LEATHER, 0.5, 7)
		k.ball(fore, 0.112, Vector3.ZERO, Kit.LEATHER, 0.5)
		k.ball(fore, 0.125, Vector3(0, -0.36, 0), Kit.IRON, 0.4)
	# Lo scettro, nel pugno destro.
	var weapon := Puppet.grip(p, "r")
	k.lathe(weapon, [Vector2(0.05, -0.86), Vector2(0.035, -0.4), Vector2(0.035, 0.6), Vector2(0.07, 0.72)], Vector3.ZERO,
		Kit.IRON, 0.5, Vector3.ZERO, 6)
	for y: float in [0.16, 0.24]:
		k.ring(weapon, 0.055, 0.016, Vector3(0, y, 0), Kit.GOLD, Vector3.ZERO)
	k.extrude(weapon, Kit.gear_outline(0.22, 8, 0.06), 0.07, Vector3(0, 0.94, 0), Kit.GOLD, 0.6, Kit.Z_AXIS)
	k.crystal(weapon, 0.09, 0.3, Vector3(0, 0.94, 0), Kit.Z_AXIS)
	k.glow(weapon, Vector3(0, 0.94, 0.17), 0.9, Kit.TEAL, 0.35)

	# Da fermo sta piantato sullo scettro come su un bastone: braccio un po'
	# avanti, gomito piegato, scettro dritto con la punta a terra.
	var down := Basis(Vector3.RIGHT, PI / 2.0)
	var wrist := Basis(Vector3.BACK, PI / 2.0) * down
	Puppet.hold(p, "Idle", {"upperarm.r": Basis(Vector3.BACK, 0.3) * down, "lowerarm.r": Basis(Vector3.BACK, 1.15) * down,
		"wrist.r": wrist, "hand.r": wrist})
	# Respira piano. Il colpo è lo stesso di Junkiddo, appena più lento.
	Puppet.idle(p, "Idle", 0.7)
	return {"root": root, "puppet": p, "shape": JUNKING_SHAPE, "scale": 1.1, "cape": {"top": cape_top, "low": cape_low},
		"moves": {"strike": ["1H_Melee_Attack_Chop", 2.0, 0.33], "hit": ["Hit_A", 1.0, 0.0], "hit_seated": ["Hit_B", 1.0, 0.0],
			"fall": ["Death_A", 0.85, 0.0], "slump": ["Sit_Floor_Down", 1.0, 0.0],
			"idle": ["Idle", 0.7], "walk": ["Walking_A", 1.25, 1.4],
			"cheer": [["Jump_Full_Short", 1.1, 0.0], ["Spellcast_Raise", 0.9, 0.0]]}}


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
	var glows: Array = [[k.glow(b, Vector3(2.35, 1.1, 0.25), 0.8, Kit.TEAL, 0.35), 0.35]]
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
	glows.append([k.glow(b, Vector3(0.4, 1.84, 0.3), 1.5, Kit.LAMP, 0.4), 0.4])
	var lamps: Array = [[k.light(b, Vector3(0.6, 1.9, 0.5), Kit.LAMP, 4.0, 5.0), 4.0]]
	# L'altro fianco: la matricola anche qui, gli attrezzi da scavo legati
	# allo scafo, una tanica di scorta.
	k.box(b, Vector3(0.46, 0.2, 0.03), Vector3(0.5, 1.2, -0.69), Kit.CREAM, 0.4)
	for mark: Array in [[0.64, 0.16], [0.54, 0.1], [0.42, 0.16], [0.34, 0.08]]:
		k.box(b, Vector3(0.05, mark[1], 0.03), Vector3(mark[0], 1.2, -0.7), Kit.NAVY)
	k.cyl(b, 0.028, 1.0, Vector3(-0.42, 1.32, -0.73), Kit.WOOD, 0.3, Kit.X_AXIS, -1.0, 6)
	k.box(b, Vector3(0.24, 0.22, 0.03), Vector3(0.17, 1.32, -0.73), Kit.STEEL, 0.5)
	k.cyl(b, 0.028, 0.9, Vector3(-0.38, 1.1, -0.73), Kit.WOOD, 0.3, Kit.X_AXIS, -1.0, 6)
	k.box(b, Vector3(0.05, 0.34, 0.05), Vector3(0.06, 1.1, -0.73), Kit.STEEL, 0.5, Vector3(0, 0, 0.25))
	for x: float in [-0.7, -0.15]:
		k.box(b, Vector3(0.06, 0.4, 0.06), Vector3(x, 1.21, -0.72), Kit.IRON, 0.3)
	k.box(b, Vector3(0.28, 0.36, 0.12), Vector3(-1.05, 1.22, -0.73), Kit.CORAL, 0.6, Vector3.ZERO, 0.0, Kit.RUST_DARK)
	k.cyl(b, 0.04, 0.06, Vector3(-0.98, 1.43, -0.73), Kit.IRON, 0.2)
	k.box(b, Vector3(0.3, 0.04, 0.14), Vector3(-1.05, 1.22, -0.73), Kit.IRON, 0.3)
	# Antenna a parabola: è con quella che fiuta. Sta su un'asta che si piega.
	var mast := k.group(b, Vector3(-1.15, 1.66, -0.3))
	k.cyl(mast, 0.025, 0.7, Vector3(0, 0.34, 0), Kit.IRON, 0.3)
	var dish := k.group(mast, Vector3(0, 0.7, 0))
	k.lathe(dish, [Vector2(0.02, 0.0), Vector2(0.2, 0.05), Vector2(0.26, 0.14)], Vector3.ZERO, Kit.STEEL, 0.5,
		Vector3(0, 0, -1.0), 10)
	k.ball(dish, 0.04, Vector3(0.17, 0.11, 0), Kit.TEAL, 0.0, 1.0)
	# Lo schienale del pilota, che sporge appena dalla torretta.
	k.box(b, Vector3(0.08, 0.44, 0.56), Vector3(-0.84, 1.96, 0), Kit.LEATHER, 0.5, Vector3(0, 0, 0.15), 0.0, Kit.RUST_DARK)
	# "seat": il bacino del pilota seduto, appena sotto il bordo; "rim": il
	# bordo davanti della torretta, misurato da lì; "rim_wall": quanto sporge
	# la torretta dal tetto.
	return {"root": root, "body": b, "wheels": wheels, "seat": Vector3(-0.5, 1.84, 0.0), "rim": Vector3(0.46, 0.1, 0), "rim_wall": 0.28,
		"dish": dish, "mast": mast, "snout": snout, "snout_rest": snout.rotation.z, "glows": glows, "lamps": lamps}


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
	var glows: Array = []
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
		glows.append([k.glow(b, Vector3(0.4, 2.1, z * 0.7), 1.1, Kit.LAMP, 0.4), 0.4])
	var lamps: Array = [[k.light(b, Vector3(0.4, 2.2, 0.7), Kit.LAMP, 3.5, 4.0), 3.5]]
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
	# Lo schienale del pilota.
	k.box(b, Vector3(0.08, 0.44, 0.62), Vector3(-0.94, 1.58, 0), Kit.LEATHER, 0.5, Vector3(0, 0, 0.15), 0.0, Kit.RUST_DARK)
	# "seat": il bacino del pilota seduto, appena sotto il bordo; "rim": il
	# bordo della vasca dal lato che si vede negli scontri, misurato da lì;
	# "rim_wall": quanto è alta la fiancata lì sotto.
	return {"root": root, "body": b, "wheels": wheels, "seat": Vector3(-0.62, 1.46, 0.0), "rim": Vector3(0, 0.1, 0.46), "rim_wall": 0.8,
		"engine": engine, "flames": flames,
		"glows": glows, "lamps": lamps}
