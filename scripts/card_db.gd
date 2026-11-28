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
##     {"type": "speed", "amount": A}          negativo = perdi velocità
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
		"rail": {"name": "Frenata", "effects": [
			{"type": "speed", "amount": -2}, {"type": "block", "amount": 8}]},
		"foot": {"name": "Portellone corazzato", "effects": [{"type": "block", "amount": 6}]},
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
		"foot": {"name": "Portellone corazzato", "effects": [{"type": "block", "amount": 6}]},
	},
	"spinta_frenetica": {
		"owner": "atsniffer42b", "cost": 1,
		"rail": {"name": "Spinta frenetica", "effects": [
			{"type": "speed", "amount": 2}, {"type": "draw", "amount": 1}]},
		"foot": {"name": "Abbaglianti", "effects": [{"type": "damage", "amount": 4, "all": true}]},
	},
	# --- Junkiddo -------------------------------------------------------------
	"iniezione": {
		"owner": "junkiddo", "cost": 0,
		"rail": {"name": "Iniezione", "effects": [
			{"type": "speed", "amount": 1}, {"type": "damage", "amount": 3}]},
		"foot": {"name": "Iniezione", "consume": true, "effects": []},
	},
	"vandalismo": {
		"owner": "junkiddo", "cost": 1,
		"rail": {"name": "Vandalismo", "effects": [
			{"type": "speed", "amount": -1}, {"type": "damage", "amount": 10}]},
		"foot": {"name": "Vandalismo", "consume": true, "effects": [{"type": "damage", "amount": 16}]},
	},
	"rifiuto_affidabile": {
		"owner": "junkiddo", "cost": 1,
		"rail": {"name": "Rifiuto affidabile", "consume": true, "effects": [{"type": "speed", "amount": 3}]},
		"foot": {"name": "Rifiuto affidabile", "effects": [{"type": "damage", "amount": 7}]},
	},
	"estasi": {
		"owner": "junkiddo", "cost": 1,
		"rail": {"name": "Estasi", "consume": true, "effects": [{"type": "speed", "amount": 3}]},
		"foot": {"name": "Estasi", "effects": [
			{"type": "damage_per_consumed", "amount": 2, "per_consumed": 6}]},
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
		"rail": {"name": "Inchiodata d'emergenza", "effects": [
			{"type": "speed", "amount": -2}, {"type": "block", "amount": 8}]},
		"foot": {"name": "Clacson", "effects": [{"type": "status", "status": "fragile", "amount": 2}]},
	},
	"sgasata_nera": {
		"owner": "turbodiesel69", "cost": 1,
		"rail": {"name": "Sgasata nera", "effects": [
			{"type": "speed", "amount": 1}, {"type": "damage", "amount": 6}]},
		"foot": {"name": "Rombo intimidatorio", "effects": [{"type": "damage", "amount": 4}]},
	},
	"schianto_in_derapata": {
		"owner": "turbodiesel69", "cost": 2,
		"rail": {"name": "Schianto in derapata", "effects": [
			{"type": "speed", "amount": -2}, {"type": "damage", "amount": 16}]},
		"foot": {"name": "Idraulica d'eccellenza", "cost": 1, "effects": [
			{"type": "status", "status": "forza", "amount": 2}]},
	},
	# --- Junking: evocazioni --------------------------------------------------
	"rottamuccello": {
		"owner": "junking", "cost": 1,
		"rail": {"name": "Rottamuccello", "effects": [],
			"summon": {"charges": 3, "effects": [{"type": "block", "amount": 4}]}},
		"foot": {"name": "Rottamuccello", "effects": [],
			"summon": {"hp": 8, "effects": [{"type": "damage", "amount": 4}]}},
	},
	"rottamefante": {
		"owner": "junking", "cost": 1,
		"rail": {"name": "Rottamefante", "effects": [],
			"summon": {"charges": 2, "effects": [
				{"type": "enemy_speed", "amount": -1}, {"type": "speed", "amount": -1},
				{"type": "enemy_block_damage", "amount": 8}]}},
		"foot": {"name": "Rottamefante", "effects": [],
			"summon": {"hp": 16, "effects": [{"type": "block", "amount": 5}]}},
	},
	"rottamedraco": {
		"owner": "junking", "cost": 2,
		"rail": {"name": "Rottamedraco", "effects": [],
			"summon": {"charges": 3, "effects": [{"type": "status", "status": "bruciatura", "amount": 3}]}},
		"foot": {"name": "Rottamedraco", "effects": [],
			"summon": {"hp": 10, "effects": [{"type": "damage", "amount": 3, "all": true}]}},
	},
	"rottamante": {
		"owner": "junking", "cost": 1,
		"rail": {"name": "Rottamante", "effects": [],
			"summon": {"charges": 3, "effects": [{"type": "damage", "amount": 5}]}},
		"foot": {"name": "Rottamante", "effects": [],
			"summon": {"hp": 12, "effects": [{"type": "block", "amount": 4}]}},
	},
}

const SCENARIO_LABELS := {"rail": "In corsa", "foot": "A piedi"}


static func get_card(id: String) -> Dictionary:
	return CARDS[id]


static func face(id: String, scenario: String) -> Dictionary:
	return CARDS[id][scenario]


static func face_name(id: String, scenario: String) -> String:
	return CARDS[id][scenario]["name"]


static func cost(id: String, scenario: String) -> int:
	var card: Dictionary = CARDS[id]
	return int(card[scenario].get("cost", card["cost"]))


static func is_summon(id: String, scenario: String) -> bool:
	return CARDS[id][scenario].has("summon")


## Tipo dell'effetto principale di una faccia: serve a scegliere l'icona.
static func main_type(id: String, scenario: String) -> String:
	var f: Dictionary = CARDS[id][scenario]
	var effects: Array = f["summon"]["effects"] if f.has("summon") else f["effects"]
	for effect: Dictionary in effects:
		match effect["type"]:
			"damage", "damage_per_consumed", "block_to_damage", "turn_damage", "status":
				return "damage"
			"block", "enemy_block_damage":
				return "block"
			"speed", "enemy_speed":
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
			"enemy_speed":
				lines.append("%d vel. nemico" % amount)
			"enemy_block_damage":
				lines.append("-%d scudo nemico" % amount)
	return lines


## Righe brevi di una faccia, per la carta.
static func face_lines(id: String, scenario: String) -> Array[String]:
	var f: Dictionary = CARDS[id][scenario]
	var lines: Array[String] = []
	if f.get("consume", false):
		lines.append("Si consuma")
	if f.has("summon"):
		var summon: Dictionary = f["summon"]
		if summon.has("charges"):
			lines.append("Pezzo: %d cariche" % summon["charges"])
		else:
			lines.append("Creatura: vita %d" % summon["hp"])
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
