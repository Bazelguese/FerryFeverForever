extends RefCounted
## Carte SEGNAPOSTO del mazzo da scontro. Nomi, numeri ed effetti servono solo
## a provare la velocità: niente qui è una decisione di design.
##
## Campi di una carta:
##   name       nome mostrato
##   source     "Lavoratore" o "Carretto" (entrambi portano carte, DESIGN.md §4)
##   cost       energia
##   req_speed  velocità minima per giocarla (non la consuma)
##   use_speed  velocità consumata: N fisso, oppure USE_ALL per consumarla tutta
##   effects    lista di effetti, applicati in ordine:
##     {"type": "damage", "amount": A, "per_speed": P, "hits": H}
##     {"type": "block",  "amount": A, "per_speed": P}
##     {"type": "speed",  "amount": A}
##     {"type": "draw",   "amount": A}
##   "per_speed" moltiplica la velocità che si aveva al momento di giocare la
##   carta (cioè prima di consumarla).

const USE_ALL := -1

const CARDS := {
	"picconata": {
		"name": "Picconata", "source": "Lavoratore", "cost": 1,
		"effects": [{"type": "damage", "amount": 6}],
	},
	"riparo": {
		"name": "Riparo", "source": "Lavoratore", "cost": 1,
		"effects": [{"type": "block", "amount": 5}],
	},
	# --- alzano la velocità ---
	"spinta": {
		"name": "Spinta", "source": "Lavoratore", "cost": 1,
		"effects": [{"type": "speed", "amount": 2}],
	},
	"caldaia": {
		"name": "Caldaia a pressione", "source": "Carretto", "cost": 0,
		"effects": [{"type": "speed", "amount": 1}, {"type": "draw", "amount": 1}],
	},
	# --- richiedono una velocità minima ---
	"carica": {
		"name": "Carica", "source": "Carretto", "cost": 1, "req_speed": 3,
		"effects": [{"type": "damage", "amount": 12}],
	},
	"scia": {
		"name": "Scia", "source": "Carretto", "cost": 1, "req_speed": 2,
		"effects": [{"type": "damage", "amount": 4, "hits": 2}],
	},
	"assetto": {
		"name": "Assetto", "source": "Carretto", "cost": 1, "req_speed": 4,
		"effects": [{"type": "block", "amount": 8}, {"type": "draw", "amount": 1}],
	},
	"colpo_in_corsa": {
		"name": "Colpo in corsa", "source": "Lavoratore", "cost": 1,
		"effects": [{"type": "damage", "amount": 4, "per_speed": 1}],
	},
	# --- consumano la velocità ---
	"frenata": {
		"name": "Frenata", "source": "Carretto", "cost": 1, "use_speed": 2,
		"effects": [{"type": "block", "amount": 10}],
	},
	"lancio_rottami": {
		"name": "Lancio di rottami", "source": "Lavoratore", "cost": 1, "use_speed": 1,
		"effects": [{"type": "damage", "amount": 9}],
	},
	"speronata": {
		"name": "Speronata", "source": "Carretto", "cost": 2, "use_speed": USE_ALL,
		"effects": [{"type": "damage", "amount": 0, "per_speed": 4}],
	},
	"freno_emergenza": {
		"name": "Freno d'emergenza", "source": "Carretto", "cost": 0, "use_speed": USE_ALL,
		"effects": [{"type": "block", "amount": 0, "per_speed": 3}],
	},
	# --- solo per lo scontro a piedi (segnaposto) ---
	"colpo_doppio": {
		"name": "Colpo doppio", "source": "Lavoratore", "cost": 1,
		"effects": [{"type": "damage", "amount": 4, "hits": 2}],
	},
	"barricata": {
		"name": "Barricata", "source": "Lavoratore", "cost": 2,
		"effects": [{"type": "block", "amount": 12}],
	},
	"occhio_lungo": {
		"name": "Occhio lungo", "source": "Lavoratore", "cost": 0,
		"effects": [{"type": "draw", "amount": 2}],
	},
}

## Mazzo da scontro di partenza (17 carte, 12 diverse).
const STARTING_DECK := [
	"picconata", "picconata", "picconata",
	"riparo", "riparo", "riparo",
	"spinta", "spinta",
	"caldaia",
	"carica", "scia", "assetto", "colpo_in_corsa",
	"frenata", "lancio_rottami", "speronata", "freno_emergenza",
]

## Mazzo per lo scontro a piedi: nessuna carta legata alla velocità.
const FOOT_DECK := [
	"picconata", "picconata", "picconata", "picconata", "picconata",
	"riparo", "riparo", "riparo", "riparo",
	"colpo_doppio", "colpo_doppio", "barricata", "occhio_lungo",
]

const DECKS := {"rail": STARTING_DECK, "foot": FOOT_DECK}


static func get_card(id: String) -> Dictionary:
	return CARDS[id]


## Testo della carta, ricavato dai dati così non può andare fuori sincrono.
static func describe(id: String) -> String:
	var card: Dictionary = CARDS[id]
	var lines: Array[String] = []
	var req: int = card.get("req_speed", 0)
	var use: int = card.get("use_speed", 0)
	if req > 0:
		lines.append("Richiede velocità %d." % req)
	if use == USE_ALL:
		lines.append("Consuma tutta la velocità.")
	elif use > 0:
		lines.append("Consuma %d velocità." % use)
	for effect: Dictionary in card["effects"]:
		var amount: int = effect.get("amount", 0)
		var per_speed: int = effect.get("per_speed", 0)
		var value := ""
		if amount > 0 or per_speed == 0:
			value = str(amount)
		if per_speed > 0:
			var scaling := "%d per punto di velocità" % per_speed
			value = scaling if value == "" else "%s + %s" % [value, scaling]
		match effect["type"]:
			"damage":
				var hits: int = effect.get("hits", 1)
				if hits > 1:
					lines.append("Danni: %s, %d volte." % [value, hits])
				else:
					lines.append("Danni: %s." % value)
			"block":
				lines.append("Blocco: %s." % value)
			"speed":
				lines.append("Velocità +%d." % amount)
			"draw":
				lines.append("Pesca %d." % amount)
	return "\n".join(lines)
