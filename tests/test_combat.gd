extends SceneTree
## Prove delle regole dello scontro, senza grafica.
## Uso:  godot --headless --path . --script res://tests/test_combat.gd

const Combat := preload("res://scripts/combat.gd")
const Config := preload("res://scripts/config.gd")
const CardDB := preload("res://scripts/card_db.gd")
const Roster := preload("res://scripts/roster.gd")
const Run := preload("res://scripts/run.gd")
const MapData := preload("res://scripts/map_data.gd")
const SiteSets := preload("res://scripts/site_sets.gd")
const SetProps := preload("res://scripts/set_props.gd")
const WorkshopData := preload("res://scripts/workshop_data.gd")

var failures := 0
var checks := 0


func _init() -> void:
	test_roster()
	test_card_data()
	test_start()
	test_two_faces()
	test_speed_cards()
	test_speed_rises_each_turn()
	test_speed_drops_with_damage()
	test_block_fades_and_protects_speed()
	test_speed_limit()
	test_reshuffle()
	test_foot_scenario()
	test_consume_and_junkiddo_object()
	test_ats_object()
	test_turbo_object()
	test_block_to_damage()
	test_brake_cards()
	test_brake_blocked_from_behind()
	test_order_example()
	test_live_lines()
	test_live_lines_are_true()
	test_statuses()
	test_enemy_speed()
	test_enemy_braking()
	test_enemy_pays_when_pushed()
	test_enemy_preview()
	test_preview_is_harmless()
	test_lanes()
	test_big_enemy()
	test_enemy_drive()
	test_collisions()
	test_vehicle_stats()
	test_upgraded_cards()
	test_run()
	test_site_sets()
	test_turbo_and_guasto()
	test_junking()
	test_zero_speed()
	test_encounters()
	test_targets()
	test_group_rails()
	test_enemy_intents()
	test_wide_enemy()
	test_jump()
	test_random_playthroughs()
	test_random_encounters()
	print("%d controlli, %d falliti" % [checks, failures])
	quit(1 if failures > 0 else 0)


func check(condition: bool, what: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FALLITO: " + what)


func new_combat(scenario: String = "rail", character: String = "junkiddo", vehicle: String = "atsniffer42b",
		seed_value: int = 1) -> Combat:
	var combat := Combat.new()
	combat.rng.seed = seed_value
	combat.start(0, scenario, character, vehicle)
	# Le prove delle singole regole partono da fermi: la velocità di partenza
	# dei mezzi ha la sua prova (test_start_speed).
	combat.speed = 0
	combat.enemies[0]["speed"] = 0
	# E con un nemico semplice: una casella, nessuna mossa da pilota. Il
	# nemico grosso che guida ha le sue prove (test_big_enemy, test_enemy_drive).
	combat.enemies[0]["size"] = 1
	combat.enemies[0]["drive"] = []
	# E con lo stesso urto per tutti: quello dei mezzi ha la sua prova (test_vehicle_stats).
	combat.player_impact = Config.COLLISION_DAMAGE
	combat.enemies[0]["impact"] = Config.COLLISION_DAMAGE
	return combat


## Mette in mano solo la carta indicata e la gioca.
func play_only(combat: Combat, id: String) -> bool:
	combat.set_hand([id])
	return combat.play_card(0)


## Passa il turno senza giocare e senza subire danni.
func skip_turn(combat: Combat) -> void:
	combat.hand.clear()
	combat.player_block = 1000
	combat.end_turn()


func count_cards(combat: Combat) -> int:
	return (combat.hand.size() + combat.draw_pile.size() + combat.discard_pile.size()
		+ combat.consumed_pile.size() + combat.summons.size())


func test_roster() -> void:
	for corp: String in Roster.CORPORATIONS:
		var data: Dictionary = Roster.CORPORATIONS[corp]
		for character: String in data["characters"]:
			check(Roster.CHARACTERS.has(character), "personaggio definito: " + character)
			for vehicle: String in data["vehicles"]:
				check(Roster.VEHICLES.has(vehicle), "mezzo definito: " + vehicle)
				var deck := Roster.deck(character, vehicle)
				check(deck.size() == 12, "mazzo di partenza da 12 carte: %s + %s" % [character, vehicle])
				var own := 0
				for id: String in deck:
					check(CardDB.CARDS.has(id), "carta del mazzo definita: " + id)
					if CardDB.get_card(id)["owner"] == character:
						own += 1
				check(own == 6, "6 carte del personaggio e 6 del mezzo: %s + %s" % [character, vehicle])
	for id: String in Roster.CHARACTERS.keys() + Roster.VEHICLES.keys():
		var unit := Roster.get_unit(id)
		check(unit["object"].has("rail") and unit["object"].has("foot"), "oggetto con due facce: " + id)


func test_card_data() -> void:
	check(CardDB.CARDS.size() == 18, "18 carte diverse")
	for id: String in CardDB.CARDS:
		var card := CardDB.get_card(id)
		check(Roster.CHARACTERS.has(card["owner"]) or Roster.VEHICLES.has(card["owner"]), "proprietario noto: " + id)
		for scenario: String in ["rail", "foot"]:
			check(card.has(scenario) and str(card[scenario]["name"]) != "", "faccia con nome: %s %s" % [id, scenario])
			check(CardDB.cost(id, scenario) >= 0, "costo valido: %s %s" % [id, scenario])
		check(CardDB.describe(id) != "", "la carta ha un testo: " + id)
		check(not CardDB.is_summon(id, "rail") and not CardDB.is_summon(id, "foot"), "nessuna evocazione: " + id)


func test_start() -> void:
	var c := new_combat()
	check(c.speed == 0, "la velocità parte da zero")
	check(c.player_hp == Roster.max_hp("junkiddo", "atsniffer42b"), "vita unica = personaggio + mezzo")
	check(c.energy == Config.ENERGY_PER_TURN, "energia piena al primo turno")
	check(c.hand.size() == Config.CARDS_PER_TURN, "mano iniziale")
	check(count_cards(c) == 12, "tutte le carte sono nel mazzo o in mano")
	test_start_speed()


func test_start_speed() -> void:
	var c := Combat.new()
	c.start(0, "rail", "junkiddo", "atsniffer42b")
	check(c.speed == 4, "l'ATSniffer42b parte da velocità 4")
	check(c.enemies[0]["speed"] == int(Config.ENCOUNTERS["rail"]["trivella"]["enemies"][0]["cell"]), "anche il nemico parte dalla sua velocità")
	c = Combat.new()
	c.start(0, "rail", "junkiddo", "turbodiesel69")
	check(c.speed == 2, "il TurboDiesel69 parte da velocità 2")
	c = Combat.new()
	c.start(2, "rail", "junkiddo", "turbodiesel69")
	check(c.speed == 4, "il bonus di un evento si somma alla partenza")
	c = Combat.new()
	c.start(0, "foot", "junkiddo", "atsniffer42b")
	check(c.speed == 0 and c.enemies[0]["speed"] == 0, "a piedi non c'è velocità di partenza")
	check(not (c.same_lane() and c.speed == c.enemies[0]["speed"]), "non si parte nella stessa casella")


func test_two_faces() -> void:
	# La stessa carta fa cose diverse in corsa e a piedi.
	var rail := new_combat("rail")
	rail.speed = 3
	check(play_only(rail, "frenata"), "Frenata giocabile in corsa")
	check(rail.speed == 0, "Frenata brucia fino a 3 velocità")
	var foot := new_combat("foot")
	check(play_only(foot, "frenata"), "Portellone corazzato giocabile a piedi")
	check(foot.player_block == 5, "Portellone corazzato dà 5 scudo")
	check(CardDB.face_name("frenata", "rail") == "Frenata" and CardDB.face_name("frenata", "foot") == "Portellone corazzato",
		"le due facce hanno nomi diversi")
	# Una faccia può avere un costo suo.
	check(CardDB.cost("slancio_in_curva", "rail") == 0 and CardDB.cost("slancio_in_curva", "foot") == 1, "costo per faccia")


func test_speed_cards() -> void:
	var c := new_combat("rail", "junkiddo", "turbodiesel69")
	var hp: int = c.enemies[0]["hp"]
	check(play_only(c, "iniezione"), "Iniezione giocabile")
	check(c.speed == 1 and c.enemies[0]["hp"] == hp, "Iniezione in corsa: +1 velocità, niente danno (è una carta da pilota)")
	c = new_combat()
	c.speed = 4
	check(play_only(c, "slancio_in_curva"), "Slancio in curva giocabile")
	check(c.speed == 4 and c.player_block == 4, "Slancio in curva: scudo pari alla velocità, senza consumarla")
	c = new_combat()
	c.energy = 0
	c.speed = 3
	check(not play_only(c, "frenata"), "senza energia non si gioca")
	check(play_only(c, "iniezione"), "una carta a costo zero si gioca anche senza energia")
	c = new_combat()
	c.set_hand(["spinta_frenetica"])
	check(c.play_card(0) and c.speed == 2 and c.hand.size() == 1, "Spinta frenetica: +2 velocità e pesca")


func test_speed_rises_each_turn() -> void:
	var c := new_combat()
	c.hand.clear()
	c.end_turn()
	check(c.turn == 2, "si passa al turno 2")
	check(c.speed == Config.SPEED_PER_TURN, "la velocità sale da sola a ogni turno")
	check(c.energy == Config.ENERGY_PER_TURN, "l'energia si ricarica")
	check(c.hand.size() == Config.CARDS_PER_TURN, "si pesca una nuova mano")


func test_speed_drops_with_damage() -> void:
	var c := new_combat("rail", "junkiddo", "turbodiesel69")
	c.hand.clear()
	c.speed = 4
	var hp := c.player_hp
	c.end_turn()  # attacco da 8, nessun blocco, nemico a velocità 0
	check(c.player_hp == hp - 8, "l'attacco toglie 8 vita")
	check(c.speed == 4 - 2 + Config.SPEED_PER_TURN, "8 danni tolgono 2 velocità (1 ogni 5, per eccesso)")


func test_block_fades_and_protects_speed() -> void:
	var c := new_combat()
	c.hand.clear()
	c.speed = 3
	c.player_block = 20
	var hp := c.player_hp
	c.end_turn()
	check(c.player_hp == hp, "lo scudo assorbe l'attacco")
	check(c.speed == 3 + Config.SPEED_PER_TURN, "un colpo del tutto bloccato non toglie velocità")
	check(c.player_block == 0, "lo scudo svanisce al turno dopo")


func test_speed_limit() -> void:
	var c := new_combat()
	check(c.current_segment()["limit"] == -1, "turno 1: rettilineo senza limite")
	check(c.next_segment()["limit"] == 4, "il prossimo tratto è visibile: curva, limite 4")
	skip_turn(c)
	check(c.current_segment()["name"] == "Curva", "turno 2: curva")
	c.speed = 6
	check(c.overspeed_damage() == 2 * Config.OVERSPEED_DAMAGE_PER_POINT, "anteprima del danno da eccesso")
	var hp := c.player_hp
	skip_turn(c)
	check(c.player_hp == hp - 2 * Config.OVERSPEED_DAMAGE_PER_POINT, "sopra il limite si subiscono danni che lo scudo non ferma")

	c = new_combat()
	skip_turn(c)
	c.speed = 4
	hp = c.player_hp
	skip_turn(c)
	check(c.player_hp == hp, "alla velocità del limite nessun danno")


func test_reshuffle() -> void:
	var c := new_combat()
	for i in 8:
		c.player_block = 1000
		c.speed = 0
		c.enemies[0]["speed"] = 0
		c.end_turn()
		check(c.hand.size() == Config.CARDS_PER_TURN, "mano piena dopo il rimescolamento")
		check(count_cards(c) == 12, "nessuna carta persa o duplicata")


func test_foot_scenario() -> void:
	var c := Combat.new()
	c.rng.seed = 3
	c.start(5, "foot")
	check(not c.use_speed and c.speed == 0, "a piedi non c'è velocità, nemmeno col bonus")
	check(c.enemies[0]["name"] == Config.ENEMY_TYPES["creatura"]["name"], "a piedi il nemico è il mostro")
	check(count_cards(c) == 12, "a piedi si usa lo stesso mazzo")
	for i in 6:
		skip_turn(c)
		check(c.speed == 0 and c.enemies[0]["speed"] == 0 and c.overspeed_damage() == 0,
			"a piedi la velocità resta a zero e non ci sono limiti")


func test_consume_and_junkiddo_object() -> void:
	var c := new_combat("foot")
	c.set_hand(["iniezione", "rifiuto_affidabile"])
	check(c.play_card(0), "Iniezione giocabile a piedi")
	check(c.consumed_pile.size() == 1 and c.discard_pile.is_empty(), "Iniezione a piedi si consuma")
	check(c.card_cost(c.hand[0]) == 0, "oggetto di Junkiddo: un'altra carta in mano costa 1 in meno")
	var energy := c.energy
	c.play_card(0)
	check(c.energy == energy, "la carta scontata non costa energia")

	# Una carta consumata non torna più nello scontro.
	c = new_combat("foot")
	play_only(c, "vandalismo")
	for i in 10:
		skip_turn(c)
	var seen := false
	for pile: Array in [c.hand, c.draw_pile, c.discard_pile]:
		for card: Dictionary in pile:
			seen = seen or card["id"] == "vandalismo"
	check(not seen and c.consumed_pile.size() == 1, "la carta consumata è fuori gioco fino a fine scontro")

	# Estasi conta le carte consumate.
	c = new_combat("foot")
	play_only(c, "iniezione")
	play_only(c, "iniezione")
	var hp: int = c.enemies[0]["hp"]
	play_only(c, "estasi")
	check(c.enemies[0]["hp"] == hp - (2 + 3 * 2), "Estasi: danni per ogni carta consumata")
	check(c.consumed_pile.size() == 2, "Estasi a piedi non si consuma")

	# In corsa si consumano altre carte.
	c = new_combat("rail")
	play_only(c, "estasi")
	check(c.speed == 3 and c.consumed_pile.size() == 1, "Estasi in corsa: si consuma e dà velocità")
	play_only(c, "iniezione")
	check(c.consumed_pile.size() == 1, "Iniezione in corsa non si consuma")

	# Senza Junkiddo nessuno sconto.
	c = new_combat("foot", "junking", "atsniffer42b")
	c.set_hand(["iniezione", "frenata"])
	c.play_card(0)
	check(c.card_cost(c.hand[0]) == 1, "lo sconto è dell'oggetto di Junkiddo")


func test_ats_object() -> void:
	var c := new_combat("rail", "junkiddo", "atsniffer42b")
	c.speed = 3
	play_only(c, "frenata")
	check(c.player_block == 3 * 2 + 3 * 2, "ATSniffer42b: perdere 3 velocità con una carta dà 6 scudo in più")
	# Vale anche per i colpi nemici.
	c = new_combat("rail", "junkiddo", "atsniffer42b")
	c.hand.clear()
	c.speed = 4
	c.end_turn()  # 8 danni: -2 velocità, poi lo scudo svanisce a inizio turno
	check(c.speed == 4 - 2 + 1, "il colpo nemico toglie velocità")
	# Lo scudo ottenuto dal colpo si vede se si perde velocità di nuovo nel turno.
	c = new_combat("rail", "junkiddo", "atsniffer42b")
	c.speed = 1
	check(c._lose_speed(5) == 1 and c.player_block == 2, "si ottiene scudo solo per la velocità persa davvero")
	# Con un altro mezzo niente scudo.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.speed = 3
	play_only(c, "inchiodata_emergenza")
	check(c.player_block == 3 * 4, "senza ATSniffer42b perdere velocità non dà scudo")


func test_turbo_object() -> void:
	var c := new_combat("rail", "junkiddo", "turbodiesel69")
	play_only(c, "sgasata_nera")
	check(c.speed == 1 + 1, "TurboDiesel69: una sua carta che fa danno dà 1 velocità in più")
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemies[0]["block"] = 50
	play_only(c, "sgasata_nera")
	check(c.speed == 1, "se lo scudo nemico ferma tutto, niente velocità")
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	play_only(c, "iniezione")
	check(c.speed == 1, "le carte del personaggio non attivano l'oggetto del mezzo")
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	play_only(c, "accelerata_appariscente")
	var hp: int = c.enemies[0]["hp"]
	play_only(c, "sgasata_nera")
	check(c.enemies[0]["hp"] == hp - (2 + 3 + 3), "Accelerata appariscente: +3 danni per questo turno")
	skip_turn(c)
	check(c.turn_damage == 0, "il bonus ai danni dura solo un turno")


func test_block_to_damage() -> void:
	var c := new_combat("rail")
	c.player_block = 10
	c.speed = 2
	var hp: int = c.enemies[0]["hp"]
	play_only(c, "carica_euforica")
	# -1 velocità dà 2 scudo (oggetto), poi tutto lo scudo diventa danno.
	check(c.enemies[0]["hp"] == hp - 12 and c.player_block == 0, "Carica euforica: tutto lo scudo diventa danno")
	c = new_combat("foot")
	c.player_block = 10
	hp = c.enemies[0]["hp"]
	play_only(c, "carica_euforica")
	check(c.enemies[0]["hp"] == hp - 5 and c.player_block == 0, "Paraurti rimovibile: metà dello scudo in danno")


## Un nemico lontano sull'altro binario, e la velocità che serve.
func at_speed(value: int, character: String = "junkiddo", vehicle: String = "turbodiesel69") -> Combat:
	var c := new_combat("rail", character, vehicle)
	c.enemies[0]["speed"] = 9
	c.speed = value
	return c


## Gli scarichi: bruciano velocità fino a un tetto, e valgono a punto.
func test_brake_cards() -> void:
	var c := at_speed(7)
	var hp: int = c.enemies[0]["hp"]
	check(play_only(c, "schianto_in_derapata"), "Schianto giocabile")
	check(c.enemies[0]["hp"] == hp - 20 and c.speed == 2 + Config.TURBO_SPEED_GAIN, "Schianto a 7: brucia 5, 20 danni")
	c = at_speed(3)
	hp = c.enemies[0]["hp"]
	play_only(c, "schianto_in_derapata")
	check(c.enemies[0]["hp"] == hp - 12, "Schianto a 3: brucia 3, 12 danni")
	check(not play_only(at_speed(0), "schianto_in_derapata"), "Schianto a 0: spenta")
	c = at_speed(5)
	c.strength = 2
	c.turn_damage = 3
	hp = c.enemies[0]["hp"]
	play_only(c, "schianto_in_derapata")
	check(c.enemies[0]["hp"] == hp - 25, "Forza e danni del turno si sommano una volta sola")
	c = at_speed(5)
	play_only(c, "inchiodata_emergenza")
	check(c.speed == 2 and c.player_block == 12, "Inchiodata a 5: brucia 3, 12 scudo")
	c = at_speed(5, "junkiddo", "atsniffer42b")
	play_only(c, "frenata")
	check(c.speed == 2 and c.player_block == 6 + 6, "Frenata a 5: 6 scudo più 6 dell'oggetto")
	c = at_speed(5, "junking")
	play_only(c, "manovra_esperta")
	check(c.speed == 2 and c.turbo == 4, "Manovra esperta a 5: Turbo pari alla velocità persa, più 1")
	c = at_speed(1, "junking")
	play_only(c, "manovra_esperta")
	check(c.speed == 0 and c.turbo == 2, "Manovra esperta a 1")
	c = at_speed(3, "junking")
	play_only(c, "fuorigiri")
	check(c.speed == 6 and c.guasto == 3, "Fuorigiri: +3 velocità e Guasto 3")
	c = at_speed(7)
	hp = c.enemies[0]["hp"]
	play_only(c, "sgasata_nera")
	check(c.enemies[0]["hp"] == hp - 10, "Sgasata a 7: accelera a 8, poi 2 + 8 danni")
	check(CardDB.is_targeted("schianto_in_derapata", "rail"), "Schianto si mira")
	for id: String in ["inchiodata_emergenza", "frenata", "manovra_esperta"]:
		check(not CardDB.is_targeted(id, "rail"), "non si mira: " + id)
	# Potenziate: gli scarichi valgono 1 in più per punto.
	c = at_speed(7)
	hp = c.enemies[0]["hp"]
	play_only(c, "schianto_in_derapata+")
	check(c.enemies[0]["hp"] == hp - 25, "Schianto+: 5 per punto")
	c = at_speed(5)
	play_only(c, "inchiodata_emergenza+")
	check(c.player_block == 15, "Inchiodata+: 5 per punto")
	c = at_speed(5, "junkiddo", "atsniffer42b")
	play_only(c, "frenata+")
	check(c.player_block == 9 + 6, "Frenata+: 3 per punto più l'oggetto")
	c = at_speed(5, "junking")
	play_only(c, "manovra_esperta+")
	check(c.turbo == 5, "Manovra esperta+: Turbo pari alla velocità persa, più 2")
	c = at_speed(3, "junking")
	play_only(c, "fuorigiri+")
	check(c.speed == 7 and c.guasto == 2, "Fuorigiri+: +4 velocità e Guasto 2")
	c = at_speed(6)
	hp = c.enemies[0]["hp"]
	play_only(c, "sgasata_nera+")
	check(c.enemies[0]["hp"] == hp - 13, "Sgasata+ a 6: +2 velocità, poi 5 + 8 danni")
	# Le regole scritte sulla carta.
	check(CardDB.face_lines("schianto_in_derapata", "rail") == (["Freni fino a 5", "4 danni per punto"] as Array[String]), "testo di Schianto")
	check(CardDB.face_lines("frenata", "rail") == (["Freni fino a 3", "2 scudo per punto"] as Array[String]), "testo di Frenata")
	check(CardDB.face_lines("sgasata_nera", "rail") == (["+1 velocità", "Danni 2 + vel."] as Array[String]), "testo di Sgasata")
	check(CardDB.face_lines("manovra_esperta", "rail") == (["Freni fino a 3", "Turbo: persa +1"] as Array[String]), "testo di Manovra esperta")


## Con un nemico attaccato dietro non si può frenare, o solo in parte.
func test_brake_blocked_from_behind() -> void:
	var c := at_speed(6)
	c.enemies[0]["lane"] = c.player_lane
	c.enemies[0]["speed"] = 5
	for id: String in ["schianto_in_derapata", "inchiodata_emergenza"]:
		check(not play_only(c, id), "attaccato dietro: la frenata è spenta (%s)" % id)
	c.enemies[0]["speed"] = 4
	var hp: int = c.enemies[0]["hp"]
	check(play_only(c, "schianto_in_derapata"), "con una casella libera si gioca")
	check(c.enemies[0]["hp"] == hp - 4, "e brucia solo quella: 4 danni")


## L'esempio del progetto, con uno scudo che assorbe tutto: così l'oggetto
## del mezzo non scatta.
func test_order_example() -> void:
	var c := at_speed(7)
	c.turn = 2  # curva, limite 4
	c.enemies[0]["block"] = 999
	c.set_hand(["sgasata_nera", "schianto_in_derapata"])
	c.play_card(0)
	c.play_card(0)
	check(c.enemies[0]["block"] == 999 - 30 and c.speed == 3, "Sgasata poi Schianto: 30 danni, si chiude a 3")
	check(c.overspeed_damage() == 0, "e non si paga il limite")
	c = at_speed(7)
	c.turn = 2
	c.enemies[0]["block"] = 999
	c.set_hand(["sgasata_nera", "schianto_in_derapata"])
	c.play_card(1)
	c.play_card(0)
	check(c.enemies[0]["block"] == 999 - 25 and c.speed == 3, "Schianto poi Sgasata: 25 danni")
	c = at_speed(7)
	c.turn = 2
	c.enemies[0]["block"] = 999
	play_only(c, "sgasata_nera")
	check(c.speed == 8 and c.overspeed_damage() == 12, "solo Sgasata: si chiude a 8 e si pagano 12 vita")


func live(c: Combat, id: String) -> Array[String]:
	c.set_hand([id])
	return c.live_lines(0)


## In mano le carte che dipendono dalla velocità dicono il numero del momento.
func test_live_lines() -> void:
	var c := at_speed(7)
	check(live(c, "sgasata_nera") == (["+1 velocità", "10 danni"] as Array[String]), "Sgasata a 7: 10 danni")
	check(live(c, "sgasata_nera+") == (["+2 velocità", "14 danni"] as Array[String]), "Sgasata+ a 7: 14 danni")
	check(live(c, "schianto_in_derapata") == (["Freni 5", "20 danni"] as Array[String]), "Schianto a 7: 20 danni")
	check(live(c, "inchiodata_emergenza") == (["Freni 3", "12 scudo"] as Array[String]), "Inchiodata a 7: 12 scudo")
	c.strength = 2
	c.turn_damage = 3
	check(live(c, "sgasata_nera") == (["+1 velocità", "15 danni"] as Array[String]), "contano Forza e danni del turno")
	check(live(c, "schianto_in_derapata") == (["Freni 5", "25 danni"] as Array[String]), "una volta sola anche per lo Schianto")
	c = at_speed(9)
	c.enemies[0]["speed"] = 5
	check(live(c, "sgasata_nera") == (["+1 velocità", "11 danni"] as Array[String]), "sull'ultima casella non si accelera: 11 danni")
	c = at_speed(3)
	check(live(c, "schianto_in_derapata") == (["Freni 3", "12 danni"] as Array[String]), "Schianto a 3: 12 danni")
	c = at_speed(7, "junkiddo", "atsniffer42b")
	check(live(c, "frenata") == (["Freni 3", "12 scudo"] as Array[String]), "Frenata comprende lo scudo dell'oggetto")
	c = at_speed(4, "junkiddo", "atsniffer42b")
	check(live(c, "slancio_in_curva") == (["4 scudo"] as Array[String]), "Slancio in curva a 4: 4 scudo")
	c = at_speed(5, "junking")
	check(live(c, "manovra_esperta") == (["Freni 3", "Turbo 4"] as Array[String]), "Manovra esperta a 5: Turbo 4")
	# Chi non dipende dalla velocità, o non può frenare, tiene la sua regola.
	check(live(c, "iniezione").is_empty(), "Iniezione non cambia con la velocità")
	check(live(at_speed(0), "schianto_in_derapata").is_empty(), "a velocità zero resta la regola")
	var foot := new_combat("foot")
	for id: String in CardDB.CARDS:
		check(live(foot, id).is_empty(), "a piedi resta la regola: " + id)


## Il numero scritto è quello che la carta fa, a ogni velocità.
func test_live_lines_are_true() -> void:
	for value in range(1, 10):
		for id: String in ["sgasata_nera", "schianto_in_derapata", "sgasata_nera+", "schianto_in_derapata+"]:
			var c := at_speed(value)
			c.enemies[0]["speed"] = 5
			c.enemies[0]["block"] = 999
			var said := int(live(c, id)[1])
			c.play_card(0)
			check(999 - int(c.enemies[0]["block"]) == said, "danni scritti e danni fatti: %s a %d" % [id, value])
		for id: String in ["frenata", "slancio_in_curva", "frenata+"]:
			var c := at_speed(value, "junkiddo", "atsniffer42b")
			c.enemies[0]["speed"] = 5
			var said := int(live(c, id)[-1])
			c.play_card(0)
			check(c.player_block == said, "scudo scritto e scudo preso: %s a %d" % [id, value])


func test_statuses() -> void:
	var c := new_combat("foot", "junkiddo", "turbodiesel69")
	play_only(c, "accelerata_appariscente")
	check(c.enemies[0]["fragile"] == 2, "Clacson: Fragile 2")
	var hp: int = c.enemies[0]["hp"]
	play_only(c, "sgasata_nera")
	check(c.enemies[0]["hp"] == hp - 6, "Fragile: 4 danni diventano 6")
	skip_turn(c)
	skip_turn(c)
	check(c.enemies[0]["fragile"] == 0, "Fragile cala a ogni turno")

	c = new_combat("foot", "junkiddo", "turbodiesel69")
	play_only(c, "schianto_in_derapata")
	check(c.strength == 2, "Idraulica d'eccellenza: Forza +2")
	hp = c.enemies[0]["hp"]
	play_only(c, "sgasata_nera")
	check(c.enemies[0]["hp"] == hp - 6, "Forza: +2 danni alle carte")

	c = new_combat("foot", "junking", "turbodiesel69")
	play_only(c, "sputafuoco")
	hp = c.enemies[0]["hp"]
	skip_turn(c)
	check(c.enemies[0]["hp"] == hp - 3 and c.enemies[0]["burn"] == 2, "Bruciatura: 3 danni a inizio turno nemico, poi cala di 1")

	# Fiacco: il nemico colpisce meno forte.
	c = new_combat("foot", "junkiddo", "atsniffer42b")
	var full: int = c.enemy_attack_damage(0, c.current_intent(0))
	play_only(c, "spinta_frenetica")
	check(c.enemies[0]["fiacco"] == 2, "Abbaglianti: Fiacco 2")
	check(c.enemy_attack_damage(0, c.current_intent(0)) == int(floorf(full * Config.FIACCO_MULTIPLIER)), "Fiacco: il nemico fa meno danno")
	skip_turn(c)
	skip_turn(c)
	check(c.enemies[0]["fiacco"] == 0, "Fiacco cala a ogni turno")


func test_enemy_speed() -> void:
	var c := new_combat("rail", "junkiddo", "turbodiesel69")
	check(c.enemies[0]["speed"] == 0, "anche il nemico parte da zero")
	skip_turn(c)
	check(c.enemies[0]["speed"] == 0, "al primo turno la velocità del nemico non sale")
	skip_turn(c)
	check(c.enemies[0]["speed"] == Config.SPEED_PER_TURN, "poi sale da sola a ogni turno")
	# Cala quando viene colpito: 1 ogni 5 punti di vita persi.
	c.enemies[0]["speed"] = 4
	c.enemies[0]["block"] = 0
	c.speed = 3
	play_only(c, "sgasata_nera")  # 2 + 4 danni
	check(c.enemies[0]["speed"] == 2, "6 danni tolgono 2 velocità al nemico")
	# La velocità rende più forti i suoi attacchi.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemies[0]["speed"] = 3
	check(c.enemy_attack_damage(0, c.current_intent(0)) == 8 + 3 * Config.ENEMY_DAMAGE_PER_SPEED, "la velocità del nemico si somma ai suoi attacchi")


## Un nemico in corsa a "enemy" caselle, al turno "turn_number", col giocatore
## fermo in fondo sull'altro binario.
func enemy_at(enemy: int, turn_number: int, drive: Array = []) -> Combat:
	var c := new_combat("rail", "junkiddo", "turbodiesel69")
	c.turn = turn_number
	c.enemies[0]["speed"] = enemy
	c.enemies[0]["drive"] = drive
	c.enemies[0]["drive_index"] = 0
	return c


## Da solo un nemico non supera il limite: frena prima dei tratti stretti.
func test_enemy_braking() -> void:
	# Turno 1: rettilineo, ma il prossimo tratto è la curva (limite 4).
	var c := enemy_at(6, 1)
	check(c.speed_cap() == 4, "il tetto è il più basso tra questo limite e il prossimo")
	var hp: int = c.enemies[0]["hp"]
	skip_turn(c)
	check(c.enemies[0]["speed"] == 4 and c.enemies[0]["hp"] == hp, "prima della curva frena da solo, senza danni")
	c = enemy_at(3, 1, [{"type": "speed", "amount": 2}])
	skip_turn(c)
	check(c.enemies[0]["speed"] == 4, "accelera, ma non oltre il tetto")
	# L'avanzamento automatico si ferma al tetto (turno 2: curva, poi libero).
	c = enemy_at(4, 2)
	skip_turn(c)
	check(c.enemies[0]["speed"] == 4 and c.enemies[0]["hp"] == int(c.enemies[0]["max_hp"]), "al limite tiene la velocità e non paga")
	c = enemy_at(2, 2)
	skip_turn(c)
	check(c.enemies[0]["speed"] == 3, "sotto il tetto avanza da solo di uno")
	# Il ragno che atterra oltre il tetto frena dopo l'atterraggio.
	c = enemy_at(3, 1, [{"type": "jump", "amount": 3}])
	c.enemies[0]["wide"] = true
	hp = c.enemies[0]["hp"]
	skip_turn(c)
	check(c.enemies[0]["speed"] == 4 and c.enemies[0]["hp"] == hp, "dopo il salto il ragno frena fino al tetto")


## Chi viene spinto oltre il limite paga all'inizio del suo turno.
func test_enemy_pays_when_pushed() -> void:
	var c := enemy_at(6, 2)  # curva, limite 4
	var hp: int = c.enemies[0]["hp"]
	check(c.enemy_overspeed_damage(0) == 2 * Config.OVERSPEED_DAMAGE_PER_POINT, "anteprima del danno al nemico")
	skip_turn(c)
	check(c.enemies[0]["hp"] == hp - 6 and c.enemies[0]["speed"] == 4, "paga 3 per punto e poi frena al limite")
	skip_turn(c)
	check(c.enemies[0]["hp"] == hp - 6, "e al turno dopo non paga più")
	c = enemy_at(7, 2, [{"type": "speed", "amount": -1}])
	hp = c.enemies[0]["hp"]
	skip_turn(c)
	check(c.enemies[0]["hp"] == hp - 9, "paga prima di frenare, anche se la sua mossa è una frenata")
	# Se muore pagando non attacca: se era l'ultimo, è vittoria.
	c = enemy_at(6, 2)
	c.enemies[0]["hp"] = 5
	var mine := c.player_hp
	c.hand.clear()
	c.end_turn()
	check(c.finished and c.victory and c.player_hp == mine, "chi muore pagando il limite non agisce: vittoria")
	# Con te attaccato dietro non può frenare, e al turno dopo paga ancora.
	c = enemy_at(6, 1)
	c.enemies[0]["lane"] = c.player_lane
	c.speed = 5
	hp = c.enemies[0]["hp"]
	skip_turn(c)
	check(c.enemies[0]["hp"] == hp - Config.COLLISION_DAMAGE, "sul rettilineo non paga, anche se non riesce a frenare")
	c = enemy_at(6, 2)
	c.enemies[0]["lane"] = c.player_lane
	c.speed = 5
	skip_turn(c)
	check(c.enemies[0]["hp"] == hp - 6 - Config.COLLISION_DAMAGE and int(c.enemies[0]["speed"]) == 7,
		"in curva paga, resta dov'è, e l'avanzata del giocatore lo spinge")


## Uno scontro che tiene nota di cosa fa davvero ogni nemico nel suo turno.
class Watched extends "res://scripts/combat.gd":
	var seen := {}

	func _enemy_turn(index: int) -> void:
		var from := int(enemies[index]["speed"])
		var paid := [0]
		_drive_done = ""
		var note := func(text: String) -> void:
			if "troppo veloce per il tratto" in text:
				paid[0] = int(text.get_slice("subisce ", 1))
		var rams := [0]
		var bump := func(_lost: int, kind: String, _speed_loss: int) -> void:
			rams[0] += 1 if kind == "ram" else 0
		logged.connect(note)
		player_hit.connect(bump)
		super(index)
		logged.disconnect(note)
		player_hit.disconnect(bump)
		seen[index] = {"steps": int(enemies[index]["speed"]) - from, "pay": paid[0], "drive": _drive_done, "hits": rams[0] > 0}

	var _drive_done := ""

	func _enemy_drives(index: int, drive: Dictionary) -> void:
		_drive_done = drive.get("type", "")
		super(index, drive)


## Quello che lo schermo annuncia è quello che i nemici fanno.
func test_enemy_preview() -> void:
	var moved := 0
	var paid := 0
	var hits := 0
	for id: String in Config.ENCOUNTERS["rail"]:
		for character: String in Roster.CHARACTERS:
			for vehicle: String in Roster.VEHICLES:
				var c := Watched.new()
				c.rng.seed = 5
				c.start(3, "rail", character, vehicle, -1, id)
				c.player_hp = 100000
				for e: Dictionary in c.enemies:
					e["hp"] = 100000
				for round_number in 12:
					# Ogni tanto qualcuno viene spinto oltre il limite.
					if round_number % 3 == 1:
						c._advance(c.rng.randi_range(0, c.enemies.size() - 1), 3)
					var plans := c.preview_enemies()
					c.seen.clear()
					c.hand.clear()
					c.end_turn()
					for i in c.enemies.size():
						var where := "%s, %s su %s, turno %d, nemico %d" % [id, character, vehicle, round_number + 1, i]
						check(plans[i]["steps"] == c.seen[i]["steps"], "mossa annunciata e mossa fatta: " + where)
						check(plans[i]["switch"] == (c.seen[i]["drive"] == "switch"), "cambio di binario annunciato e tentato: " + where)
						check(plans[i]["jump"] == (c.seen[i]["drive"] == "jump"), "salto annunciato e fatto: " + where)
						check(plans[i]["hits"] == c.seen[i]["hits"], "ti viene addosso, annunciato e fatto: " + where)
						hits += 1 if plans[i]["hits"] else 0
						check(plans[i]["pay"] == c.seen[i]["pay"], "danno annunciato e danno pagato: " + where)
						moved += absi(plans[i]["steps"])
						paid += plans[i]["pay"]
	check(moved > 0 and paid > 0 and hits > 0, "la prova ha visto nemici muoversi, pagare e venirti addosso")
	# Il cambio di binario si annuncia, anche se finirà in uno scontro.
	var s := enemy_at(4, 2, [{"type": "switch"}])
	check(s.preview_enemies()[0] == {"steps": 0, "switch": true, "jump": false, "hits": false, "pay": 0}, "si annuncia il cambio di binario")
	s.enemies[0]["wide"] = true
	check(not s.preview_enemies()[0]["switch"], "chi sta a cavallo dei binari non lo cambia")
	# Un salto non è una frenata: scavalca e schiaccia, quindi si annuncia.
	s = enemy_at(4, 2, [{"type": "jump", "amount": -3}])
	s.enemies[0]["wide"] = true
	s.speed = 1
	check(s.preview_enemies()[0]["jump"], "il salto del ragno si annuncia come salto")
	check(s.preview_enemies()[0]["hits"], "e si sa che ti cadrà addosso")
	s.speed = 2
	check(not s.preview_enemies()[0]["hits"], "se ti sposti, si sa che ti scavalca")
	# Atterra oltre il tetto e poi frena: conta dove atterra, non dove finisce.
	s = enemy_at(4, 1, [{"type": "jump", "amount": 3}])
	s.enemies[0]["wide"] = true
	s.speed = 7
	check(s.preview_enemies()[0]["hits"], "ti cade addosso anche se poi frena e torna indietro")
	s.turn = 2
	s.enemies[0]["speed"] = 6
	s.enemies[0]["hp"] = 5
	check(not s.preview_enemies()[0]["jump"], "ma non se muore prima di farlo")
	# Chi muore pagando non si sposta.
	s = enemy_at(6, 2, [{"type": "switch"}])
	s.enemies[0]["hp"] = 5
	check(s.preview_enemies()[0] == {"steps": 0, "switch": false, "jump": false, "hits": false, "pay": 6}, "chi muore pagando non si sposta")
	s.enemies[0]["burn"] = 5
	check(s.preview_enemies()[0]["pay"] == 0, "chi muore bruciato non arriva a pagare")
	# Anche se il giocatore sta per morire si vede la mossa di tutti.
	var g := Combat.new()
	g.rng.seed = 1
	g.start(0, "rail", "junkiddo", "atsniffer42b", -1, "predoni")
	var healthy := g.preview_enemies()
	g.player_hp = 1
	check(g.preview_enemies() == healthy, "la mossa annunciata non dipende dalla vita del giocatore")
	check(new_combat("foot").preview_enemies()[0] == {"steps": 0, "switch": false, "jump": false, "hits": false, "pay": 0}, "a piedi non si sposta nessuno")


## L'anteprima gioca su una copia: lo scontro vero non se ne accorge.
func test_preview_is_harmless() -> void:
	var c := Combat.new()
	c.rng.seed = 2
	c.start(5, "rail", "junking", "atsniffer42b", -1, "predoni")
	c.enemies[0]["burn"] = 3
	var state := func() -> String:
		return str([c.turn, c.speed, c.player_hp, c.player_block, c.guasto, c.energy, c.hand, c.draw_pile,
			c.discard_pile, c.summons, c.enemies, c.rng.state, c.finished])
	var before: String = state.call()
	var heard := [0]
	c.changed.connect(func() -> void: heard[0] += 1)
	c.logged.connect(func(_t: String) -> void: heard[0] += 1)
	c.enemy_hit.connect(func(_i: int, _a: int, _b: int) -> void: heard[0] += 1)
	c.enemy_acted.connect(func(_i: int, _d: Dictionary) -> void: heard[0] += 1)
	c.noted.connect(func(_t: String, _s: String, _i: int) -> void: heard[0] += 1)
	c.preview_enemies()
	check(state.call() == before, "l'anteprima non cambia lo scontro")
	check(heard[0] == 0, "e non fa partire suoni né scritte")


func test_lanes() -> void:
	var last := Config.TRACK_CELLS - 1
	var c := new_combat("rail", "junkiddo", "turbodiesel69")
	check(c.player_lane != c.enemies[0]["lane"], "si parte su binari diversi")
	# Strada libera: si avanza di una casella per punto.
	c.speed = 2
	c._advance(c.PLAYER, 2)
	check(c.speed == 4, "con la strada libera si avanza")
	# Sul bordo davanti: è l'altro a scivolare indietro.
	c.speed = last
	c.enemies[0]["speed"] = 3
	c._advance(c.PLAYER, 1)
	check(c.speed == last and c.enemies[0]["speed"] == 2, "sul bordo davanti accelerare fa arretrare l'altro")
	# L'altro è già in fondo: prende danno.
	c.enemies[0]["speed"] = 0
	var hp: int = c.enemies[0]["hp"]
	c._advance(c.PLAYER, 1)
	check(c.enemies[0]["hp"] == hp - Config.EDGE_DAMAGE and c.enemies[0]["speed"] == 0, "chi è in fondo e non può arretrare prende danno")
	# Vale anche al contrario.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemies[0]["speed"] = last
	c.speed = 0
	hp = c.player_hp
	c._advance(0, 1)
	check(c.player_hp == hp - Config.EDGE_DAMAGE, "il nemico sul bordo davanti semina il giocatore in fondo")
	# Stesso binario: chi sta dietro tampona, e avanzano entrambi.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemies[0]["lane"] = c.player_lane
	c.speed = 3
	c.enemies[0]["speed"] = 4
	hp = c.enemies[0]["hp"]
	c._advance(c.PLAYER, 1)
	check(c.enemies[0]["hp"] == hp - Config.COLLISION_DAMAGE, "lo scontro fa danno a chi viene colpito")
	check(c.speed == 4 and c.enemies[0]["speed"] == 5, "chi sta davanti viene spinto avanti e avanzano entrambi")
	# Tamponare chi è sul bordo davanti: lui non avanza, tu scivoli indietro.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemies[0]["lane"] = c.player_lane
	c.speed = last - 1
	c.enemies[0]["speed"] = last
	c._advance(c.PLAYER, 1)
	check(c.enemies[0]["speed"] == last and c.speed < last, "non si supera chi è sul bordo davanti")
	# Su binari diversi non ci si tocca.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.speed = 3
	c.enemies[0]["speed"] = 4
	hp = c.enemies[0]["hp"]
	c._advance(c.PLAYER, 2)
	check(c.speed == 5 and c.enemies[0]["hp"] == hp, "su binari diversi si sorpassa senza toccarsi")
	# Sullo stesso binario non si arretra oltre chi sta dietro.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemies[0]["lane"] = c.player_lane
	c.speed = 5
	c.enemies[0]["speed"] = 3
	check(c._lose_speed(4) == 1 and c.speed == 4, "non si arretra oltre chi sta dietro")
	# La velocità non supera mai l'ultima casella.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c._advance(c.PLAYER, 30)
	check(c.speed == last, "la velocità si ferma all'ultima casella")


func test_big_enemy() -> void:
	var last := Config.TRACK_CELLS - 1
	var c := Combat.new()
	c.start(0, "rail", "junkiddo", "turbodiesel69")
	check(c.enemies[0]["size"] == 2, "la trivella occupa due caselle")
	check(c.enemy_rear(0) == c.enemies[0]["speed"] - 1, "il muso è la velocità, la coda sta una casella dietro")
	check(c.enemy_covers(0, c.enemies[0]["speed"]) and c.enemy_covers(0, c.enemies[0]["speed"] - 1) and not c.enemy_covers(0, c.enemies[0]["speed"] - 2),
		"occupa il muso e la casella dietro")
	# Sullo stesso binario il giocatore tampona la coda, non il muso.
	c.enemies[0]["drive"] = []
	c.enemies[0]["lane"] = c.player_lane
	c.enemies[0]["speed"] = 5
	c.speed = 3
	var hp: int = c.enemies[0]["hp"]
	c._advance(c.PLAYER, 1)
	check(c.enemies[0]["hp"] == hp - c.player_impact, "scontrarsi con la coda fa danno")
	check(c.speed == 4 and c.enemies[0]["speed"] == 6, "il nemico grosso viene spinto avanti tutto intero")
	# In fondo ci arriva prima: la coda tocca il bordo quando il muso è a 1.
	c = Combat.new()
	c.start(0, "rail", "junkiddo", "turbodiesel69")
	c.enemies[0]["speed"] = 1
	c.speed = last
	hp = c.enemies[0]["hp"]
	c._advance(c.PLAYER, 1)
	check(c.enemies[0]["speed"] == 1 and c.enemies[0]["hp"] == hp - Config.EDGE_DAMAGE, "con la coda sul fondo non arretra più e prende danno")
	# E non arretra sotto la sua lunghezza.
	c._enemy_back(0, 5)
	check(c.enemies[0]["speed"] == 1, "il muso non scende sotto la casella 1")


func test_enemy_drive() -> void:
	# Ogni turno il nemico a bordo fa una mossa da pilota e poi l'azione vera.
	var c := Combat.new()
	c.start(0, "rail", "junkiddo", "turbodiesel69")
	check(not c.current_drive(0).is_empty(), "il nemico in corsa ha una mossa da pilota")
	check(c.current_intent(0)["type"] in ["attack", "block"], "e un'azione vera: attacco o difesa")
	c.enemies[0]["drive"] = [{"type": "speed", "amount": 2}, {"type": "switch"}, {"type": "speed", "amount": -1}]
	c.enemies[0]["drive_index"] = 0
	c.enemies[0]["speed"] = 3
	c.speed = 0
	var hp := c.player_hp
	c.hand.clear()
	c.enemies[0]["speed"] = 2
	c.end_turn()  # turno 1: accelera di 2 e attacca
	check(c.enemies[0]["speed"] == 4, "la mossa da pilota: accelera")
	check(c.player_hp < hp, "e nello stesso turno attacca")
	c.hand.clear()
	c.speed = 0
	c.player_block = 1000
	c.end_turn()  # turno 2: già al tetto della curva, cambia binario
	check(c.enemies[0]["lane"] == c.player_lane, "la mossa da pilota: cambia binario")
	c.hand.clear()
	c.speed = 0
	c.player_block = 1000
	var before: int = c.enemies[0]["speed"]
	c.end_turn()  # turno 3 (tetto 5): +1 da sola, poi frena di 1
	check(c.enemies[0]["speed"] == before, "la mossa da pilota: frena")
	# A piedi non c'è mezzo: solo l'azione vera.
	c = Combat.new()
	c.start(0, "foot", "junkiddo", "turbodiesel69")
	check(c.current_drive(0).is_empty() and c.enemies[0]["size"] == 1, "a piedi il nemico non guida e occupa un posto solo")


func test_collisions() -> void:
	var recoil := int(roundf(Config.COLLISION_DAMAGE * Config.COLLISION_RECOIL))
	# Il 20% dell'urto, all'intero più vicino, ma mai meno di 1 (DESIGN.md §6.4).
	for pair: Array in [[2, 1], [7, 1], [8, 2], [13, 3]]:
		var r := new_combat("rail", "junkiddo", "turbodiesel69")
		r.enemies[0]["lane"] = r.player_lane
		r.speed = 3
		r.enemies[0]["speed"] = 4
		r.player_impact = pair[0]
		var before := r.player_hp
		r._advance(r.PLAYER, 1)
		check(before - r.player_hp == pair[1], "urto %d, contraccolpo %d" % pair)
	# Da dietro: chi viene colpito subisce il danno pieno, chi colpisce il 20%.
	var c := new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemies[0]["lane"] = c.player_lane
	c.speed = 3
	c.enemies[0]["speed"] = 4
	var mine := c.player_hp
	var theirs: int = c.enemies[0]["hp"]
	c._advance(c.PLAYER, 1)
	check(c.enemies[0]["hp"] == theirs - Config.COLLISION_DAMAGE, "scontro: chi viene colpito subisce X")
	check(c.player_hp == mine - recoil, "scontro: chi colpisce subisce il 20% di X")
	# Lo scudo assorbe il contraccolpo.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemies[0]["lane"] = c.player_lane
	c.speed = 3
	c.enemies[0]["speed"] = 4
	c.player_block = 20
	mine = c.player_hp
	c._advance(c.PLAYER, 1)
	check(c.player_hp == mine and c.player_block == 20 - recoil, "lo scudo assorbe il contraccolpo")
	# Vale anche quando è il nemico a venirti addosso.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemies[0]["lane"] = c.player_lane
	c.speed = 4
	c.enemies[0]["speed"] = 3
	mine = c.player_hp
	theirs = c.enemies[0]["hp"]
	c._advance(0, 1)
	check(c.player_hp == mine - Config.COLLISION_DAMAGE and c.enemies[0]["hp"] == theirs - recoil, "il nemico che ti viene addosso paga anche lui")
	# Di fianco, pari taglia: lo scontro c'è, ma chi colpisce resta sul suo binario.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.speed = 4
	c.enemies[0]["speed"] = 4
	theirs = c.enemies[0]["hp"]
	var lane := c.player_lane
	c._switch(c.PLAYER, c.enemies[0]["lane"])
	check(c.enemies[0]["hp"] == theirs - Config.COLLISION_DAMAGE, "scontro di fianco: fa danno")
	check(c.player_lane == lane, "pari taglia: chi colpisce resta sul suo binario")
	# Casella libera: si cambia binario e basta.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.speed = 2
	c.enemies[0]["speed"] = 6
	theirs = c.enemies[0]["hp"]
	c._switch(c.PLAYER, c.enemies[0]["lane"])
	check(c.player_lane == c.enemies[0]["lane"] and c.enemies[0]["hp"] == theirs, "casella libera: si cambia binario senza scontro")
	# Il nemico più grosso ti sbatte contro il muro: danno e 1 velocità in meno.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemies[0]["size"] = 2
	c.speed = 5
	c.enemies[0]["speed"] = 5
	mine = c.player_hp
	c._switch(0, c.player_lane)
	check(c.player_hp == mine - Config.COLLISION_DAMAGE - Config.EDGE_DAMAGE, "spinto contro il muro: scontro più danno del muro")
	check(c.speed == 4, "e 1 velocità in meno")
	check(not (c.same_lane() and c.enemy_covers(0, c.speed)), "mai due nella stessa casella dopo lo scontro")
	# Le carte da pilota cambiano binario.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.speed = 3
	c.enemies[0]["speed"] = 7
	lane = c.player_lane
	check(play_only(c, "vandalismo"), "Vandalismo in corsa giocabile")
	check(c.speed == 2 and c.player_lane != lane, "Vandalismo in corsa: -1 velocità e cambio binario")


func test_vehicle_stats() -> void:
	for vehicle: String in Roster.VEHICLES:
		var c := Combat.new()
		c.start(0, "rail", "junkiddo", vehicle)
		check(c.player_impact == Roster.impact(vehicle) and c.player_size == Roster.size(vehicle), "il mezzo porta urto e stazza: " + vehicle)
		c.enemies[0]["drive"] = []
		c.enemies[0]["lane"] = c.player_lane
		c.speed = 3
		c.enemies[0]["speed"] = 5
		c.enemies[0]["block"] = 0
		var mine := c.player_hp
		var theirs: int = c.enemies[0]["hp"]
		c._advance(c.PLAYER, 1)
		var impact := Roster.impact(vehicle)
		check(c.enemies[0]["hp"] == theirs - impact, "lo scontro fa il danno dell'urto del mezzo: " + vehicle)
		check(c.player_hp == mine - int(roundf(impact * Config.COLLISION_RECOIL)), "e il contraccolpo è un quinto del suo urto: " + vehicle)
	check(Roster.impact("atsniffer42b") > Roster.impact("turbodiesel69"), "l'ATSniffer42b colpisce più forte del TurboDiesel69")
	# Il nemico colpisce col suo urto, non col tuo.
	var c := Combat.new()
	c.start(0, "rail", "junkiddo", "atsniffer42b")
	c.enemies[0]["lane"] = c.player_lane
	c.speed = 6
	c.enemies[0]["speed"] = 5
	var hp := c.player_hp
	c._advance(0, 1)
	check(c.player_hp == hp - c.enemies[0]["impact"], "il nemico colpisce col suo urto")
	# Stazza: un mezzo più grosso del nemico lo sposta di lato.
	c = new_combat("rail", "junkiddo", "atsniffer42b")
	# Il mezzo da due caselle (4 e 3) urta il nemico sulla 3: contro il muro
	# il nemico arretra di una casella, e lascia libero il posto.
	c.player_size = 2
	c.speed = 4
	c.enemies[0]["speed"] = 3
	var lane: int = c.enemies[0]["lane"]
	c._switch(c.PLAYER, lane)
	check(c.player_lane == lane, "più grosso: prende il posto dell'altro")


func test_upgraded_cards() -> void:
	for id: String in CardDB.CARDS:
		var up := CardDB.upgraded_id(id)
		check(CardDB.is_upgraded(up) and CardDB.base_id(up) == id, "nome della carta potenziata: " + id)
		check(CardDB.get_card(up)["owner"] == CardDB.get_card(id)["owner"], "la carta potenziata resta di chi era: " + id)
		var better := false
		for scenario: String in ["rail", "foot"]:
			check(CardDB.face_name(up, scenario) == CardDB.face_name(id, scenario) + "+", "la faccia potenziata si riconosce dal nome: " + id)
			check(CardDB.cost(up, scenario) <= CardDB.cost(id, scenario), "potenziare non alza il costo: " + id)
			if CardDB.cost(up, scenario) < CardDB.cost(id, scenario) or CardDB.face_lines(up, scenario) != CardDB.face_lines(id, scenario):
				better = true
		check(better, "potenziare cambia almeno una faccia: " + id)
	# La carta di partenza non viene toccata.
	check(CardDB.face("frenata", "rail")["effects"][0]["block_per"] == 2, "la carta normale resta com'era")
	check(CardDB.face("frenata+", "rail")["effects"][0]["block_per"] == 3, "Frenata+: più scudo per punto in corsa")
	check(CardDB.face("frenata+", "foot")["effects"][0]["amount"] == 5 + CardDB.UPGRADE_AMOUNT, "e più scudo a piedi")
	check(CardDB.face("fuorigiri+", "rail")["effects"][1]["amount"] == 2, "Fuorigiri+: meno Guasto")
	check(CardDB.face("frenata+", "rail")["effects"][0]["max"] == 3, "il tetto della frenata non cambia")
	check(CardDB.speed_needed("vandalismo+", "rail") == 1, "né la velocità fissa che una carta toglie")
	# Nello scontro si gioca come le altre.
	var c := new_combat("foot")
	check(play_only(c, "frenata+") and c.player_block == 5 + CardDB.UPGRADE_AMOUNT, "una carta potenziata si gioca e vale di più")


func test_run() -> void:
	var run := Run.new()
	run.start("junkiddo", "turbodiesel69")
	check(run.hp == 60 and run.max_hp() == 60 and run.deck.size() == 12, "la discesa parte con vita piena e 12 carte")
	# Infermeria.
	check(run.heal_amount() == 0, "a vita piena l'infermeria non dà niente")
	run.hp = 10
	check(run.heal() == 18 and run.hp == 28, "l'infermeria ridà il 30% della vita massima")
	run.hp = 55
	check(run.heal() == 5 and run.hp == 60, "senza superare il massimo")
	# Banco da lavoro.
	check(run.upgradable().size() == 8, "otto carte diverse da potenziare")
	check(run.upgrade_card("iniezione") == "iniezione+", "potenziare restituisce la carta nuova")
	check(run.deck.count("iniezione+") == 1 and run.deck.count("iniezione") == 1, "si potenzia una copia sola")
	check(run.deck.size() == 12, "il mazzo resta di 12 carte")
	check(run.upgrade_card("iniezione+") == "", "una carta potenziata non si potenzia di nuovo")
	# Rimessa.
	run.hp = 40
	run.upgrade_vehicle("hp")
	check(run.max_hp() == 68 and run.hp == 48, "Corazza: più vita massima, e arriva piena")
	run.upgrade_vehicle("speed")
	run.upgrade_vehicle("impact")
	check(run.start_speed() == 3 and run.impact() == Roster.impact(run.vehicle) + 2, "Avviamento e Sperone")
	# Deposito.
	run.add_relic(run.offered_relic())
	run.after_victory(30)
	check(run.hp == 33, "la reliquia di prova ridà vita dopo uno scontro vinto")
	run.after_victory(67)
	check(run.hp == 68, "senza superare il massimo")
	check(run.summary() != "", "la mappa mostra quello che hai raccolto")
	# Tutto questo arriva nello scontro.
	var c := Combat.new()
	c.run_deck = run.deck
	c.bonus_max_hp = run.bonus_max_hp
	c.bonus_impact = run.bonus_impact
	c.start(run.bonus_speed, "rail", run.character, run.vehicle, run.hp)
	check(c.player_max_hp == 68 and c.player_hp == 68, "lo scontro usa la vita della discesa")
	check(c.speed == 3 and c.player_impact == run.impact(), "e velocità di partenza e urto potenziati")
	var found := false
	for pile: Array in [c.hand, c.draw_pile]:
		for card: Dictionary in pile:
			if card["id"] == "iniezione+":
				found = true
	check(found and c.hand.size() + c.draw_pile.size() == 12, "e il mazzo con la carta potenziata")
	# La mappa offre i quattro luoghi.
	var seen := {}
	for seed_value in 40:
		var map := MapData.new()
		map.generate(seed_value)
		for node: Dictionary in map.nodes:
			seen[node["type"]] = true
	for type: String in ["rest", "forge", "relic", "garage"]:
		check(seen.has(type), "la mappa contiene il luogo: " + type)


func test_site_sets() -> void:
	for site: String in SiteSets.SITES:
		check(MapData.TYPES.has(site), "il luogo è un tipo di nodo della mappa: " + site)
		check(WorkshopData.USES.has(site) and WorkshopData.USES[site] == [site], "l'officina sa quale nodo usa il luogo: " + site)
		var data := SiteSets.default_set(site)
		check(data["base"] == site and (data["uso"] as Array).has(site), "la scena di partenza è del suo luogo: " + site)
		check((data["shots"] as Array).size() == 1 and data.has("actors") and data.has("light"), "ha inquadratura, attori e luce: " + site)
		var props: Array = data["props"]
		var chunks := SiteSets.chunk_types(site)
		check(props.size() == chunks.size() + 1, "tutti i pezzi del luogo più il binario del mezzo: " + site)
		for i in chunks.size():
			var type := str(chunks[i])
			check(SiteSets.is_chunk(type) and SiteSets.parse(type) == [site, i], "il pezzo si riconosce dal nome: " + type)
			check(props[i]["type"] == type, "i pezzi sono oggetti di scena: " + type)
			check(WorkshopData.vec(props[i]["pos"], Vector3.INF) == SiteSets.pivot(site, i), "ogni pezzo parte dal suo perno: " + type)
			check(SetProps.type_name(type) != type, "ogni pezzo ha un nome da mostrare: " + type)
		check(props[-1]["type"] == "binario", "il mezzo è parcheggiato su un binario: " + site)
		# Nell'officina si possono aggiungere i pezzi del luogo e gli oggetti di tutti.
		var order := SetProps.order_for(site)
		check(order.size() == chunks.size() + SetProps.ORDER.size() and order[0] == chunks[0], "elenco degli oggetti da aggiungere: " + site)
	check(SetProps.order_for("rail") == SetProps.ORDER, "negli scontri l'elenco è quello di sempre")
	check(SiteSets.parse("luogo_rest_99").is_empty() and SiteSets.parse("luogo_niente_0").is_empty(), "un pezzo che non esiste non rompe niente")
	check(SetProps.new_spec("luogo_forge_3", Vector3(1, 0, 2))["pos"][1] == 3.5, "un pezzo nuovo nasce alla sua altezza")
	check(not SiteSets.is_site("rail") and not SiteSets.is_site("foot"), "gli scontri non sono luoghi")


func test_turbo_and_guasto() -> void:
	var c := new_combat("rail", "junking", "turbodiesel69")
	c.speed = 4
	c.enemies[0]["speed"] = 9
	check(play_only(c, "manovra_esperta"), "Manovra esperta giocabile")
	check(c.speed == 1 and c.turbo == 4, "Manovra esperta: brucia 3 velocità e dà Turbo 4")
	skip_turn(c)
	check(c.speed == 1 + Config.SPEED_PER_TURN + 4 and c.turbo == 0, "Turbo: a inizio turno dà velocità e si azzera")
	# Guasto: il contrario.
	c = new_combat("rail", "junking", "turbodiesel69")
	c.enemies[0]["speed"] = 9
	c.speed = 3
	play_only(c, "fuorigiri")
	check(c.speed == 6 and c.guasto == 3, "Fuorigiri: +3 velocità e Guasto 3")
	skip_turn(c)
	check(c.speed == 6 + Config.SPEED_PER_TURN - 3 and c.guasto == 0, "Guasto: a inizio turno toglie velocità e si azzera")
	# Insieme si annullano.
	c = new_combat("rail", "junking", "turbodiesel69")
	c.enemies[0]["speed"] = 9
	c.speed = 3
	c.turbo = 2
	c.guasto = 2
	skip_turn(c)
	check(c.speed == 3 + Config.SPEED_PER_TURN, "Turbo e Guasto uguali si annullano")
	# Guasto a velocità zero: danno.
	c = new_combat("rail", "junking", "turbodiesel69")
	c.enemies[0]["speed"] = 9
	skip_turn(c)
	c.speed = 0
	c.guasto = 3
	var hp := c.player_hp
	c._apply_turbo()
	check(c.player_hp == hp - Config.EDGE_DAMAGE, "Guasto senza velocità da perdere: danno")
	# A piedi non c'è velocità: non fanno niente.
	c = new_combat("foot", "junking", "turbodiesel69")
	c.turbo = 3
	skip_turn(c)
	check(c.speed == 0, "a piedi il Turbo non fa niente")


func test_junking() -> void:
	# In corsa: col Turbo, bruciatura al nemico sullo stesso binario.
	var c := new_combat("rail", "junking", "turbodiesel69")
	c.enemies[0]["lane"] = c.player_lane
	c.speed = 1
	c.enemies[0]["speed"] = 8
	c.turbo = 2
	c.player_block = 1000
	c.hand.clear()
	c.end_turn()
	check(c.enemies[0]["burn"] == Config.JUNKING_BURN, "reliquia in corsa: il Turbo brucia il nemico sullo stesso binario")
	c = new_combat("rail", "junking", "turbodiesel69")
	c.speed = 1
	c.enemies[0]["speed"] = 8
	c.turbo = 2
	skip_turn(c)
	check(c.enemies[0]["burn"] == 0, "su binari diversi niente bruciatura")
	# Sputafuoco in corsa vuole il nemico sullo stesso binario.
	c = new_combat("rail", "junking", "turbodiesel69")
	c.speed = 1
	c.enemies[0]["speed"] = 8
	check(not play_only(c, "sputafuoco"), "Sputafuoco non si gioca se il nemico è su un altro binario")
	c.enemies[0]["lane"] = c.player_lane
	check(play_only(c, "sputafuoco") and c.enemies[0]["burn"] == 3, "Sputafuoco: bruciatura sullo stesso binario")
	# A piedi: dopo aver perso scudo per un danno, la bruciatura vale di più.
	c = new_combat("foot", "junking", "turbodiesel69")
	play_only(c, "sputafuoco")
	check(c.enemies[0]["burn"] == 3, "senza aver perso scudo la bruciatura è quella della carta")
	c = new_combat("foot", "junking", "turbodiesel69")
	c.hand.clear()
	c.player_block = 5
	c.end_turn()  # il colpo si mangia lo scudo
	check(c.burn_boost, "perdere scudo per un danno prepara la reliquia")
	c.enemies[0]["burn"] = 0
	play_only(c, "sputafuoco")
	check(c.enemies[0]["burn"] == 3 + Config.JUNKING_BURN and not c.burn_boost, "reliquia a piedi: la prossima bruciatura vale di più, una volta")
	# Lo scudo che svanisce da solo non conta.
	c = new_combat("foot", "junking", "turbodiesel69")
	c.player_block = 5
	c.burn_boost = false
	c._start_player_turn()
	check(not c.burn_boost and c.player_block == 0, "lo scudo che svanisce da solo non prepara la reliquia")
	# Paraurti di fortuna e Testacoda.
	c = new_combat("rail", "junking", "turbodiesel69")
	c.enemies[0]["speed"] = 9
	play_only(c, "paraurti_di_fortuna")
	check(c.speed == 1 and c.player_block == 3, "Paraurti di fortuna: +1 velocità e un piccolo scudo")
	var lane := c.player_lane
	play_only(c, "sorpasso_da_re")
	check(c.player_lane != lane and c.turbo == 1, "Sorpasso da re: cambio binario e Turbo 1")


func test_zero_speed() -> void:
	# Una frenata vuole almeno un punto da bruciare.
	var c := new_combat("rail", "junkiddo", "atsniffer42b")
	c.speed = 0
	check(not play_only(c, "frenata"), "a velocità zero una frenata non si attiva")
	c.speed = 1
	check(play_only(c, "frenata"), "con 1 si attiva")
	check(c.speed == 0 and c.player_block == 2 + 2, "e vale per quel punto solo")
	# Una carta che toglie una velocità fissa ne vuole abbastanza.
	c.speed = 0
	check(not play_only(c, "vandalismo"), "a velocità zero Vandalismo non si attiva")
	# A piedi la stessa carta non ha questo limite.
	c = new_combat("foot", "junkiddo", "atsniffer42b")
	check(play_only(c, "frenata"), "a piedi la faccia della carta non toglie velocità")
	# Un colpo nemico a velocità zero non fa danno in più.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.speed = 0
	c.enemies[0]["speed"] = 5
	var hp := c.player_hp
	c.hand.clear()
	c.end_turn()
	check(c.player_hp == hp - 8, "a velocità zero un colpo nemico fa solo il suo danno")


## Gioca molti scontri a caso con ogni coppia: nessuno deve bloccarsi o
## violare le regole base.
func test_random_playthroughs() -> void:
	var picker := RandomNumberGenerator.new()
	picker.seed = 99
	for character: String in Roster.CHARACTERS:
		for vehicle: String in Roster.VEHICLES:
			for scenario: String in ["rail", "foot"]:
				var wins := 0
				var total_turns := 0
				var games := 150
				for game in games:
					# Lo scontro vero: velocità di partenza, nemico grosso che guida.
					var c := Combat.new()
					c.rng.seed = game + 1
					c.start(0, scenario, character, vehicle)
					var guard := 0
					while not c.finished and guard < 3000:
						guard += 1
						var playable: Array[int] = []
						for i in c.hand.size():
							if c.can_play(i):
								playable.append(i)
						if not playable.is_empty():
							c.play_card(playable[picker.randi_range(0, playable.size() - 1)])
						elif c.can_activate_summon(0):
							c.activate_summon(0)
						else:
							c.end_turn()
						check(c.speed >= 0 and c.enemies[0]["speed"] >= 0 and c.energy >= 0 and c.player_block >= 0, "valori mai negativi")
						check(c.speed < Config.TRACK_CELLS and c.enemies[0]["speed"] < Config.TRACK_CELLS, "nessuno esce dalle caselle")
						check(not (c.same_lane() and c.enemy_covers(0, c.speed)) or c.finished, "mai due nella stessa casella")
						check(c.enemy_rear(0) >= 0 or not c.use_speed, "la coda del nemico non esce dal fondo")
						check(c.summons.size() <= Config.MAX_SUMMONS, "mai più evocazioni del massimo")
						check(c.finished or count_cards(c) == 12, "nessuna carta persa o duplicata")
					check(c.finished, "lo scontro finisce")
					check(c.victory == c.alive_enemies().is_empty(), "vittoria solo se i nemici sono tutti a zero")
					wins += 1 if c.victory else 0
					total_turns += c.turn
				print("%-9s + %-13s %-4s  %3d su %d vinte, %.1f turni in media" % [
					character, vehicle, scenario, wins, games, float(total_turns) / games])


## Gli scontri: ognuno parte coi suoi nemici, al loro posto, senza sovrapporsi.
func test_encounters() -> void:
	for scenario: String in ["rail", "foot"]:
		for id: String in Config.ENCOUNTERS[scenario]:
			for vehicle: String in Roster.VEHICLES:
				for bonus in [0, 3, 9]:
					var c := Combat.new()
					c.rng.seed = 3
					c.start(bonus, scenario, "junkiddo", vehicle, -1, id)
					var plan: Array = Config.ENCOUNTERS[scenario][id]["enemies"]
					check(c.enemies.size() == plan.size(), "%s: tanti nemici quanti previsti" % id)
					check(c.encounter == id and c.encounter_name != "", "%s: lo scontro ha un nome" % id)
					if scenario == "rail":
						for u in c._units():
							check(c._overlapping(u, c._lane(u)).is_empty(), "%s: nessuno parte sopra un altro (bonus %d)" % [id, bonus])
							check(c._rear(u) >= 0 and c._cell(u) < Config.TRACK_CELLS, "%s: tutti dentro le caselle" % id)
	# Un nome sconosciuto ripiega sullo scontro di partenza.
	var d := Combat.new()
	d.start(0, "foot", "junkiddo", "atsniffer42b", -1, "nessuno")
	check(d.encounter == Config.DEFAULT_ENCOUNTER["foot"], "scontro sconosciuto: quello di partenza")
	# Ogni nodo della mappa ha sempre lo stesso scontro, del suo tipo.
	for node in 30:
		var id := Config.pick_encounter("rail", node)
		check(id == Config.pick_encounter("rail", node), "lo stesso nodo dà lo stesso scontro")
		check((Config.ENCOUNTERS["rail"] as Dictionary).has(id), "lo scontro è del tipo del nodo")
	var seen := {}
	for node in 60:
		seen[Config.pick_encounter("foot", node)] = true
	check(seen.size() == (Config.ENCOUNTERS["foot"] as Dictionary).size() - 1, "sulla mappa compaiono tutti gli scontri tranne il fondo")
	check(not seen.has(Config.BOSS_ENCOUNTER), "il fondo dello strato non esce nei nodi normali")
	# Il fondo dello strato è un nemico suo, sulla riga dei boss di DESIGN.md §6.4.
	var boss := Combat.new()
	boss.start(0, "foot", "junkiddo", "atsniffer42b", -1, Config.BOSS_ENCOUNTER)
	var normal := Combat.new()
	normal.start(0, "foot", "junkiddo", "atsniffer42b", -1, Config.DEFAULT_ENCOUNTER["foot"])
	check(boss.encounter == Config.BOSS_ENCOUNTER and boss.enemies[0]["name"] != normal.enemies[0]["name"], "il fondo non è una creatura normale")
	check(boss.enemies[0]["hp"] == 125, "il fondo ha 125 vita")
	var first := boss.enemy_attack_damage(0, {"type": "attack", "amount": 10})
	boss.player_hp = 1000
	for turn in (boss.enemies[0]["intents"] as Array).size():
		boss.hand.clear()
		boss.end_turn()
	check(boss.enemy_attack_damage(0, {"type": "attack", "amount": 10}) == first + 3, "a ogni giro il fondo colpisce più forte")
	# Nei gruppi ognuno parte da un punto diverso delle sue intenzioni.
	var g := Combat.new()
	g.start(0, "foot", "junkiddo", "atsniffer42b", -1, "larve")
	check(g.current_intent(0) != g.current_intent(1) or g.current_intent(1) != g.current_intent(2),
		"in un gruppo non fanno tutti la stessa cosa")


## Bersagli: le carte che colpiscono uno solo lo scelgono, quelle "a tutti"
## valgono per tutti.
func test_targets() -> void:
	var c := Combat.new()
	c.rng.seed = 1
	c.start(0, "foot", "junkiddo", "atsniffer42b", -1, "larve")
	c.energy = 10
	c.set_hand(["rifiuto_affidabile"])
	check(c.needs_target(0), "con più nemici un colpo singolo vuole un bersaglio")
	var hp0: int = c.enemies[0]["hp"]
	var hp2: int = c.enemies[2]["hp"]
	c.play_card(0, 2)
	check(c.enemies[2]["hp"] == hp2 - 5 and c.enemies[0]["hp"] == hp0, "colpisce solo il bersaglio scelto")
	# Fragile e Fiacco valgono per tutti: non chiedono un bersaglio.
	c.set_hand(["spinta_frenetica"])
	check(not c.needs_target(0), "Abbaglianti non chiede un bersaglio")
	c.play_card(0)
	for i in 3:
		check(c.enemies[i]["fiacco"] == 2, "Fiacco a tutti i nemici")
	# Un bersaglio morto non si sceglie: la carta va su un altro.
	c.enemies[1]["hp"] = 0
	c.enemies[1]["dead"] = true
	check(not c.can_target(0, 1), "un nemico a terra non è un bersaglio")
	c.set_hand(["rifiuto_affidabile"])
	var hp_before: int = c.enemies[0]["hp"]
	c.play_card(0, 1)
	check(c.enemies[0]["hp"] == hp_before - 5, "bersaglio non valido: va sul primo in piedi")
	# Con un nemico solo rimasto non c'è niente da scegliere.
	c.enemies[2]["hp"] = 0
	c.enemies[2]["dead"] = true
	c.set_hand(["rifiuto_affidabile"])
	check(not c.needs_target(0), "un nemico solo: nessuna scelta")
	# Si vince solo quando sono a terra tutti.
	c.enemies[0]["hp"] = 3
	c.set_hand(["rifiuto_affidabile"])
	c.play_card(0)
	check(c.finished and c.victory, "l'ultimo a terra: vittoria")
	# Lo stesso binario: Sputafuoco sceglie solo chi ti corre accanto.
	var r := Combat.new()
	r.rng.seed = 1
	r.start(0, "rail", "junking", "atsniffer42b", -1, "predoni")
	r.energy = 10
	r.set_hand(["sputafuoco"])
	for i in 3:
		check(r.can_target(0, i) == (r.enemies[i]["lane"] == r.player_lane), "Sputafuoco: solo sul tuo binario")
	var mine := -1
	for i in 3:
		if r.enemies[i]["lane"] == r.player_lane:
			mine = i
	r.play_card(0, mine)
	check(r.enemies[mine]["burn"] == 3, "brucia chi ti sta accanto")


## Sui binari i nemici di un gruppo stanno alle stesse regole tra loro.
func test_group_rails() -> void:
	var c := Combat.new()
	c.rng.seed = 1
	c.start(0, "rail", "junkiddo", "atsniffer42b", -1, "predoni")
	for e: Dictionary in c.enemies:
		e["drive"] = []
	# Due nemici in fila sullo stesso binario: quello dietro tampona l'altro.
	c.player_lane = 0
	c.speed = 0
	c.enemies[0]["lane"] = 1
	c.enemies[0]["speed"] = 3
	c.enemies[1]["lane"] = 1
	c.enemies[1]["speed"] = 4
	c.enemies[2]["lane"] = 0
	c.enemies[2]["speed"] = 8
	var front: int = c.enemies[1]["hp"]
	var back: int = c.enemies[0]["hp"]
	var impact: int = c.enemies[0]["impact"]
	c._advance(0, 1)
	check(c.enemies[1]["hp"] == front - impact, "un nemico che tampona un altro gli fa il suo urto")
	check(c.enemies[0]["hp"] == back - int(roundf(impact * Config.COLLISION_RECOIL)), "e prende il contraccolpo")
	check(c.enemies[0]["speed"] == 4 and c.enemies[1]["speed"] == 5, "e lo spinge avanti")
	# Tamponare il primo di una fila spinge tutta la fila.
	c.enemies[0]["speed"] = 3
	c.enemies[1]["speed"] = 4
	c.enemies[0]["hp"] = 16
	c.enemies[1]["hp"] = 16
	c.player_lane = 1
	c.speed = 2
	c._advance(c.PLAYER, 1)
	check(c.speed == 3 and c.enemies[0]["speed"] == 4 and c.enemies[1]["speed"] == 5, "la spinta passa lungo la fila")
	# Chi accelera dal bordo davanti fa arretrare tutti gli altri.
	c = Combat.new()
	c.rng.seed = 1
	c.start(0, "rail", "junkiddo", "turbodiesel69", -1, "predoni")
	c.player_lane = 0
	c.speed = Config.TRACK_CELLS - 1
	c.enemies[0]["lane"] = 1
	c.enemies[0]["speed"] = 5
	c.enemies[1]["lane"] = 1
	c.enemies[1]["speed"] = 2
	c.enemies[2]["lane"] = 0
	c.enemies[2]["speed"] = 0
	var last_hp: int = c.enemies[2]["hp"]
	c._advance(c.PLAYER, 1)
	check(c.enemies[0]["speed"] == 4 and c.enemies[1]["speed"] == 1, "dal bordo: arretrano tutti i nemici")
	check(c.enemies[2]["hp"] == last_hp - Config.EDGE_DAMAGE, "chi è già in fondo prende danno")
	# Un nemico che arriva al bordo fa arretrare anche gli altri nemici.
	c.speed = 3
	c.enemies[0]["speed"] = Config.TRACK_CELLS - 1
	c.enemies[1]["speed"] = 2
	c._advance(0, 1)
	check(c.speed == 2 and c.enemies[1]["speed"] == 1, "il bordo vale per tutti, anche per i nemici")
	# Cambiando binario un nemico urta anche un altro nemico.
	c = Combat.new()
	c.rng.seed = 1
	c.start(0, "rail", "junkiddo", "atsniffer42b", -1, "predoni")
	c.player_lane = 0
	c.speed = 0
	c.enemies[0]["lane"] = 1
	c.enemies[0]["speed"] = 5
	c.enemies[1]["lane"] = 0
	c.enemies[1]["speed"] = 5
	c.enemies[2]["lane"] = 0
	c.enemies[2]["speed"] = 8
	var side_hp: int = c.enemies[1]["hp"]
	c._switch(0, 0)
	check(c.enemies[1]["hp"] < side_hp, "scontro di fianco tra nemici")
	check(c.enemies[0]["lane"] == 1, "pari stazza: resta sul suo binario")
	# Un nemico a terra lascia libero il binario.
	c.enemies[2]["hp"] = 0
	c.enemies[2]["dead"] = true
	c.speed = 7
	c._advance(c.PLAYER, 1)
	check(c.speed == 8, "un nemico a terra non occupa più la sua casella")


## Le intenzioni nuove: Forza a sé o al gruppo, Guasto al giocatore.
func test_enemy_intents() -> void:
	var c := Combat.new()
	c.rng.seed = 1
	c.start(0, "foot", "junkiddo", "atsniffer42b", -1, "custode")
	c.enemies[0]["intent_index"] = 1  # si dà Forza
	c.hand.clear()
	c.end_turn()
	check(c.enemies[0]["strength"] == 2, "il custode si dà Forza")
	check(c.enemy_attack_damage(0, {"type": "attack", "amount": 11}) == 13, "la Forza si somma ai suoi colpi")
	var g := Combat.new()
	g.rng.seed = 1
	g.start(0, "foot", "junkiddo", "atsniffer42b", -1, "larve")
	for e: Dictionary in g.enemies:
		e["intent_index"] = 2  # Forza a tutto il gruppo
	g.hand.clear()
	g.end_turn()
	check(g.enemies[0]["strength"] == 3 and g.enemies[2]["strength"] == 3, "Forza a tutto il gruppo, da ognuno")
	var r := Combat.new()
	r.rng.seed = 1
	r.start(0, "rail", "junkiddo", "atsniffer42b", -1, "esattore")
	r.enemies[0]["intent_index"] = 2  # Pignoramento: Guasto
	r.enemies[0]["drive"] = []
	r.hand.clear()
	r.speed = 5
	r.end_turn()
	check(r.guasto == 0 and r.speed < 5 + Config.SPEED_PER_TURN, "il Guasto dell'esattore toglie velocità al turno dopo")


## Come test_random_playthroughs, su tutti gli scontri e scegliendo bersagli a caso.
func test_random_encounters() -> void:
	var picker := RandomNumberGenerator.new()
	picker.seed = 7
	for scenario: String in ["rail", "foot"]:
		for id: String in Config.ENCOUNTERS[scenario]:
			var wins := 0
			var games := 120
			for game in games:
				var c := Combat.new()
				c.rng.seed = game + 1
				c.start(0, scenario, ["junkiddo", "junking"][game % 2], ["atsniffer42b", "turbodiesel69"][(game / 2) % 2], -1, id)
				var guard := 0
				while not c.finished and guard < 3000:
					guard += 1
					var playable: Array[int] = []
					for i in c.hand.size():
						if c.can_play(i):
							playable.append(i)
					if not playable.is_empty():
						var card: int = playable[picker.randi_range(0, playable.size() - 1)]
						var targets: Array[int] = []
						for i in c.enemies.size():
							if c.can_target(card, i):
								targets.append(i)
						c.play_card(card, targets[picker.randi_range(0, targets.size() - 1)] if not targets.is_empty() else -1)
					else:
						c.end_turn()
					if c.use_speed:
						for u in c._units():
							check(c._overlapping(u, c._lane(u)).is_empty() or c.finished, "%s: mai due nella stessa casella" % id)
							check((c._rear(u) >= 0 and c._cell(u) < Config.TRACK_CELLS) or c.finished, "%s: tutti dentro le caselle" % id)
					for e: Dictionary in c.enemies:
						check(int(e["hp"]) >= 0 and int(e["block"]) >= 0, "%s: valori mai negativi" % id)
						check(not bool(e["dead"]) or int(e["hp"]) == 0, "%s: chi è a terra ha vita zero" % id)
					check(c.finished or count_cards(c) == 12, "%s: nessuna carta persa o duplicata" % id)
				check(c.finished, "%s: lo scontro finisce" % id)
				check(c.victory == c.alive_enemies().is_empty(), "%s: vittoria solo coi nemici tutti a terra" % id)
				wins += 1 if c.victory else 0
			print("scontro %-4s %-9s %3d su %d vinte" % [scenario, id, wins, games])


## Un ragno nuovo, senza mosse da pilota, e il giocatore fermo dove serve.
func wide_combat(player_cell: int, player_lane: int, spider_cell: int) -> Combat:
	var c := Combat.new()
	c.rng.seed = 1
	c.start(0, "rail", "junkiddo", "turbodiesel69", -1, "ragno")
	c.enemies[0]["drive"] = []
	c.speed = player_cell
	c.player_lane = player_lane
	c.enemies[0]["speed"] = spider_cell
	c.player_impact = Config.COLLISION_DAMAGE
	return c


## Il ragno a muro sta a cavallo dei due binari: lo si ha davanti su tutti.
func test_wide_enemy() -> void:
	var c := wide_combat(5, 0, 6)
	check(c.is_wide(0), "il ragno sta a cavallo dei binari")
	for lane in Config.LANES:
		c.player_lane = lane
		check(c.same_lane_as(0), "il ragno è sul tuo binario, qualunque sia (%d)" % lane)
		check(c._occupant(lane, 6, c.PLAYER) == 0, "occupa la sua casella su ogni binario (%d)" % lane)
	# Cambiare binario non serve a superarlo: lo tamponi lo stesso.
	c.player_lane = 0
	c._switch(c.PLAYER, 1)
	check(c.player_lane == 1, "accanto al ragno si cambia binario senza scontri")
	var hp: int = c.enemies[0]["hp"]
	c._advance(c.PLAYER, 1)
	check(c.enemies[0]["hp"] == hp - c.player_impact, "accelerando sull'altro binario lo tamponi lo stesso")
	check(c.speed == 6 and c.enemies[0]["speed"] == 7, "e lo spingi avanti")
	# Il ragno non cambia binario.
	var lane_before: int = c.enemies[0]["lane"]
	c._enemy_drives(0, {"type": "switch"})
	check(c.enemies[0]["lane"] == lane_before, "il ragno non cambia binario")
	# Quando avanza urta chi ha davanti, su qualunque binario sia.
	c = wide_combat(7, 1, 6)
	var mine := c.player_hp
	c._advance(0, 1)
	check(c.player_hp == mine - int(c.enemies[0]["impact"]), "il ragno che avanza ti urta anche sull'altro binario")
	# Non si arretra oltre il ragno che sta dietro.
	c = wide_combat(6, 1, 5)
	check(c._lose_speed(3) == 0 and c.speed == 6, "col ragno subito dietro non si arretra")
	# Due nemici su binari diversi davanti al ragno: li urta tutti e due.
	var g := Combat.new()
	g.rng.seed = 1
	g.start(0, "rail", "junkiddo", "atsniffer42b", -1, "sfere")
	g.enemies[0]["wide"] = true
	g.enemies[0]["speed"] = 3
	g.enemies[1]["lane"] = 0
	g.enemies[1]["speed"] = 4
	g.speed = 4
	g.player_lane = 1
	var other: int = g.enemies[1]["hp"]
	var player_hp := g.player_hp
	g._advance(0, 1)
	check(g.enemies[1]["hp"] < other and g.player_hp < player_hp, "chi è a cavallo dei binari urta tutti quelli che ha davanti")
	check(g.speed == 5 and g.enemies[1]["speed"] == 5 and g.enemies[0]["speed"] == 4, "e li spinge avanti tutti")
	# Al via non parte mai sopra qualcuno.
	for vehicle: String in Roster.VEHICLES:
		for bonus in 10:
			var d := Combat.new()
			d.start(bonus, "rail", "junking", vehicle, -1, "ragno")
			check(d._collisions(0).is_empty(), "il ragno parte in una casella libera (bonus %d)" % bonus)


## Il salto del ragno: scavalca chi c'è in mezzo, schiaccia chi trova dove atterra.
func test_jump() -> void:
	# Scavalca: tu in mezzo, nessun danno.
	var c := wide_combat(4, 0, 3)
	var hp := c.player_hp
	var jumps := []
	c.enemy_jumped.connect(func(i: int, a: int, b: int) -> void: jumps.append([i, a, b]))
	c._jump(0, 3)
	check(c.enemies[0]["speed"] == 6 and c.player_hp == hp and c.speed == 4, "il salto scavalca chi sta in mezzo")
	check(jumps == [[0, 3, 6]], "il salto si annuncia, da dove a dove")
	# Schiaccia: tu dove atterra, prendi il suo urto e arretri.
	c = wide_combat(6, 1, 3)
	hp = c.player_hp
	var impact: int = c.enemies[0]["impact"]
	c._jump(0, 3)
	check(c.player_hp == hp - impact, "chi sta dove atterra prende il suo urto")
	check(c.speed == 5 and c.enemies[0]["speed"] == 6, "e arretra di una casella, il ragno atterra al suo posto")
	# Lo scudo assorbe.
	c = wide_combat(6, 0, 3)
	c.player_block = 20
	hp = c.player_hp
	c._jump(0, 3)
	check(c.player_hp == hp and c.player_block == 20 - impact, "lo scudo assorbe lo schiacciamento")
	# All'indietro, su chi è già in fondo: urto più il danno del fondo, e il
	# ragno atterra nella prima casella libera.
	c = wide_combat(0, 0, 3)
	hp = c.player_hp
	c._jump(0, -3)
	check(c.player_hp == hp - impact - Config.EDGE_DAMAGE, "schiacciato in fondo: urto e danno del fondo")
	check(c.speed == 0 and c.enemies[0]["speed"] == 1, "il ragno atterra nella prima casella libera")
	# Non esce dalle caselle.
	c = wide_combat(0, 0, 8)
	c._jump(0, 3)
	check(c.enemies[0]["speed"] == Config.TRACK_CELLS - 1, "il salto si ferma all'ultima casella")
	# Schiaccia anche un altro nemico.
	var g := Combat.new()
	g.rng.seed = 1
	g.start(0, "rail", "junkiddo", "atsniffer42b", -1, "sfere")
	g.enemies[0]["wide"] = true
	g.enemies[0]["speed"] = 2
	g.enemies[1]["lane"] = 1
	g.enemies[1]["speed"] = 5
	g.speed = 0
	g.player_lane = 0
	var sphere: int = g.enemies[1]["hp"]
	g._jump(0, 3)
	check(g.enemies[1]["hp"] == sphere - int(g.enemies[0]["impact"]), "il salto schiaccia anche un altro nemico")
	check(g._collisions(0).is_empty() and g.enemies[0]["speed"] == 5, "e poi nessuno sta nella stessa casella")
