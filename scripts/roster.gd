extends RefCounted
## Corporazioni, personaggi e mezzi (DESIGN.md §4).
##
## Nomi, stili, carte e oggetti di partenza sono decisioni di Davide.
## Le statistiche dei mezzi (velocità di partenza, stazza, urto) sono di
## Davide come idea; i valori, come i punti vita, sono SEGNAPOSTO.

const Config := preload("res://scripts/config.gd")

const CORPORATIONS := {
	"atc": {
		"name": "Absolute Treasure Corp.",
		"theme": "Rottami e rifiuti",
		"characters": ["junkiddo", "junking"],
		"vehicles": ["atsniffer42b", "turbodiesel69"],
	},
}

## Ogni personaggio e ogni mezzo porta sempre le sue 6 carte da scontro.
## "object": l'oggetto di partenza, con il testo per ciascuna delle due facce.
const CHARACTERS := {
	"junkiddo": {
		"name": "Junkiddo",
		"style": "Agile: gioca tante carte e le consuma.",
		"hp": 30,
		"cards": ["iniezione", "iniezione", "rifiuto_affidabile", "rifiuto_affidabile", "vandalismo", "estasi"],
		"object": {
			"rail": "Ogni volta che consumi una carta, un'altra carta in mano costa 1 in meno (minimo 0).",
			"foot": "Ogni volta che consumi una carta, un'altra carta in mano costa 1 in meno (minimo 0).",
		},
	},
	"junking": {
		"name": "Junking",
		"style": "Pilota dei doppi movimenti: si muove ora e prepara la mossa dopo. A piedi scudo e bruciatura.",
		"hp": 40,
		"cards": ["manovra_esperta", "sorpasso_da_re", "sputafuoco", "paraurti_di_fortuna", "fuorigiri", "testacoda"],
		"object": {
			"rail": "Quando ottieni velocità col Turbo, infliggi 2 bruciatura al nemico sullo stesso binario.",
			"foot": "Quando perdi scudo per un danno, la prossima bruciatura che infliggi ne vale 2 in più.",
		},
	},
}

const VEHICLES := {
	"atsniffer42b": {
		"name": "ATSniffer42b",
		"style": "Trasforma la velocità in scudo.",
		"hp": 40,
		## Velocità di partenza: la casella da cui comincia ogni scontro in corsa.
		"start_speed": 4,
		## Stazza: quante caselle occupa e chi sposta chi negli scontri di fianco.
		"size": 1,
		## Urto: il danno che infligge quando è lui a colpire in uno scontro.
		"impact": 10,
		"cards": ["frenata", "frenata", "spinta_frenetica", "spinta_frenetica", "slancio_in_curva", "carica_euforica"],
		"object": {
			"rail": "Ogni volta che perdi velocità, ottieni il doppio in scudo.",
			"foot": "Da fermo non ha velocità: nessun effetto.",
		},
	},
	"turbodiesel69": {
		"name": "TurboDiesel69",
		"style": "Trasforma la velocità in danni.",
		"hp": 30,
		"start_speed": 2,
		"size": 1,
		"impact": 6,
		"cards": ["sgasata_nera", "sgasata_nera", "schianto_in_derapata", "schianto_in_derapata",
			"accelerata_appariscente", "inchiodata_emergenza"],
		"object": {
			"rail": "Ogni volta che una carta di questo mezzo infligge danno oltre lo scudo nemico, ottieni 1 velocità.",
			"foot": "Da fermo non ha velocità: nessun effetto.",
		},
	},
}

const DEFAULT_CORPORATION := "atc"
const DEFAULT_CHARACTER := "junkiddo"
const DEFAULT_VEHICLE := "atsniffer42b"


static func is_vehicle(id: String) -> bool:
	return VEHICLES.has(id)


static func get_unit(id: String) -> Dictionary:
	return VEHICLES[id] if VEHICLES.has(id) else CHARACTERS[id]


static func unit_name(id: String) -> String:
	return get_unit(id)["name"]


## Mazzo da scontro di partenza: la somma delle due metà.
static func deck(character: String, vehicle: String) -> Array[String]:
	var cards: Array[String] = []
	cards.assign(CHARACTERS[character]["cards"])
	cards.append_array(VEHICLES[vehicle]["cards"])
	return cards


## Vita unica = vita del personaggio + vita del mezzo.
static func max_hp(character: String, vehicle: String) -> int:
	return int(CHARACTERS[character]["hp"]) + int(VEHICLES[vehicle]["hp"])


## Velocità con cui il mezzo comincia uno scontro in corsa.
static func start_speed(vehicle: String) -> int:
	return int(VEHICLES[vehicle].get("start_speed", 0))


## Stazza del mezzo: caselle occupate e peso negli scontri di fianco.
static func size(vehicle: String) -> int:
	return int(VEHICLES[vehicle].get("size", 1))


## Urto del mezzo: danno inflitto quando è lui a colpire in uno scontro.
static func impact(vehicle: String) -> int:
	return int(VEHICLES[vehicle].get("impact", Config.COLLISION_DAMAGE))
