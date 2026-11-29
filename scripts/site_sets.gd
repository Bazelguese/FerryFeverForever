extends RefCounted
## I quattro luoghi della mappa come scenografie dell'officina.
##
## Ogni luogo è una scenografia come quelle degli scontri (workshop_data.gd),
## con "base" uguale al tipo di nodo: "rest", "forge", "relic", "garage". La
## sua scena di partenza è fatta di pezzi (site_chunk.gd) che nell'officina
## sono oggetti di scena come gli altri. Finché non se ne salva una, il gioco
## usa quella di partenza.

const SITES := ["rest", "forge", "relic", "garage"]
const NAMES := {"rest": "INFERMERIA", "forge": "BANCO", "relic": "DEPOSITO", "garage": "RIMESSA"}
## Prefisso dei nomi dei file nuovi.
const FILE_NAMES := {"rest": "infermeria", "forge": "banco", "relic": "deposito", "garage": "rimessa"}

## Prefisso dei tipi di oggetto che sono pezzi di un luogo: "luogo_rest_4".
const PREFIX := "luogo_"

## I pezzi di ogni luogo: [nome, perno].
const CHUNKS := {
	"rest": [
		["Tavolato", Vector3(0, 0, 0)],
		["Tappeto", Vector3(-2.1, 0, 0.9)],
		["Teli della tenda", Vector3(0, 0, -3.45)],
		["Tetto e lanternine", Vector3(0, 0, -1.5)],
		["Croce al neon", Vector3(0.3, 1.7, -3.3)],
		["Brandina e flebo", Vector3(-3.1, 0, -2.1)],
		["Brandina occupata", Vector3(3.5, 0, -2.5)],
		["Paravento", Vector3(2.0, 0, -2.7)],
		["Mensole di boccette", Vector3(0, 2.0, -3.25)],
		["Bidone e casse", Vector3(0, 0, -1.0)],
		["Primo piano e luci", Vector3(0, 0, 3.0)],
	],
	"forge": [
		["Lastre e mattoni", Vector3(0, 0, 0)],
		["Fornace", Vector3(3.5, 0, -2.6)],
		["Mantice", Vector3(1.6, 0, -2.3)],
		["Tubi", Vector3(0, 3.5, -3.7)],
		["Ingranaggi a muro", Vector3(0.1, 2.5, -3.55)],
		["Banco e attrezzi", Vector3(-3.25, 0, -2.4)],
		["Lampada da banco", Vector3(-3.9, 1.0, -2.8)],
		["Incudine", Vector3(-0.6, 0, -2.0)],
		["Mola", Vector3(1.9, 0, -1.0)],
		["Catene", Vector3(2.0, 3.0, -1.6)],
		["Rottami e luci", Vector3(0, 0, 0)],
	],
	"relic": [
		["Scacchi e parete", Vector3(0, 0, 0)],
		["Porta blindata", Vector3(2.5, 1.95, -3.7)],
		["Colonnato", Vector3(-3.15, 0, -2.9)],
		["Altare e reliquia", Vector3(-3.15, 0, -2.5)],
		["Stendardi", Vector3(-3.15, 3.0, -2.38)],
		["Cassette di sicurezza", Vector3(-0.8, 2.6, -3.72)],
		["Cristalli", Vector3(0, 0, 0)],
		["Casse", Vector3(-4.0, 0, 2.9)],
		["Forziere e luce", Vector3(-0.2, 0, 3.0)],
	],
	"garage": [
		["Cemento", Vector3(0, 0, 0)],
		["Lamiera", Vector3(0, 0, -3.9)],
		["Saracinesca", Vector3(1.6, 0, -3.78)],
		["Pedana", Vector3(1.6, 0, 0.3)],
		["Paranco e motore", Vector3(1.6, 0, -1.5)],
		["Attrezzi e ruote", Vector3(-3.5, 0, -2.0)],
		["Frecce al neon", Vector3(-3.0, 3.45, -3.7)],
		["Bombole e tubi", Vector3(4.4, 0, -3.0)],
		["Lampade e cavi", Vector3(0, 3.5, 0)],
		["Primo piano e luci", Vector3(0, 0, 3.0)],
	],
}

## Cielo, e dove stanno personaggio e mezzo.
const STAGING := {
	"rest": {"sky": "141e2c", "player": Vector3(-2.0, 0.08, 0.9), "parked": Vector3(1.9, 0.08, 1.2), "parked_yaw": 0.3},
	"forge": {"sky": "20120c", "player": Vector3(-2.1, 0.0, 1.0), "parked": Vector3(1.8, 0.0, 1.5), "parked_yaw": 0.3},
	"relic": {"sky": "120e28", "player": Vector3(-1.5, 0.0, 1.1), "parked": Vector3(2.0, 0.0, 1.4), "parked_yaw": 0.35},
	"garage": {"sky": "0e1424", "player": Vector3(-2.4, 0.0, 1.5), "parked": Vector3(1.6, 0.2, 0.3), "parked_yaw": 0.0},
}

## L'inquadratura di partenza: di fronte, come una scena di teatro.
const SHOT := {"yaw": 0.0, "pitch": 0.42, "zoom": 1.0, "x": -0.2, "y": 1.3}


static func is_site(base: String) -> bool:
	return SITES.has(base)


static func chunk_type(site: String, index: int) -> String:
	return "%s%s_%d" % [PREFIX, site, index]


static func is_chunk(type: String) -> bool:
	return type.begins_with(PREFIX)


## Da "luogo_rest_4" a ["rest", 4]. Vuoto se il pezzo non esiste.
static func parse(type: String) -> Array:
	var parts := type.trim_prefix(PREFIX).rsplit("_", true, 1)
	if parts.size() != 2 or not CHUNKS.has(parts[0]):
		return []
	var index := int(parts[1])
	if index < 0 or index >= (CHUNKS[parts[0]] as Array).size():
		return []
	return [parts[0], index]


## Pavimenti e pareti: nell'officina si scelgono dall'elenco, non col clic,
## altrimenti ogni clic a vuoto li prenderebbe.
static func is_backdrop(type: String) -> bool:
	var found := parse(type)
	return not found.is_empty() and (found[1] == 0 or (found[0] == "garage" and found[1] == 1) or (found[0] == "rest" and found[1] == 2))


static func chunk_name(type: String) -> String:
	var found := parse(type)
	return type if found.is_empty() else str(CHUNKS[found[0]][found[1]][0])


static func pivot(site: String, index: int) -> Vector3:
	return CHUNKS[site][index][1]


## I tipi di oggetto che sono pezzi di quel luogo, in ordine.
static func chunk_types(site: String) -> Array:
	var types: Array = []
	if CHUNKS.has(site):
		for i in (CHUNKS[site] as Array).size():
			types.append(chunk_type(site, i))
	return types


static func _arr(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


## La scenografia di partenza di un luogo: tutti i suoi pezzi al loro posto.
static func default_set(site: String) -> Dictionary:
	var staging: Dictionary = STAGING[site]
	var props: Array = []
	for i in (CHUNKS[site] as Array).size():
		props.append({"type": chunk_type(site, i), "pos": _arr(pivot(site, i)), "yaw": 0.0, "scale": [1.0, 1.0, 1.0]})
	var parked: Vector3 = staging["parked"]
	# Lo spezzone di binario su cui è parcheggiato il mezzo.
	props.append({"type": "binario", "pos": _arr(parked), "yaw": float(staging["parked_yaw"]), "scale": [1.0, 1.0, 1.0]})
	return {
		"base": site, "uso": [site], "decor": true, "giro": "fermo",
		"shots": [SHOT.duplicate()],
		"actors": {"player": _arr(staging["player"]), "parked": _arr(parked), "parked_yaw": float(staging["parked_yaw"])},
		"light": {"sky": str(staging["sky"]), "sun": 0.55},
		"props": props,
	}
