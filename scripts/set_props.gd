extends RefCounted
## Catalogo degli oggetti che una scenografia può mettere in scena, e come si
## costruiscono. Ogni oggetto nei dati è un dizionario:
##   {"type": "barile", "pos": [x,y,z], "yaw": 0.0, "scale": [1,1,1],
##    "color": "e2533a", "energy": 5.0, "range": 8.0, "strength": 0.3}
## "color" vale solo per i tipi che hanno un colore; "energy" e "range" per le
## luci; "strength" per gli aloni.

const Kit := preload("res://scripts/kit.gd")
const Models := preload("res://scripts/models.gd")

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
	"scatola": {"name": "Scatola", "color": "4f5068"},
	"cilindro": {"name": "Cilindro", "color": "7f93c9"},
	"luce": {"name": "Luce", "color": "ffb347"},
	"alone": {"name": "Alone", "color": "35e0b0"},
}
const ORDER := ["barile", "barile_a_terra", "cassa", "ossa", "macerie", "lastra", "cristallo", "colonna", "lanterna",
	"scatola", "cilindro", "luce", "alone"]


static func is_light(spec: Dictionary) -> bool:
	return str(spec.get("type", "")) == "luce"


## Luci e aloni non hanno un corpo da cliccare: l'officina li segna con un'icona.
static func is_marker(spec: Dictionary) -> bool:
	return str(spec.get("type", "")) in ["luce", "alone"]


static func has_color(type: String) -> bool:
	return TYPES.has(type) and str(TYPES[type]["color"]) != ""


static func display_name(spec: Dictionary) -> String:
	var type := str(spec.get("type", ""))
	return str(TYPES[type]["name"]) if TYPES.has(type) else type


## Un oggetto nuovo, appoggiato a terra nel punto dato.
static func new_spec(type: String, at: Vector3) -> Dictionary:
	var spec := {"type": type, "pos": [snappedf(at.x, 0.01), 0.0, snappedf(at.z, 0.01)], "yaw": 0.0, "scale": [1.0, 1.0, 1.0]}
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
	var color := Color(str(spec.get("color", TYPES[type]["color"] if has_color(type) else "ffffff")))
	match type:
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
