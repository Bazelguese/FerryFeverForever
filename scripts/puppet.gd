extends RefCounted
## Burattino: uno scheletro umano con animazioni registrate, a cui si appendono
## i pezzi costruiti a codice (kit.gd). Il personaggio resta fatto di solidi
## rigidi, come gli altri modelli, ma gambe, busto, braccia e testa si muovono
## con le animazioni dello scheletro.
##
## Scheletro e animazioni vengono da KayKit "Adventurers" (licenza CC0, vedi
## modelli/LICENZA.txt). Lo scheletro originale è tozzo: qui gli si cambiano
## le misure per farlo combaciare con le proporzioni di ciascun personaggio,
## e le animazioni si adattano di conseguenza.
##
## Le misure ("shape") sono nello spazio del personaggio: x avanti, y in alto,
## z verso la sua destra, a braccia aperte. Quelle di un lato valgono per il
## destro; il sinistro è speculare.
##   {"id": "junkiddo", "hips": Vector3, "spine": Vector3, "chest": Vector3, "head": Vector3,
##    "shoulder": Vector3, "upper_arm": 0.3, "forearm": 0.3,
##    "hip_joint": Vector3, "thigh": 0.33, "shin": 0.37, "arm_tuck": 0.4}
## "arm_tuck" (in radianti) avvicina le braccia ai fianchi in tutte le
## animazioni: nate per un corpo largo, su uno magro le terrebbero troppo aperte.

const SOURCE := "res://modelli/scheletro_umano.scn"

## Dallo spazio del personaggio (guarda +x) a quello dello scheletro (guarda +z).
const TO_SKELETON := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
## Animazioni che girano in tondo; le altre si fermano alla fine.
const LOOPS := ["Idle", "Unarmed_Idle", "2H_Melee_Idle", "Walking_A", "Walking_B", "Walking_C", "Walking_Backwards",
	"Running_A", "Running_B", "Running_Strafe_Left", "Running_Strafe_Right", "Blocking", "Spellcasting", "Jump_Idle",
	"Sit_Chair_Idle", "Sit_Floor_Idle", "Lie_Idle", "1H_Ranged_Aiming", "2H_Ranged_Aiming", "2H_Melee_Attack_Spinning"]

## Animazioni già adattate, per ogni personaggio: {id: AnimationLibrary}.
static var _libraries := {}


## Costruisce lo scheletro con le misure date, dentro "parent".
static func build(parent: Node3D, shape: Dictionary) -> Dictionary:
	var scene: Node3D = (load(SOURCE) as PackedScene).instantiate()
	scene.rotation.y = PI / 2.0
	parent.add_child(scene)
	var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	# Il tempo lo dà chi anima il personaggio (vedi tick): così segue i fermo
	# immagine della scena.
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	# Dove stanno le giunture: prima com'erano, poi con le nuove misure.
	var before := {}
	for i in skeleton.get_bone_count():
		before[skeleton.get_bone_name(i)] = skeleton.get_bone_global_rest(i)
	var at := {}
	for bone: String in ["hips", "spine", "chest", "head"]:
		at[bone] = TO_SKELETON * (shape[bone] as Vector3)
	for side: String in ["l", "r"]:
		var mirror := Vector3(1, 1, 1.0 if side == "r" else -1.0)
		at["upperarm." + side] = TO_SKELETON * ((shape["shoulder"] as Vector3) * mirror)
		# La mano di questi personaggi è un pugno in fondo all'avambraccio:
		# il punto in cui si impugna sta lì dentro, non un palmo più in là
		# come nello scheletro originale.
		_chain(at, before, ["upperarm." + side, "lowerarm." + side, "wrist." + side, "hand." + side, "handslot." + side],
			[float(shape["upper_arm"]), float(shape["forearm"])], 0.0)
		at["upperleg." + side] = TO_SKELETON * ((shape["hip_joint"] as Vector3) * mirror)
		_chain(at, before, ["upperleg." + side, "lowerleg." + side, "foot." + side, "toes." + side],
			[float(shape["thigh"]), float(shape["shin"])])

	var rest := {"root": before["root"]}
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		if not at.has(bone):
			continue
		var parent_bone := skeleton.get_bone_name(skeleton.get_bone_parent(i))
		rest[bone] = Transform3D((before[bone] as Transform3D).basis, at[bone])
		skeleton.set_bone_rest(i, (rest[parent_bone] as Transform3D).affine_inverse() * rest[bone])
		skeleton.reset_bone_pose(i)

	var legs_before: float = before["upperleg.r"].origin.y - before["foot.r"].origin.y
	var legs_now: float = at["upperleg.r"].y - at["foot.r"].y
	var p := {"scene": scene, "skeleton": skeleton, "player": player, "rest": rest, "frames": {},
		"id": str(shape["id"]), "ratio": legs_now / legs_before, "arm_tuck": float(shape.get("arm_tuck", 0.0)),
		"hips_before": (before["hips"] as Transform3D).origin, "hips_now": at["hips"],
		"idle": "", "last": -1.0, "busy": 0.0}
	if not _libraries.has(p["id"]):
		_libraries[p["id"]] = AnimationLibrary.new()
	for name in player.get_animation_library_list():
		p["source"] = player.get_animation_library(name)
		player.remove_animation_library(name)
	player.add_animation_library("", _libraries[p["id"]])
	return p


## Le giunture di un arto: le prime due lunghezze sono date, il resto segue
## la stessa scala, moltiplicata per "rest". Le direzioni restano quelle
## dello scheletro originale.
static func _chain(at: Dictionary, before: Dictionary, bones: Array, lengths: Array, rest: float = 1.0) -> void:
	var scale := 1.0
	for i in range(1, bones.size()):
		var step: Vector3 = before[bones[i]].origin - before[bones[i - 1]].origin
		if i - 1 < lengths.size():
			scale = float(lengths[i - 1]) / step.length()
			at[bones[i]] = (at[bones[i - 1]] as Vector3) + step * scale
		else:
			at[bones[i]] = (at[bones[i - 1]] as Vector3) + step * scale * rest


# --- Dove appendere i pezzi --------------------------------------------------

static func _attachment(p: Dictionary, bone: String) -> BoneAttachment3D:
	var node := BoneAttachment3D.new()
	(p["skeleton"] as Skeleton3D).add_child(node)
	node.bone_name = bone
	return node


## Gruppo attaccato a un osso in cui i pezzi si mettono con le coordinate del
## personaggio fermo a braccia aperte: va bene per bacino, busto, testa, gambe
## e piedi, che in quella posa stanno come nel modello di sempre.
static func body(p: Dictionary, bone: String) -> Node3D:
	var key := "body:" + bone
	if not p["frames"].has(key):
		var group := Node3D.new()
		_attachment(p, bone).add_child(group)
		group.transform = (p["rest"][bone] as Transform3D).affine_inverse() * Transform3D(TO_SKELETON, Vector3.ZERO)
		p["frames"][key] = group
	return p["frames"][key]


## Come body, ma con l'origine nella giuntura: per i pezzi che si descrivono
## meglio a partire da lì (un piede dalla caviglia).
static func joint_frame(p: Dictionary, bone: String) -> Node3D:
	var key := "joint:" + bone
	if not p["frames"].has(key):
		var group := Node3D.new()
		body(p, bone).add_child(group)
		group.position = TO_SKELETON.inverse() * (p["rest"][bone] as Transform3D).origin
		p["frames"][key] = group
	return p["frames"][key]


## Gruppo attaccato a un osso lungo, con l'origine nella giuntura e il pezzo
## che pende verso -y, come un braccio lungo il fianco: x resta "avanti".
static func limb(p: Dictionary, bone: String, toward: String) -> Node3D:
	var key := "limb:" + bone
	if not p["frames"].has(key):
		var from: Vector3 = TO_SKELETON.inverse() * (p["rest"][bone] as Transform3D).origin
		var to: Vector3 = TO_SKELETON.inverse() * (p["rest"][toward] as Transform3D).origin
		var y := -(to - from).normalized()
		var x := (Vector3.RIGHT - y * Vector3.RIGHT.dot(y)).normalized()
		var frame := Transform3D(Basis(x, y, x.cross(y)), from)
		var group := Node3D.new()
		_attachment(p, bone).add_child(group)
		group.transform = (p["rest"][bone] as Transform3D).affine_inverse() * Transform3D(TO_SKELETON, Vector3.ZERO) * frame
		p["frames"][key] = group
	return p["frames"][key]


## Gruppo nel palmo di una mano ("l" o "r"): ciò che si impugna cresce lungo y.
static func grip(p: Dictionary, side: String) -> Node3D:
	var key := "grip:" + side
	if not p["frames"].has(key):
		p["frames"][key] = _attachment(p, "handslot." + side)
	return p["frames"][key]


# --- Animazioni --------------------------------------------------------------

## L'animazione con quel nome, adattata alle misure di questo personaggio: le
## ossa tengono le loro nuove lunghezze, e il bacino sale e scende in
## proporzione alle gambe (così i piedi restano a terra).
static func _clip(p: Dictionary, name: String) -> bool:
	var library: AnimationLibrary = _libraries[p["id"]]
	if library.has_animation(name):
		return true
	var source: AnimationLibrary = p["source"]
	if not source.has_animation(name):
		push_warning("Burattino: animazione sconosciuta " + name)
		return false
	var clip: Animation = source.get_animation(name).duplicate()
	var ratio: float = p["ratio"]
	for track in range(clip.get_track_count() - 1, -1, -1):
		if clip.track_get_type(track) != Animation.TYPE_POSITION_3D:
			continue
		var bone := str(clip.track_get_path(track)).get_slice(":", 1)
		if bone == "hips" or bone == "root":
			var before: Vector3 = p["hips_before"] if bone == "hips" else Vector3.ZERO
			var now: Vector3 = p["hips_now"] if bone == "hips" else Vector3.ZERO
			for key in clip.track_get_key_count(track):
				var value: Vector3 = clip.track_get_key_value(track, key)
				clip.track_set_key_value(track, key, now + (value - before) * ratio)
		else:
			clip.remove_track(track)
	# Qualche osso (polsi, mani) in certe animazioni non ha una traccia sua:
	# gliela si dà, ferma a riposo, così ogni animazione comanda tutte le ossa
	# e non resta in giro la posa di quella precedente.
	var skeleton: Skeleton3D = p["skeleton"]
	var prefix := str(clip.track_get_path(0)).get_slice(":", 0) + ":"
	var moved := {}
	for track in clip.get_track_count():
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			moved[str(clip.track_get_path(track)).get_slice(":", 1)] = true
	for bone: String in p["rest"]:
		if moved.has(bone):
			continue
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, NodePath(prefix + bone))
		clip.rotation_track_insert_key(track, 0.0, skeleton.get_bone_rest(skeleton.find_bone(bone)).basis.get_rotation_quaternion())
	var tuck: float = p["arm_tuck"]
	if tuck != 0.0:
		for track in clip.get_track_count():
			if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
				continue
			var bone := str(clip.track_get_path(track)).get_slice(":", 1)
			if not bone.begins_with("upperarm."):
				continue
			# Il busto, a riposo, non è girato: l'asse "avanti" è z per entrambi.
			var turn := Quaternion(Vector3(0, 0, 1), tuck if bone.ends_with(".r") else -tuck)
			for key in clip.track_get_key_count(track):
				clip.track_set_key_value(track, key, turn * (clip.track_get_key_value(track, key) as Quaternion))
	clip.loop_mode = Animation.LOOP_LINEAR if LOOPS.has(name) else Animation.LOOP_NONE
	library.add_animation(name, clip)
	return true


## Da "di quanto è girato ogni osso nello spazio del personaggio" (vedi hold)
## alla rotazione che va scritta nell'animazione, che è rispetto all'osso padre.
static func _local_turns(p: Dictionary, turns: Dictionary) -> Dictionary:
	var skeleton: Skeleton3D = p["skeleton"]
	var turned := {}
	var local := {}
	for bone: String in turns:
		var turn: Basis = TO_SKELETON * (turns[bone] as Basis) * TO_SKELETON.inverse()
		turned[bone] = turn * (p["rest"][bone] as Transform3D).basis
		var parent_bone := skeleton.get_bone_name(skeleton.get_bone_parent(skeleton.find_bone(bone)))
		var parent_basis: Basis = turned[parent_bone] if turned.has(parent_bone) else (p["rest"][parent_bone] as Transform3D).basis
		local[bone] = (parent_basis.inverse() * (turned[bone] as Basis)).get_rotation_quaternion()
	return local


## Una copia di un'animazione sotto un altro nome, per questo personaggio:
## serve a farne una variante con hold senza toccare l'originale.
static func copy(p: Dictionary, from: String, to: String) -> void:
	var library: AnimationLibrary = _libraries[p["id"]]
	if not library.has_animation(to) and _clip(p, from):
		library.add_animation(to, library.get_animation(from).duplicate())


## Cambia un'animazione per questo personaggio: le ossa indicate restano
## ferme in una posa sua (per esempio l'arma appoggiata alla spalla), il
## resto continua a muoversi. "turns" è {osso: Basis}: di quanto è girato
## quell'osso, nello spazio del personaggio, rispetto a quando sta a braccia
## aperte. Vanno elencati dal padre al figlio.
static func hold(p: Dictionary, name: String, turns: Dictionary) -> void:
	if not _clip(p, name):
		return
	var clip: Animation = (_libraries[p["id"]] as AnimationLibrary).get_animation(name)
	if clip.has_meta("held"):
		return
	clip.set_meta("held", true)
	var local := _local_turns(p, turns)
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := str(clip.track_get_path(track)).get_slice(":", 1)
		if not local.has(bone):
			continue
		while clip.track_get_key_count(track) > 1:
			clip.track_remove_key(track, clip.track_get_key_count(track) - 1)
		clip.track_set_key_value(track, 0, local[bone])


## Ossa che una posa seduta prende dall'animazione da seduto: bacino e gambe.
const SEAT_BONES := ["hips", "upperleg.l", "lowerleg.l", "foot.l", "toes.l", "upperleg.r", "lowerleg.r", "foot.r", "toes.r"]


## La variante seduta di un'animazione, per questo personaggio: busto, braccia
## e testa fanno quello che fanno nell'originale, bacino e gambe stanno fermi
## come in "sit" (seduto su una sedia). Restituisce il nome della variante.
static func seated(p: Dictionary, name: String, sit: String = "Sit_Chair_Idle") -> String:
	var seated_name := name + " seduto"
	var library: AnimationLibrary = _libraries[p["id"]]
	if library.has_animation(seated_name):
		p["seated_hips"] = library.get_animation(seated_name).get_meta("seated_hips", p.get("seated_hips", 0.0))
		return seated_name
	if not _clip(p, name) or not _clip(p, sit):
		return name
	var pose: Animation = library.get_animation(sit)
	var keep := {}
	for track in pose.get_track_count():
		var bone := str(pose.track_get_path(track)).get_slice(":", 1)
		if bone in SEAT_BONES:
			keep[[bone, pose.track_get_type(track)]] = pose.track_get_key_value(track, 0)
	# L'animazione originale siede su una sedia alta, un passo indietro: il
	# bacino si rimette sopra l'origine del personaggio, all'altezza giusta
	# perché le caviglie stiano dove stanno in piedi (i piedi a terra).
	var place := [["hips", Animation.TYPE_POSITION_3D]]
	if keep.has(place[0]):
		var hips: Vector3 = keep[place[0]]
		var ankle := _seated_point(p, keep, hips, ["upperleg.r", "lowerleg.r", "foot.r"])
		hips.y -= ankle.y - (p["rest"]["foot.r"] as Transform3D).origin.y
		hips.x = (p["hips_now"] as Vector3).x
		hips.z = (p["hips_now"] as Vector3).z
		keep[place[0]] = hips
	var clip: Animation = library.get_animation(name).duplicate()
	for track in range(clip.get_track_count() - 1, -1, -1):
		var bone := str(clip.track_get_path(track)).get_slice(":", 1)
		if bone in SEAT_BONES:
			clip.remove_track(track)
	var prefix := str(clip.track_get_path(0)).get_slice(":", 0) + ":"
	for key: Array in keep:
		var track := clip.add_track(key[1])
		clip.track_set_path(track, NodePath(prefix + str(key[0])))
		clip.track_insert_key(track, 0.0, keep[key])
	# Quanto sta in alto il bacino seduto: serve a chi lo mette sul sedile.
	if keep.has(place[0]):
		p["seated_hips"] = (keep[place[0]] as Vector3).y
		clip.set_meta("seated_hips", p["seated_hips"])
	library.add_animation(seated_name, clip)
	return seated_name


## Dove sta, nello spazio dello scheletro, l'ultima giuntura di una catena
## che parte dal bacino, con le rotazioni di "keep" ({[osso, tipo]: valore}).
static func _seated_point(p: Dictionary, keep: Dictionary, hips: Vector3, chain: Array) -> Vector3:
	var skeleton: Skeleton3D = p["skeleton"]
	var rot := [0, Animation.TYPE_ROTATION_3D]
	rot[0] = "hips"
	var at := (p["rest"]["root"] as Transform3D) * Transform3D(Basis(keep.get(rot, Quaternion.IDENTITY) as Quaternion), hips)
	for bone: String in chain:
		rot[0] = bone
		var turn: Quaternion = keep.get(rot, skeleton.get_bone_rest(skeleton.find_bone(bone)).basis.get_rotation_quaternion())
		at = at * Transform3D(Basis(turn), skeleton.get_bone_rest(skeleton.find_bone(bone)).origin)
	return at.origin


## Una posa ferma fatta a mano, da usare poi come un'animazione qualunque (con
## act). "turns" è come in hold: di quanto è girato ogni osso, nello spazio
## del personaggio, rispetto a quando sta a braccia aperte; le ossa non
## elencate seguono il padre. "hips" sposta il bacino, sempre nello spazio del
## personaggio.
static func make_pose(p: Dictionary, name: String, turns: Dictionary, hips: Vector3 = Vector3.ZERO) -> void:
	var library: AnimationLibrary = _libraries[p["id"]]
	if library.has_animation(name) or not _clip(p, "Idle"):
		return
	var prefix := str(library.get_animation("Idle").track_get_path(0)).get_slice(":", 0) + ":"
	var skeleton: Skeleton3D = p["skeleton"]
	var local := _local_turns(p, turns)
	var clip := Animation.new()
	clip.length = 1.0
	for bone: String in p["rest"]:
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, NodePath(prefix + bone))
		clip.rotation_track_insert_key(track, 0.0,
			local.get(bone, skeleton.get_bone_rest(skeleton.find_bone(bone)).basis.get_rotation_quaternion()))
	var place := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(place, NodePath(prefix + "hips"))
	clip.position_track_insert_key(place, 0.0, (p["hips_now"] as Vector3) + TO_SKELETON * hips)
	library.add_animation(name, clip)


## L'animazione di fondo, che riprende dopo ogni azione. Con "now" interrompe
## quello che il personaggio sta facendo (per rialzarlo dopo una caduta).
static func idle(p: Dictionary, name: String, speed: float = 1.0, now: bool = false) -> void:
	if not _clip(p, name):
		return
	p["idle"] = name
	p["idle_speed"] = speed
	if now:
		p["busy"] = 0.0
		p["stay"] = false
	if p["busy"] <= 0.0:
		(p["player"] as AnimationPlayer).play(name, 0.2, speed)


## Un'azione: parte subito, poi si torna all'animazione di fondo. "from" salta
## l'inizio (in secondi dell'animazione), "speed" la accelera. Con "stay" il
## personaggio resta dov'è arrivato (una caduta).
static func act(p: Dictionary, name: String, speed: float = 1.0, from: float = 0.0, blend: float = 0.06,
		stay: bool = false) -> void:
	if not _clip(p, name):
		return
	var player: AnimationPlayer = p["player"]
	player.play(name, blend, speed)
	if from > 0.0:
		player.seek(from, true)
	p["busy"] = (player.current_animation_length - from) / speed
	p["stay"] = stay


## Fa avanzare le animazioni fino al tempo "time" della scena.
static func tick(p: Dictionary, time: float) -> void:
	var delta := 0.0 if p["last"] < 0.0 else clampf(time - float(p["last"]), 0.0, 0.25)
	p["last"] = time
	var player: AnimationPlayer = p["player"]
	if p["busy"] > 0.0:
		p["busy"] = float(p["busy"]) - delta
		if p["busy"] <= 0.0 and p["idle"] != "" and not bool(p.get("stay", false)):
			player.play(p["idle"], 0.18, float(p.get("idle_speed", 1.0)))
	player.advance(delta)


## Sposta i piedi rispetto a dove li ha messi l'animazione, piegando cosce e
## stinchi quanto serve (le ginocchia vanno in avanti): serve a tenere un
## piede piantato mentre il corpo si sposta. Va chiamata dopo tick, a ogni
## fotogramma. "shifts" è {"l": Vector3, "r": Vector3}: di quanto spostare
## ciascun piede, nello spazio del personaggio. "tilt" dice di quanto chi lo
## muove ha inclinato tutto il personaggio attorno ai piedi (la sua rotazione
## z, in radianti: sotto zero è in avanti): i piedi vengono rimessi dove
## sarebbero senza l'inclinazione, piatti a terra. Se una gamba non ci
## arriva, il bacino si abbassa.
static func plant(p: Dictionary, shifts: Dictionary, tilt: float = 0.0) -> void:
	var skeleton: Skeleton3D = p["skeleton"]
	var upright := TO_SKELETON * Basis(Vector3.BACK, -tilt) * TO_SKELETON.inverse()
	var hips := skeleton.find_bone("hips")
	var legs: Array = []
	var drop := 0.0
	for side: String in ["l", "r"]:
		var leg := {"bones": [skeleton.find_bone("upperleg." + side), skeleton.find_bone("lowerleg." + side),
			skeleton.find_bone("foot." + side)]}
		var top := skeleton.get_bone_global_pose(leg["bones"][0])
		var knee := skeleton.get_bone_global_pose(leg["bones"][1])
		var foot := skeleton.get_bone_global_pose(leg["bones"][2])
		leg["thigh"] = top.origin.distance_to(knee.origin)
		leg["shin"] = knee.origin.distance_to(foot.origin)
		leg["to"] = upright * (foot.origin + TO_SKELETON * (shifts.get(side, Vector3.ZERO) as Vector3))
		leg["flat"] = upright * foot.basis
		# Quanto deve scendere il bacino perché questa gamba ci arrivi: ma
		# solo un poco. Oltre, è il piede che si lascia trascinare.
		var reach: float = (leg["thigh"] + leg["shin"]) * 0.985
		var gap: Vector3 = leg["to"] - top.origin
		var aside := Vector2(gap.x, gap.z).length()
		var down := minf(-gap.y, reach)
		var need := down - sqrt(maxf(reach * reach - aside * aside, 0.0))
		var most := reach * 0.09
		if need > most:
			var near := sqrt(maxf(reach * reach - (down - most) * (down - most), 0.0))
			leg["to"] = Vector3(top.origin.x + gap.x * near / aside, (leg["to"] as Vector3).y, top.origin.z + gap.z * near / aside)
			need = most
		drop = maxf(drop, need)
		legs.append(leg)
	if drop > 0.0:
		skeleton.set_bone_pose_position(hips, skeleton.get_bone_pose_position(hips) - Vector3(0, drop, 0))
	for leg: Dictionary in legs:
		var bones: Array = leg["bones"]
		var body := skeleton.get_bone_global_pose(hips)
		var top := skeleton.get_bone_global_pose(bones[0])
		var knee := skeleton.get_bone_global_pose(bones[1])
		var foot := skeleton.get_bone_global_pose(bones[2])
		var to: Vector3 = leg["to"]
		var thigh: float = leg["thigh"]
		var shin: float = leg["shin"]
		var gap := to - top.origin
		var far := clampf(gap.length(), 0.001, thigh + shin - 0.001)
		var along := gap.normalized()
		# Il ginocchio: sul cerchio dove coscia e stinco si incontrano, dalla parte di davanti.
		var forward := Vector3(0, 0, 1)
		var out := (forward - along * forward.dot(along)).normalized()
		var near := (thigh * thigh - shin * shin + far * far) / (2.0 * far)
		var bend := top.origin + along * near + out * sqrt(maxf(thigh * thigh - near * near, 0.0))
		var turn_top := Quaternion((knee.origin - top.origin).normalized(), (bend - top.origin).normalized())
		var top_basis := Basis(turn_top) * top.basis.orthonormalized()
		var turn_knee := Quaternion((turn_top * (foot.origin - knee.origin)).normalized(), (top.origin + along * far - bend).normalized())
		var knee_basis := Basis(turn_knee) * Basis(turn_top) * knee.basis.orthonormalized()
		skeleton.set_bone_pose_rotation(bones[0], (body.basis.orthonormalized().inverse() * top_basis).get_rotation_quaternion())
		skeleton.set_bone_pose_rotation(bones[1], (top_basis.inverse() * knee_basis).get_rotation_quaternion())
		skeleton.set_bone_pose_rotation(bones[2], (knee_basis.inverse() * (leg["flat"] as Basis).orthonormalized()).get_rotation_quaternion())


## Di quanto è girato adesso un osso rispetto a quando sta a braccia aperte,
## nello spazio del personaggio (come i "turns" di hold, ma letto).
static func turned(p: Dictionary, bone: String) -> Basis:
	var skeleton: Skeleton3D = p["skeleton"]
	var now := skeleton.get_bone_global_pose(skeleton.find_bone(bone)).basis.orthonormalized()
	var rest := (p["rest"][bone] as Transform3D).basis.orthonormalized()
	return TO_SKELETON.inverse() * (now * rest.inverse()) * TO_SKELETON


## Dove si trova una giuntura adesso, nello spazio del gruppo che contiene lo
## scheletro (lo stesso in cui sono date le misure).
static func joint(p: Dictionary, bone: String) -> Vector3:
	var skeleton: Skeleton3D = p["skeleton"]
	return TO_SKELETON.inverse() * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
