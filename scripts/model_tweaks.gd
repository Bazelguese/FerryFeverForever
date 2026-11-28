extends RefCounted
## Ritocchi ai modelli costruiti a codice, applicati sopra il modello finito.
##
## Il codice che costruisce un modello resta com'è. Qui, a modello costruito:
## - lo si scala, sposta e gira tutto insieme;
## - si cambia un colore in tutto il modello;
## - si sposta, gira, scala, nasconde o ricolora un singolo pezzo;
## - si aggiungono pezzi semplici (scatola, cilindro, sfera);
## - si cambiano i numeri della posa di un personaggio.
##
## Un pezzo è riconosciuto dalla sua posizione nell'albero del modello (per
## esempio "0/3/1"): se il codice del modello cambia l'ordine dei pezzi, i
## ritocchi a quei pezzi vanno rifatti.
##
## I dati stanno in workshop_data.gd e nei file dati/modelli/<id>.json:
##   {"scale": 1.0, "offset": [x,y,z], "yaw": 0.0, "seat": [x,y,z],
##    "colors": {"f2b01e": "35e0b0"},
##    "parts": {"0/3/1": {"pos": [..], "rot": [..], "scale": [..], "hidden": true, "color": "…"}},
##    "added": [{"shape": "box", "parent": "0/3", "pos": [..], "rot": [..], "scale": [..], "color": "…",
##               "grime": 0.3, "emissive": 0.0}],
##    "pose": {"tempo": 1.5, "rest": [..], "strike": [..], ...},
##    "anim": {"bob": 1.0, ...}}

const Kit := preload("res://scripts/kit.gd")
const Data := preload("res://scripts/workshop_data.gd")

const SHAPES := {"box": "Scatola", "cyl": "Cilindro", "ball": "Sfera"}
## Numeri della posa di un personaggio: quelli semplici e quelli a tre angoli.
const POSE_NUMBERS := ["tempo", "breath", "sway", "weapon_sway"]
const POSE_ANGLES := ["rest", "strike"]

## L'officina lo accende: ogni modello viene preparato appena costruito, anche
## se non ha ancora ritocchi, così i suoi pezzi si possono elencare.
static var always_prepare := false


## Applica i ritocchi salvati per "id" al modello "d" (il dizionario che
## restituiscono le funzioni dei modelli). Si può richiamare quante volte si
## vuole: riparte sempre dal modello com'era appena costruito.
static func apply(k: Kit, d: Dictionary, id: String) -> void:
	if d.is_empty() or not d.has("root"):
		return
	var data := Data.model(id)
	if not d.has("tweak"):
		if data.is_empty() and not always_prepare:
			return  # mai ritoccato: il modello resta intatto
		_prepare(d)
	d["tweak_id"] = id
	var wrap: Node3D = d["tweak"]
	var scale := float(data.get("scale", 1.0))
	wrap.scale = Vector3.ONE * scale
	wrap.position = Data.vec(data.get("offset"), Vector3.ZERO)
	wrap.rotation = Vector3(0, float(data.get("yaw", 0.0)), 0)
	d["tweak_scale"] = scale
	if d.has("seat_orig"):
		d["seat"] = (d["seat_orig"] as Vector3) + Data.vec(data.get("seat"), Vector3.ZERO)

	var remap: Dictionary = data.get("colors", {})
	var overrides: Dictionary = data.get("parts", {})
	for part: Dictionary in d["parts"]:
		var node: MeshInstance3D = part["node"]
		var o: Dictionary = overrides.get(part["path"], {})
		node.position = Data.vec(o.get("pos"), part["pos"])
		node.rotation = Data.vec(o.get("rot"), part["rot"])
		node.scale = Data.vec(o.get("scale"), part["scale"])
		node.visible = bool(part["visible"]) and not bool(o.get("hidden", false))
		node.material_override = _material(k, part, o, remap)

	# I pezzi aggiunti si rifanno da capo ogni volta.
	for old: Node in d["added_nodes"]:
		if is_instance_valid(old):
			old.get_parent().remove_child(old)
			old.queue_free()
	var added_nodes: Array = []
	for spec: Dictionary in data.get("added", []):
		var node := _build_added(k, wrap, spec)
		added_nodes.append(node)
	d["added_nodes"] = added_nodes

	if d.has("rig"):
		var rig: Dictionary = d["rig"]
		var pose: Dictionary = data.get("pose", {})
		var orig: Dictionary = d["rig_orig"]
		for key: String in POSE_NUMBERS:
			rig[key] = float(pose.get(key, orig[key]))
		for key: String in POSE_ANGLES:
			rig[key] = Data.vec(pose.get(key), orig[key])


## La prima volta: mette tutto il modello dentro un gruppo da scalare e
## spostare, e ricorda com'era ogni pezzo.
static func _prepare(d: Dictionary) -> void:
	var root: Node3D = d["root"]
	var wrap := Node3D.new()
	wrap.name = "ritocco"
	for child in root.get_children():
		root.remove_child(child)
		wrap.add_child(child)
	root.add_child(wrap)
	d["tweak"] = wrap
	var parts: Array = []
	_collect(wrap, "", parts)
	d["parts"] = parts
	d["added_nodes"] = []
	if d.has("seat"):
		d["seat_orig"] = d["seat"]
	if d.has("rig"):
		d["rig_orig"] = (d["rig"] as Dictionary).duplicate()


static func _collect(node: Node, path: String, out: Array) -> void:
	for i in node.get_child_count():
		var child := node.get_child(i)
		var child_path := str(i) if path == "" else "%s/%d" % [path, i]
		if child is MeshInstance3D:
			out.append({"node": child, "path": child_path, "pos": child.position, "rot": child.rotation,
				"scale": child.scale, "visible": child.visible, "material": child.material_override,
				"label": _label(child)})
		_collect(child, child_path, out)


static func _label(node: MeshInstance3D) -> String:
	var mesh := node.mesh
	if mesh is BoxMesh:
		return "Scatola"
	if mesh is CylinderMesh:
		return "Cilindro"
	if mesh is SphereMesh:
		return "Sfera"
	if mesh is TorusMesh:
		return "Anello"
	if mesh is QuadMesh:
		return "Alone"
	return "Forma"


static func _is_toon(material: Material) -> bool:
	if not (material is ShaderMaterial and material.shader == Kit.TOON):
		return false
	# I modelli importati hanno la loro immagine al posto del colore.
	return material.get_shader_parameter("use_tex") != true and material.get_shader_parameter("base") is Color


## Il colore di partenza di un pezzo, o null se non è un pezzo colorabile
## (aloni, modelli importati con la loro immagine).
static func base_color(part: Dictionary) -> Variant:
	var material: Material = part["material"]
	if not _is_toon(material):
		return null
	return material.get_shader_parameter("base")


static func _material(k: Kit, part: Dictionary, o: Dictionary, remap: Dictionary) -> Material:
	var original: Material = part["material"]
	var base: Variant = base_color(part)
	if base == null:
		return original
	var wanted: Color = base
	if o.has("color"):
		wanted = Color(str(o["color"]))
	elif remap.has(Data.hex(base)):
		wanted = Color(str(remap[Data.hex(base)]))
	if wanted.is_equal_approx(base):
		return original
	var m: ShaderMaterial = original
	return k.mat(wanted, float(m.get_shader_parameter("grime")), float(m.get_shader_parameter("emissive")),
		m.get_shader_parameter("grime_color"))


static func _build_added(k: Kit, wrap: Node3D, spec: Dictionary) -> MeshInstance3D:
	var parent := node_at(wrap, str(spec.get("parent", "")))
	var color := Color(str(spec.get("color", "f2b01e")))
	var grime := float(spec.get("grime", 0.3))
	var emissive := float(spec.get("emissive", 0.0))
	var node: MeshInstance3D
	match str(spec.get("shape", "box")):
		"cyl":
			node = k.cyl(parent, 0.5, 1.0, Vector3.ZERO, color, grime, Vector3.ZERO, -1.0, 10, emissive)
		"ball":
			node = k.ball(parent, 0.5, Vector3.ZERO, color, grime, emissive)
		_:
			node = k.box(parent, Vector3.ONE, Vector3.ZERO, color, grime, Vector3.ZERO, emissive)
	node.position = Data.vec(spec.get("pos"), Vector3.ZERO)
	node.rotation = Data.vec(spec.get("rot"), Vector3.ZERO)
	node.scale = Data.vec(spec.get("scale"), Vector3.ONE * 0.3)
	node.visible = not bool(spec.get("hidden", false))
	return node


## Il gruppo a un certo percorso dentro il modello; il modello intero se il
## percorso non porta più da nessuna parte.
static func node_at(wrap: Node3D, path: String) -> Node3D:
	var node: Node = wrap
	if path != "":
		for step in path.split("/"):
			var index := int(step)
			if index < 0 or index >= node.get_child_count():
				return wrap
			node = node.get_child(index)
	return node if node is Node3D and not node is MeshInstance3D else wrap


## I colori usati dal modello, com'era appena costruito: [{"color", "count"}].
static func palette(d: Dictionary) -> Array:
	var counts := {}
	var order: Array = []
	for part: Dictionary in d.get("parts", []):
		var base: Variant = base_color(part)
		if base == null:
			continue
		var key := Data.hex(base)
		if not counts.has(key):
			counts[key] = 0
			order.append(base)
		counts[key] += 1
	var out: Array = []
	for color: Color in order:
		out.append({"color": color, "count": counts[Data.hex(color)]})
	return out
