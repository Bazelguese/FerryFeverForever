extends RefCounted
## I dati dell'officina: ritocchi ai modelli e scenografie, salvati come file
## di testo (JSON) nella cartella "dati" del progetto.
##
## - dati/modelli/<id>.json       ritocchi a un modello costruito a codice
## - dati/scenografie/<nome>.json una scena di scontro o di un luogo:
##     {"base": "rail|foot|rest|forge|relic|garage", "uso": [tipi di nodo], "decor": true,
##      "shots": [{"yaw", "pitch", "zoom", "x", "y", "hold", "move"}, ...],
##      "giro": "tondo|va_e_vieni|fermo", "actors": {...}, "light": {...},
##      "props": [...]}
##   Ogni chiave di un'inquadratura è facoltativa: se manca vale la scena di
##   partenza (e 5 secondi ferma, 8 di viaggio).
##
## Dal progetto aperto in Godot si scrive in res://dati. In un gioco esportato
## res:// non è scrivibile: lì si salva in user://dati, che ha la precedenza
## in lettura.

const MODELS_DIR := "dati/modelli"
const SETS_DIR := "dati/scenografie"

## I modelli che l'officina sa ritoccare, nell'ordine in cui li mostra.
const MODEL_IDS := ["junkiddo", "junking", "atsniffer42b", "turbodiesel69", "trivella", "esattore", "predone",
	"granchio", "sfera", "ragno", "mostro", "custode", "larva"]
const MODEL_NAMES := {
	"junkiddo": "Junkiddo", "junking": "Junking", "atsniffer42b": "ATSniffer42b", "turbodiesel69": "TurboDiesel69",
	"trivella": "Trivella", "esattore": "Carro esattore", "predone": "Carrello predone",
	"granchio": "Granchio cingolato", "sfera": "Sfera sparabulloni", "ragno": "Ragno a muro",
	"mostro": "Mostro", "custode": "Custode di ottone", "larva": "Larva",
}
## I modelli dei nemici: in officina si vedono da soli, al posto del nemico.
const ENEMY_MODEL_IDS := ["trivella", "esattore", "predone", "granchio", "sfera", "ragno", "mostro", "custode", "larva"]

## Tipi di nodo della mappa che possono richiamare una scenografia, per base.
## Un luogo (site_sets.gd) lo richiama solo il suo nodo.
const USES := {"rail": ["rail"], "foot": ["foot", "boss"], "rest": ["rest"], "forge": ["forge"], "relic": ["relic"], "garage": ["garage"]}
const USE_NAMES := {"rail": "BINARI", "foot": "A PIEDI", "boss": "FONDO", "rest": "INFERMERIA", "forge": "BANCO", "relic": "DEPOSITO",
	"garage": "RIMESSA"}

static var _models := {}
static var _sets := {}
static var _set_names: Array[String] = []
static var _listed := false


# --- File --------------------------------------------------------------------

static func _write_root() -> String:
	return "res://" if OS.has_feature("editor") else "user://"


static func _read_json(relative: String) -> Variant:
	for base: String in ["user://", "res://"]:
		var path := base + relative
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				return parsed
			push_warning("Officina: %s non è un file valido, lo ignoro." % path)
	return null


static func _write_json(relative: String, data: Dictionary) -> bool:
	var path := _write_root() + relative
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Officina: non riesco a scrivere %s." % path)
		return false
	file.store_string(JSON.stringify(data, "\t") + "\n")
	return true


static func _remove(relative: String) -> void:
	for base: String in ["user://", "res://"]:
		if FileAccess.file_exists(base + relative):
			DirAccess.remove_absolute(base + relative)


## Dove finisce un salvataggio, da mostrare a chi usa l'officina.
static func save_place() -> String:
	return "CARTELLA DATI DEL PROGETTO" if OS.has_feature("editor") else "CARTELLA UTENTE"


# --- Modelli -----------------------------------------------------------------

## I ritocchi di un modello: un dizionario che l'officina modifica sul posto.
## Vuoto se il modello non è mai stato toccato.
static func model(id: String) -> Dictionary:
	if not _models.has(id):
		var loaded: Variant = _read_json("%s/%s.json" % [MODELS_DIR, id])
		_models[id] = loaded if loaded is Dictionary else {}
	return _models[id]


static func save_model(id: String) -> bool:
	var data := model(id)
	if data.is_empty():
		_remove("%s/%s.json" % [MODELS_DIR, id])
		return true
	return _write_json("%s/%s.json" % [MODELS_DIR, id], data)


## Butta via i ritocchi non salvati e rilegge il file.
static func reload_model(id: String) -> void:
	var data := model(id)
	data.clear()
	var loaded: Variant = _read_json("%s/%s.json" % [MODELS_DIR, id])
	if loaded is Dictionary:
		data.merge(loaded)


## Un numero dell'animazione di un modello (vedi stage3d.gd), col suo valore
## di partenza se non è stato ritoccato.
static func anim(id: String, key: String, fallback: float) -> float:
	var data := model(id)
	if data.has("anim") and data["anim"].has(key):
		return float(data["anim"][key])
	return fallback


# --- Scenografie -------------------------------------------------------------

## Una scenografia ha sempre almeno un'inquadratura: un dizionario vuoto è
## quella di partenza della scena.
static func empty_set(base: String) -> Dictionary:
	return {"base": base, "uso": [], "decor": true, "props": [], "shots": [{}], "giro": "tondo"}


static func set_names() -> Array[String]:
	if not _listed:
		_listed = true
		var found := {}
		for base: String in ["res://", "user://"]:
			var dir := DirAccess.open(base + SETS_DIR)
			if dir == null:
				continue
			for file in dir.get_files():
				if file.ends_with(".json"):
					found[file.get_basename()] = true
		_set_names.assign(found.keys())
		_set_names.sort()
	return _set_names


static func load_set(name: String) -> Dictionary:
	if not _sets.has(name):
		var loaded: Variant = _read_json("%s/%s.json" % [SETS_DIR, name])
		var data: Dictionary = loaded if loaded is Dictionary else empty_set("rail")
		# Le scenografie della prima officina avevano una sola inquadratura,
		# sotto "camera": diventa la prima dell'elenco.
		if not data.has("shots") or (data["shots"] as Array).is_empty():
			data["shots"] = [data.get("camera", {})]
		data.erase("camera")
		for key: String in ["base", "uso", "decor", "props", "giro"]:
			if not data.has(key):
				data[key] = empty_set("rail")[key]
		_sets[name] = data
	return _sets[name]


static func save_set(name: String, data: Dictionary) -> bool:
	_sets[name] = data
	if not set_names().has(name):
		_set_names.append(name)
		_set_names.sort()
	return _write_json("%s/%s.json" % [SETS_DIR, name], data)


## Butta via le modifiche non salvate a una scenografia e rilegge il file.
static func reload_set(name: String) -> void:
	if not _sets.has(name):
		return
	var data: Dictionary = _sets[name]
	_sets.erase(name)
	var fresh := load_set(name)
	data.clear()
	data.merge(fresh)
	_sets[name] = data


static func delete_set(name: String) -> void:
	_remove("%s/%s.json" % [SETS_DIR, name])
	_sets.erase(name)
	set_names().erase(name)


static func rename_set(old: String, new: String) -> void:
	var data := load_set(old)
	delete_set(old)
	save_set(new, data)


## Un nome libero per una scenografia nuova.
static func free_name(prefix: String) -> String:
	var n := 1
	while set_names().has("%s_%d" % [prefix, n]):
		n += 1
	return "%s_%d" % [prefix, n]


## Solo lettere minuscole, cifre e trattini bassi: diventa un nome di file.
static func clean_name(text: String) -> String:
	var out := ""
	for ch in text.strip_edges().to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
		elif ch == " " or ch == "_" or ch == "-":
			out += "_"
	return out.left(24)


## La scenografia per un nodo della mappa: una di quelle assegnate a quel tipo
## di nodo, sempre la stessa per lo stesso nodo. "" se non ce ne sono: allora
## vale la scena di partenza.
static func pick_set(node_type: String, node_id: int) -> String:
	var fitting: Array[String] = []
	for name in set_names():
		if (load_set(name)["uso"] as Array).has(node_type):
			fitting.append(name)
	if fitting.is_empty():
		return ""
	return fitting[absi(node_id) % fitting.size()]


# --- Numeri nei file ---------------------------------------------------------

static func vec(value: Variant, fallback: Vector3) -> Vector3:
	if value is Array and value.size() == 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback


static func arr(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


static func hex(color: Color) -> String:
	return color.to_html(false)
