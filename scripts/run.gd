extends RefCounted
## Lo stato di una discesa: quello che la squadra si porta da un nodo
## all'altro. Vita, mazzo (con le carte potenziate), reliquie trovate e
## potenziamenti del mezzo.
##
## I quattro luoghi (cura, potenziare una carta, reliquia, potenziamento del
## mezzo) sono di Davide. Tutti i numeri qui sotto sono SEGNAPOSTO.

const Roster := preload("res://scripts/roster.gd")
const CardDB := preload("res://scripts/card_db.gd")

## L'infermeria ridà questa parte della vita massima.
const HEAL_FRACTION := 0.3

## Potenziamenti del mezzo offerti dalla rimessa: se ne sceglie uno.
const VEHICLE_UPGRADES := {
	"hp": {"name": "Corazza", "label": "Vita massima", "amount": 8},
	"speed": {"name": "Avviamento", "label": "Velocità di partenza", "amount": 1},
	"impact": {"name": "Sperone", "label": "Urto", "amount": 2},
}
const VEHICLE_UPGRADE_ORDER := ["hp", "speed", "impact"]

## Reliquie da trovare. Le vere le detta Davide: questa è UNA SOLA, DI PROVA,
## messa perché il deposito abbia qualcosa da dare. Se ne possono avere più copie.
const RELICS := {
	"borraccia": {"name": "Borraccia ammaccata", "text": "Dopo ogni scontro vinto recuperi 3 vita.", "heal_after_fight": 3},
}

var character := ""
var vehicle := ""
var hp := 0
var deck: Array[String] = []
var relics: Array[String] = []
var bonus_max_hp := 0
var bonus_speed := 0
var bonus_impact := 0


func start(character_id: String, vehicle_id: String) -> void:
	character = character_id
	vehicle = vehicle_id
	deck = Roster.deck(character, vehicle)
	relics.clear()
	bonus_max_hp = 0
	bonus_speed = 0
	bonus_impact = 0
	hp = max_hp()


func max_hp() -> int:
	return Roster.max_hp(character, vehicle) + bonus_max_hp


func start_speed() -> int:
	return Roster.start_speed(vehicle) + bonus_speed


func impact() -> int:
	return Roster.impact(vehicle) + bonus_impact


# --- Infermeria ------------------------------------------------------------

## Quanta vita ridarebbe adesso l'infermeria.
func heal_amount() -> int:
	return mini(max_hp() - hp, ceili(max_hp() * HEAL_FRACTION))


func heal() -> int:
	var amount := heal_amount()
	hp += amount
	return amount


# --- Banco da lavoro -------------------------------------------------------

## Le carte diverse che si possono ancora potenziare, nell'ordine del mazzo.
func upgradable() -> Array[String]:
	var ids: Array[String] = []
	for id in deck:
		if not CardDB.is_upgraded(id) and not ids.has(id):
			ids.append(id)
	return ids


## Potenzia una copia della carta. Restituisce il nome della carta nuova.
func upgrade_card(id: String) -> String:
	var at := deck.find(id)
	if at < 0 or CardDB.is_upgraded(id):
		return ""
	deck[at] = CardDB.upgraded_id(id)
	return deck[at]


# --- Deposito --------------------------------------------------------------

## La reliquia che il deposito offre. Per ora ce n'è una sola.
func offered_relic() -> String:
	return RELICS.keys()[0]


func add_relic(id: String) -> void:
	relics.append(id)


func relic_count(id: String) -> int:
	return relics.count(id)


# --- Rimessa ---------------------------------------------------------------

## Valore attuale della statistica che un potenziamento tocca.
func vehicle_stat(kind: String) -> int:
	match kind:
		"hp":
			return max_hp()
		"speed":
			return start_speed()
	return impact()


func upgrade_vehicle(kind: String) -> void:
	var amount := int(VEHICLE_UPGRADES[kind]["amount"])
	match kind:
		"hp":
			# La vita in più arriva piena.
			bonus_max_hp += amount
			hp += amount
		"speed":
			bonus_speed += amount
		"impact":
			bonus_impact += amount


# --- Scontri ---------------------------------------------------------------

## Dopo uno scontro vinto: la vita rimasta, più quello che danno le reliquie.
func after_victory(hp_left: int) -> void:
	hp = hp_left
	for id in relics:
		hp += int(RELICS[id].get("heal_after_fight", 0))
	hp = mini(hp, max_hp())


## Riga breve con quello che la squadra ha raccolto, per la mappa.
func summary() -> String:
	var parts: Array[String] = []
	var upgraded := 0
	for id in deck:
		if CardDB.is_upgraded(id):
			upgraded += 1
	if upgraded > 0:
		parts.append("CARTE+ %d" % upgraded)
	for id: String in RELICS:
		if relic_count(id) > 0:
			var label := str(RELICS[id]["name"]).to_upper()
			parts.append(label if relic_count(id) == 1 else "%s X%d" % [label, relic_count(id)])
	if bonus_max_hp > 0:
		parts.append("VITA +%d" % bonus_max_hp)
	if bonus_speed > 0:
		parts.append("VEL +%d" % bonus_speed)
	if bonus_impact > 0:
		parts.append("URTO +%d" % bonus_impact)
	return "  ".join(parts)
