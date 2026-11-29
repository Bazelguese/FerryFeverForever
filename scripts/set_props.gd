extends RefCounted
## Catalogo degli oggetti che una scenografia può mettere in scena, e come si
## costruiscono. Ogni oggetto nei dati è un dizionario:
##   {"type": "barile", "pos": [x,y,z], "yaw": 0.0, "scale": [1,1,1],
##    "color": "e2533a", "energy": 5.0, "range": 8.0, "strength": 0.3}
## "color" vale solo per i tipi che hanno un colore; "energy" e "range" per le
## luci; "strength" per gli aloni.

const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")
const SiteSets := preload("res://scripts/site_sets.gd")
const SiteChunk := preload("res://scripts/site_chunk.gd")

## Nome mostrato e colore di partenza ("" = il tipo non ha un colore suo).
const TYPES := {
	"barile": {"name": "Barile", "color": "e2533a"},
	"barile_a_terra": {"name": "Barile a terra", "color": "f2b01e"},
	"cassa": {"name": "Cassa", "color": ""},
	"ossa": {"name": "Ossa", "color": ""},
	"macerie": {"name": "Macerie", "color": "574060"},
	"lastra": {"name": "Lastra", "color": ""},
	"cristallo": {"name": "Cristallo", "color": "35e0b0"},
	"colonna": {"name": "Colonna", "color": "4f5068"},
	"lanterna": {"name": "Lanterna", "color": ""},
	"binario": {"name": "Binario fermo", "color": ""},
	"scatola": {"name": "Scatola", "color": "4f5068"},
	"cilindro": {"name": "Cilindro", "color": "7f93c9"},
	"luce": {"name": "Luce", "color": "ffb347"},
	"alone": {"name": "Alone", "color": "35e0b0"},
}
const ORDER := ["barile", "barile_a_terra", "cassa", "ossa", "macerie", "lastra", "cristallo", "colonna", "lanterna",
	"binario", "scatola", "cilindro", "luce", "alone"]


static func is_light(spec: Dictionary) -> bool:
	return str(spec.get("type", "")) == "luce"


## Luci e aloni non hanno un corpo da cliccare: l'officina li segna con un'icona.
static func is_marker(spec: Dictionary) -> bool:
	return str(spec.get("type", "")) in ["luce", "alone"]


static func has_color(type: String) -> bool:
	return TYPES.has(type) and str(TYPES[type]["color"]) != ""


static func display_name(spec: Dictionary) -> String:
	return type_name(str(spec.get("type", "")))


static func type_name(type: String) -> String:
	if SiteSets.is_chunk(type):
		return SiteSets.chunk_name(type)
	return str(TYPES[type]["name"]) if TYPES.has(type) else type


## Colore di partenza di un tipo ("" se non ne ha uno suo).
static func type_color(type: String) -> String:
	return str(TYPES[type]["color"]) if TYPES.has(type) else ""


## I tipi che si possono aggiungere a una scenografia: per un luogo, prima i
## suoi pezzi e poi quelli di tutti.
static func order_for(base: String) -> Array:
	var types: Array = SiteSets.chunk_types(base)
	types.append_array(ORDER)
	return types


## Un oggetto nuovo, appoggiato a terra nel punto dato.
static func new_spec(type: String, at: Vector3) -> Dictionary:
	var spec := {"type": type, "pos": [snappedf(at.x, 0.01), 0.0, snappedf(at.z, 0.01)], "yaw": 0.0, "scale": [1.0, 1.0, 1.0]}
	if SiteSets.is_chunk(type):
		# Un pezzo di un luogo nasce all'altezza che ha nella scena di partenza.
		var found := SiteSets.parse(type)
		if not found.is_empty():
			spec["pos"][1] = snappedf(SiteSets.pivot(found[0], found[1]).y, 0.01)
		return spec
	if has_color(type):
		spec["color"] = str(TYPES[type]["color"])
	match type:
		"luce":
			spec["pos"][1] = 2.5
			spec["energy"] = 5.0
			spec["range"] = 8.0
		"alone":
			spec["pos"][1] = 2.0
			spec["strength"] = 0.3
			spec["scale"] = [4.0, 4.0, 4.0]
		"scatola", "cilindro":
			spec["pos"][1] = 0.5
	return spec


## Costruisce l'oggetto dentro un gruppo suo e restituisce il gruppo: posizione,
## rotazione e scala del gruppo le decide chi lo mette in scena.
static func build(k: Kit, parent: Node3D, spec: Dictionary, index: int) -> Node3D:
	var h := k.group(parent)
	var type := str(spec.get("type", ""))
	if SiteSets.is_chunk(type):
		var found := SiteSets.parse(type)
		if not found.is_empty():
			var chunk := SiteChunk.new()
			chunk.k = k
			chunk.site = found[0]
			chunk.index = found[1]
			h.add_child(chunk)
		return h
	var color := Color(str(spec.get("color", TYPES[type]["color"] if has_color(type) else "ffffff")))
	match type:
		"binario":
			for z: float in [-0.5, 0.5]:
				k.box(h, Vector3(4.6, 0.12, 0.08), Vector3(0, 0.16, z), Kit.STEEL_DARK, 0.6)
			for i in 9:
				k.box(h, Vector3(0.22, 0.1, 1.5), Vector3(-2.0 + i * 0.5, 0.05, 0), Kit.WOOD, 0.4, Vector3.ZERO, 0.0, Kit.WOOD_DARK)
		"barile":
			Models.barrel(k, h, Vector3.ZERO, color)
		"barile_a_terra":
			Models.barrel(k, h, Vector3.ZERO, color, true)
		"cassa":
			Models.crate(k, h, Vector3.ZERO, 0.8, 0.0)
		"ossa":
			Models.bones(k, h, Vector3.ZERO)
		"macerie":
			var rng := RandomNumberGenerator.new()
			rng.seed = 100 + index
			Models.rubble(k, h, Vector3.ZERO, rng, 7, 1.2, color)
		"lastra":
			Models.slab(k, h, Vector3(0, 0.2, 0), Vector3(2.0, 0.3, 1.4), Vector3(0.1, 0, 0.1))
		"cristallo":
			k.crystal(h, 0.3, 1.6, Vector3(0, 0.6, 0), Vector3(0.1, 0, 0.15), color)
		"colonna":
			k.box(h, Vector3(1.7, 0.5, 1.7), Vector3(0, 0.25, 0), color, 0.6, Vector3.ZERO, 0.0, Kit.ROCK)
			k.cyl(h, 0.6, 4.0, Vector3(0, 2.5, 0), color, 0.6, Vector3.ZERO, -1.0, 8, 0.0, Kit.ROCK)
			for y in 2:
				k.cyl(h, 0.64, 0.1, Vector3(0, 1.4 + y * 1.5, 0), color.darkened(0.2), 0.5, Vector3.ZERO, -1.0, 8, 0.0, Kit.ROCK)
		"lanterna":
			# Il palo della lanterna è costruito a 3.2 dietro il binario: qui lo
			# si riporta sull'origine, così l'oggetto sta dove lo si mette.
			Models.lantern_frame(k, k.group(h, Vector3(0, 0, 3.2)), 0.0, true, false)
		"scatola":
			k.box(h, Vector3.ONE, Vector3.ZERO, color, 0.5, Vector3.ZERO, 0.0, Kit.ROCK)
		"cilindro":
			k.cyl(h, 0.5, 1.0, Vector3.ZERO, color, 0.5)
		"luce":
			k.light(h, Vector3.ZERO, color, float(spec.get("energy", 5.0)), float(spec.get("range", 8.0)))
		"alone":
			k.glow(h, Vector3.ZERO, 1.0, color, float(spec.get("strength", 0.3)))
	return h
