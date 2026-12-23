extends RefCounted
## Carte del mazzo da scontro (DESIGN.md §4.2, §4.3 e §5).
##
## Nomi ed effetti sono decisioni di Davide. Costi e numeri sono SEGNAPOSTO.
##
## Ogni carta ha due facce: "rail" (in corsa) e "foot" (a piedi). Vale quella
## dello scontro in cui ci si trova.
##
## Campi di una carta:
##   owner   chi la porta: un personaggio o un mezzo (vedi roster.gd)
##   cost    energia; una faccia può avere un suo "cost" diverso
##   rail    faccia in corsa
##   foot    faccia a piedi
##
## Campi di una faccia:
##   name     nome mostrato
##   consume  se true la carta, giocata, è fuori gioco fino a fine scontro
##   summon   se presente la carta è un'evocazione:
##              a piedi   {"hp": V, "effects": [...]}       creatura in campo
##              in corsa  {"charges": C, "effects": [...]}  pezzo montato
##            gli effetti sono quelli che fa da sola a ogni turno
##   effects  lista di effetti, applicati in ordine quando si gioca la carta:
##     {"type": "damage", "amount": A, "hits": H, "all": true}
##     {"type": "damage_per_consumed", "amount": A, "per_consumed": P}
##     {"type": "block", "amount": A, "per_speed": P}
##     {"type": "damage", "amount": A, "per_speed": P}  P danni in più per
##            ogni punto di velocità
##     {"type": "speed", "amount": A}          negativo = perdi velocità
##     {"type": "brake", "max": M, ...}        scarico: brucia fino a M velocità
##            e fa qualcosa per ogni punto bruciato davvero:
##              "damage_per": D   D danni per punto, in un colpo solo
##              "block_per": S    S scudo per punto
##              "turbo_bonus": T  Turbo pari ai punti bruciati, più T
##     {"type": "draw", "amount": A}
##     {"type": "block_to_damage", "ratio": R} tutto lo scudo diventa danno x R
##     {"type": "turn_damage", "amount": A}    danni in più per questo turno
##     {"type": "status", "status": "fragile" | "forza" | "bruciatura", "amount": A}
##     {"type": "enemy_speed", "amount": A}
##     {"type": "enemy_block_damage", "amount": A}

const CARDS := {
	# --- ATSniffer42b ---------------------------------------------------------
	"frenata": {
		"owner": "atsniffer42b", "cost": 1,
		"rail": {"name": "Frenata", "effects": [{"type": "brake", "max": 3, "block_per": 2}]},
		"foot": {"name": "Portellone corazzato", "effects": [{"type": "block", "amount": 5}]},
	},
	"carica_euforica": {
		"owner": "atsniffer42b", "cost": 1,
		"rail": {"name": "Carica euforica", "effects": [
			{"type": "speed", "amount": -1}, {"type": "block_to_damage", "ratio": 1.0}]},
		"foot": {"name": "Paraurti rimovibile", "effects": [{"type": "block_to_damage", "ratio": 0.5}]},
	},
	"slancio_in_curva": {
		"owner": "atsniffer42b", "cost": 1,
		"rail": {"name": "Slancio in curva", "cost": 0, "effects": [
			{"type": "block", "amount": 0, "per_speed": 1}]},
		"foot": {"name": "Portellone corazzato", "effects": [{"type": "block", "amount": 5}]},
	},
	"spinta_frenetica": {
		"owner": "atsniffer42b", "cost": 1,
		"rail": {"name": "Spinta frenetica", "effects": [
			{"type": "speed", "amount": 2}, {"type": "draw", "amount": 1}]},
		"foot": {"name": "Abbaglianti", "effects": [{"type": "status", "status": "fiacco", "amount": 2}]},
	},
	# --- Junkiddo -------------------------------------------------------------
	"iniezione": {
		"owner": "junkiddo", "cost": 0,
		"rail": {"name": "Iniezione", "effects": [{"type": "speed", "amount": 1}]},
		"foot": {"name": "Iniezione", "consume": true, "effects": []},
	},
	"vandalismo": {
		"owner": "junkiddo", "cost": 1,
		"rail": {"name": "Vandalismo", "effects": [{"type": "speed", "amount": -1}, {"type": "switch"}]},
		"foot": {"name": "Vandalismo", "consume": true, "effects": [{"type": "damage", "amount": 10}]},
	},
	"rifiuto_affidabile": {
		"owner": "junkiddo", "cost": 1,
		"rail": {"name": "Rifiuto affidabile", "consume": true, "effects": [{"type": "speed", "amount": 3}]},
		"foot": {"name": "Rifiuto affidabile", "effects": [{"type": "damage", "amount": 5}]},
	},
	"estasi": {
		"owner": "junkiddo", "cost": 1,
		"rail": {"name": "Estasi", "consume": true, "effects": [{"type": "speed", "amount": 3}]},
		"foot": {"name": "Estasi", "effects": [
			{"type": "damage_per_consumed", "amount": 2, "per_consumed": 3}]},
	},
	# --- TurboDiesel69 --------------------------------------------------------
	"accelerata_appariscente": {
		"owner": "turbodiesel69", "cost": 1,
		"rail": {"name": "Accelerata appariscente", "effects": [
			{"type": "speed", "amount": 2}, {"type": "turn_damage", "amount": 3}]},
		"foot": {"name": "Clacson", "effects": [{"type": "status", "status": "fragile", "amount": 2}]},
	},
	"inchiodata_emergenza": {
		"owner": "turbodiesel69", "cost": 1,
		"rail": {"name": "Inchiodata d'emergenza", "effects": [{"type": "brake", "max": 3, "block_per": 4}]},
		"foot": {"name": "Clacson", "effects": [{"type": "status", "status": "fragile", "amount": 2}]},
	},
	"sgasata_nera": {
		"owner": "turbodiesel69", "cost": 1,
		"rail": {"name": "Sgasata nera", "effects": [
			{"type": "speed", "amount": 1}, {"type": "damage", "amount": 2, "per_speed": 1}]},
		"foot": {"name": "Rombo intimidatorio", "effects": [{"type": "damage", "amount": 4}]},
	},
	"schianto_in_derapata": {
		"owner": "turbodiesel69", "cost": 2,
		"rail": {"name": "Schianto in derapata", "effects": [{"type": "brake", "max": 5, "damage_per": 4}]},
		"foot": {"name": "Idraulica d'eccellenza", "cost": 1, "effects": [
			{"type": "status", "status": "forza", "amount": 2}]},
	},
	# --- Junking: pilota dei doppi movimenti ---------------------------------
	"manovra_esperta": {
		"owner": "junking", "cost": 1,
		"rail": {"name": "Manovra esperta", "effects": [{"type": "brake", "max": 3, "turbo_bonus": 1}]},
		"foot": {"name": "Manovra esperta", "effects": [{"type": "damage", "amount": 5}]},
	},
	"sorpasso_da_re": {
		"owner": "junking", "cost": 1,
		"rail": {"name": "Sorpasso da re", "effects": [
			{"type": "switch"}, {"type": "status", "status": "turbo", "amount": 1}]},
		"foot": {"name": "Sorpasso da re", "effects": [{"type": "damage", "amount": 5}]},
	},
	"sputafuoco": {
		"owner": "junking", "cost": 1,
		"rail": {"name": "Sputafuoco", "effects": [
			{"type": "status", "status": "bruciatura", "amount": 3, "same_lane": true}]},
		"foot": {"name": "Sputafuoco", "effects": [{"type": "status", "status": "bruciatura", "amount": 3}]},
	},
	"paraurti_di_fortuna": {
		"owner": "junking", "cost": 1,
		"rail": {"name": "Paraurti di fortuna", "effects": [
			{"type": "speed", "amount": 1}, {"type": "block", "amount": 3}]},
		"foot": {"name": "Paraurti di fortuna", "effects": [{"type": "block", "amount": 5}]},
	},
	"fuorigiri": {
		"owner": "junking", "cost": 1,
		"rail": {"name": "Fuorigiri", "effects": [
			{"type": "speed", "amount": 3}, {"type": "status", "status": "guasto", "amount": 3}]},
		"foot": {"name": "Fuorigiri", "effects": [{"type": "damage", "amount": 6}]},
	},
	"testacoda": {
		"owner": "junking", "cost": 1,
		"rail": {"name": "Testacoda", "effects": [{"type": "speed", "amount": -1}, {"type": "switch"}]},
		"foot": {"name": "Testacoda", "effects": [{"type": "block", "amount": 5}]},
	},
}

const SCENARIO_LABELS := {"rail": "In corsa", "foot": "A piedi"}


## Una carta potenziata si scrive col nome della carta più "+": "frenata+".
## Migliorano entrambe le facce (decisione di Davide). Di quanto, è SEGNAPOSTO:
## danni e scudo +3, stati +1 (Guasto -1), velocità guadagnata +1, pesca +1.
## Gli scarichi valgono 1 in più per ogni punto bruciato (o 1 Turbo in più).
## Una faccia che non ha niente da migliorare costa 1 energia in meno.
const UPGRADE_MARK := "+"
const UPGRADE_AMOUNT := 3

static var _upgraded := {}


static func is_upgraded(id: String) -> bool:
	return id.ends_with(UPGRADE_MARK)


static func base_id(id: String) -> String:
	return id.trim_suffix(UPGRADE_MARK)


static func upgraded_id(id: String) -> String:
	return base_id(id) + UPGRADE_MARK


static func get_card(id: String) -> Dictionary:
	if not is_upgraded(id):
		return CARDS[id]
	if not _upgraded.has(id):
		_upgraded[id] = _make_upgraded(CARDS[base_id(id)])
	return _upgraded[id]


static func _make_upgraded(card: Dictionary) -> Dictionary:
	var out: Dictionary = card.duplicate(true)
	for scenario: String in ["rail", "foot"]:
		var f: Dictionary = out[scenario]
		f["name"] = str(f["name"]) + UPGRADE_MARK
		var improved := false
		for effect: Dictionary in f["effects"]:
			if _improve(effect):
				improved = true
		if not improved:
			f["cost"] = maxi(0, int(f.get("cost", out["cost"])) - 1)
	return out


static func _improve(effect: Dictionary) -> bool:
	var amount := int(effect.get("amount", 0))
	match effect["type"]:
		"damage", "block", "turn_damage", "damage_per_consumed", "enemy_block_damage":
			effect["amount"] = amount + UPGRADE_AMOUNT
			return true
		"brake":
			for key: String in ["damage_per", "block_per", "turbo_bonus"]:
				if effect.has(key):
					effect[key] = int(effect[key]) + 1
			return true
		"draw":
			effect["amount"] = amount + 1
			return true
		"speed":
			if amount > 0:
				effect["amount"] = amount + 1
				return true
		"status":
			if effect["status"] == "guasto":
				effect["amount"] = maxi(0, amount - 1)
			else:
				effect["amount"] = amount + 1
			return true
	return false


static func face(id: String, scenario: String) -> Dictionary:
	return get_card(id)[scenario]


static func face_name(id: String, scenario: String) -> String:
	return get_card(id)[scenario]["name"]


static func cost(id: String, scenario: String) -> int:
	var card: Dictionary = get_card(id)
	return int(card[scenario].get("cost", card["cost"]))


static func is_summon(id: String, scenario: String) -> bool:
	return get_card(id)[scenario].has("summon")


## Tipo dell'effetto principale di una faccia: serve a scegliere l'icona.
static func main_type(id: String, scenario: String) -> String:
	var f: Dictionary = get_card(id)[scenario]
	var effects: Array = f["summon"]["effects"] if f.has("summon") else f["effects"]
	for effect: Dictionary in effects:
		match effect["type"]:
			"damage", "damage_per_consumed", "block_to_damage", "turn_damage", "status":
				return "damage"
			"block", "enemy_block_damage":
				return "block"
			"brake":
				if effect.has("damage_per"):
					return "damage"
				return "block" if effect.has("block_per") else "speed"
			"speed", "enemy_speed", "switch":
				return "speed"
			"draw":
				return "draw"
	return "draw"


## Righe brevi di una lista di effetti, ricavate dai dati.
static func effect_lines(effects: Array) -> Array[String]:
	var lines: Array[String] = []
	for effect: Dictionary in effects:
		var amount: int = effect.get("amount", 0)
		match effect["type"]:
			"damage":
				var text := "%d danni" % amount
				if int(effect.get("per_speed", 0)) == 1:
					text = "Danni %d + vel." % amount
				elif int(effect.get("per_speed", 0)) > 1:
					text = "Danni %d + %d x vel." % [amount, effect["per_speed"]]
				if int(effect.get("hits", 1)) > 1:
					text += " x %d" % effect["hits"]
				if effect.get("all", false):
					text += " a tutti"
				lines.append(text)
			"damage_per_consumed":
				lines.append("%d danni" % amount)
				lines.append("+%d per consumata" % effect["per_consumed"])
			"block":
				var per_speed: int = effect.get("per_speed", 0)
				if per_speed == 1 and amount == 0:
					lines.append("Scudo = velocità")
				elif per_speed > 0:
					lines.append("%d scudo +%d x vel" % [amount, per_speed])
				else:
					lines.append("%d scudo" % amount)
			"speed":
				lines.append("%s%d velocità" % ["+" if amount >= 0 else "", amount])
			"brake":
				lines.append("Freni fino a %d" % effect["max"])
				if effect.has("damage_per"):
					lines.append("%d danni per punto" % effect["damage_per"])
				if effect.has("block_per"):
					lines.append("%d scudo per punto" % effect["block_per"])
				if effect.has("turbo_bonus"):
					lines.append("Turbo: persa +%d" % effect["turbo_bonus"])
			"draw":
				lines.append("Pesca %d" % amount)
			"block_to_damage":
				var ratio: float = effect.get("ratio", 1.0)
				lines.append("Scudo in danni" if ratio >= 1.0 else "Metà scudo in danni")
			"turn_damage":
				lines.append("+%d danni (turno)" % amount)
			"status":
				match effect["status"]:
					"fragile":
						lines.append("Fragile %d a tutti" % amount)
					"forza":
						lines.append("Forza +%d" % amount)
					"bruciatura":
						lines.append("Bruciatura %d" % amount)
						if effect.get("same_lane", false):
							lines.append("(stesso binario)")
					"fiacco":
						lines.append("Fiacco %d a tutti" % amount)
					"turbo":
						lines.append("Turbo %d" % amount)
					"guasto":
						lines.append("Guasto %d" % amount)
			"switch":
				lines.append("Cambia binario")
			"enemy_speed":
				lines.append("%d vel. nemico" % amount)
			"enemy_block_damage":
				lines.append("-%d scudo nemico" % amount)
	return lines


## Righe brevi di una faccia, per la carta.
static func face_lines(id: String, scenario: String) -> Array[String]:
	var f: Dictionary = get_card(id)[scenario]
	var lines: Array[String] = []
	if f.get("consume", false):
		lines.append("Si consuma")
	if f.has("summon"):
		var summon: Dictionary = f["summon"]
		if summon.has("charges"):
			lines.append("Pezzo, %d cariche" % summon["charges"])
		else:
			lines.append("Creatura, vita %d" % summon["hp"])
		lines.append("Ogni turno:")
		lines.append_array(effect_lines(summon["effects"]))
	lines.append_array(effect_lines(f["effects"]))
	return lines


## Testo completo di una carta, con entrambe le facce.
static func describe(id: String) -> String:
	var parts: Array[String] = []
	for scenario: String in ["rail", "foot"]:
		parts.append("%s — %s (costo %d)\n%s" % [
			SCENARIO_LABELS[scenario].to_upper(), face_name(id, scenario), cost(id, scenario),
			"\n".join(face_lines(id, scenario))])
	return "\n\n".join(parts)


## Quanta velocità toglie al giocatore una faccia: serve per sapere se la
## carta si può giocare (a velocità zero una frenata non si attiva).
static func speed_needed(id: String, scenario: String) -> int:
	var needed := 0
	for effect: Dictionary in get_card(id)[scenario]["effects"]:
		if effect["type"] == "speed" and int(effect.get("amount", 0)) < 0:
			needed += -int(effect["amount"])
	return needed


## Vero se la faccia ha un effetto che colpisce un nemico solo: con più
## nemici in campo, chi la gioca sceglie quale. Fragile e Fiacco valgono per
## tutti, come i danni segnati "all".
static func is_targeted(id: String, scenario: String) -> bool:
	for effect: Dictionary in get_card(id)[scenario]["effects"]:
		match effect["type"]:
			"damage":
				if not effect.get("all", false):
					return true
			"damage_per_consumed", "block_to_damage", "enemy_speed", "enemy_block_damage":
				return true
			"brake":
				if effect.has("damage_per"):
					return true
			"status":
				if effect["status"] == "bruciatura":
					return true
	return false


## Vero se la faccia ha un effetto che vale solo sullo stesso binario del nemico.
static func needs_same_lane(id: String, scenario: String) -> bool:
	for effect: Dictionary in get_card(id)[scenario]["effects"]:
		if effect.get("same_lane", false):
			return true
	return false
