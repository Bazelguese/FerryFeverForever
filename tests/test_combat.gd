extends SceneTree
## Prove delle regole dello scontro, senza grafica.
## Uso:  godot --headless --path . --script res://tests/test_combat.gd

const Combat := preload("res://scripts/combat.gd")
const Config := preload("res://scripts/config.gd")
const CardDB := preload("res://scripts/card_db.gd")
const Roster := preload("res://scripts/roster.gd")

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
	test_statuses()
	test_creatures_on_foot()
	test_pieces_on_rail()
	test_junking_objects()
	test_enemy_speed()
	test_lanes()
	test_big_enemy()
	test_enemy_drive()
	test_random_playthroughs()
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
	combat.enemy_speed = 0
	# E con un nemico semplice: una casella, nessuna mossa da pilota. Il
	# nemico grosso che guida ha le sue prove (test_big_enemy, test_enemy_drive).
	combat.enemy_size = 1
	combat.enemy_drive = []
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
	check(CardDB.CARDS.size() == 16, "16 carte diverse")
	for id: String in CardDB.CARDS:
		var card := CardDB.get_card(id)
		check(Roster.CHARACTERS.has(card["owner"]) or Roster.VEHICLES.has(card["owner"]), "proprietario noto: " + id)
		for scenario: String in ["rail", "foot"]:
			check(card.has(scenario) and str(card[scenario]["name"]) != "", "faccia con nome: %s %s" % [id, scenario])
			check(CardDB.cost(id, scenario) >= 0, "costo valido: %s %s" % [id, scenario])
		check(CardDB.describe(id) != "", "la carta ha un testo: " + id)
		check(CardDB.is_summon(id, "rail") == CardDB.is_summon(id, "foot"), "un'evocazione lo è su entrambe le facce: " + id)
		check(CardDB.is_summon(id, "rail") == (card["owner"] == "junking"), "le evocazioni sono di Junking: " + id)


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
	check(c.enemy_speed == int(Config.ENEMIES["rail"]["speed"]), "anche il nemico parte dalla sua velocità")
	c = Combat.new()
	c.start(0, "rail", "junkiddo", "turbodiesel69")
	check(c.speed == 2, "il TurboDiesel69 parte da velocità 2")
	c = Combat.new()
	c.start(2, "rail", "junkiddo", "turbodiesel69")
	check(c.speed == 4, "il bonus di un evento si somma alla partenza")
	c = Combat.new()
	c.start(0, "foot", "junkiddo", "atsniffer42b")
	check(c.speed == 0 and c.enemy_speed == 0, "a piedi non c'è velocità di partenza")
	check(not (c.same_lane() and c.speed == c.enemy_speed), "non si parte nella stessa casella")


func test_two_faces() -> void:
	# La stessa carta fa cose diverse in corsa e a piedi.
	var rail := new_combat("rail")
	rail.speed = 3
	check(play_only(rail, "frenata"), "Frenata giocabile in corsa")
	check(rail.speed == 1, "Frenata toglie 2 velocità")
	var foot := new_combat("foot")
	check(play_only(foot, "frenata"), "Portellone corazzato giocabile a piedi")
	check(foot.player_block == 6, "Portellone corazzato dà 6 scudo")
	check(CardDB.face_name("frenata", "rail") == "Frenata" and CardDB.face_name("frenata", "foot") == "Portellone corazzato",
		"le due facce hanno nomi diversi")
	# Una faccia può avere un costo suo.
	check(CardDB.cost("slancio_in_curva", "rail") == 0 and CardDB.cost("slancio_in_curva", "foot") == 1, "costo per faccia")


func test_speed_cards() -> void:
	var c := new_combat("rail", "junkiddo", "turbodiesel69")
	var hp := c.enemy_hp
	check(play_only(c, "iniezione"), "Iniezione giocabile")
	check(c.speed == 1 and c.enemy_hp == hp - 3, "Iniezione: +1 velocità e 3 danni")
	c = new_combat()
	c.speed = 4
	check(play_only(c, "slancio_in_curva"), "Slancio in curva giocabile")
	check(c.speed == 4 and c.player_block == 4, "Slancio in curva: scudo pari alla velocità, senza consumarla")
	c = new_combat()
	c.energy = 0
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
		c.enemy_speed = 0
		c.end_turn()
		check(c.hand.size() == Config.CARDS_PER_TURN, "mano piena dopo il rimescolamento")
		check(count_cards(c) == 12, "nessuna carta persa o duplicata")


func test_foot_scenario() -> void:
	var c := Combat.new()
	c.rng.seed = 3
	c.start(5, "foot")
	check(not c.use_speed and c.speed == 0, "a piedi non c'è velocità, nemmeno col bonus")
	check(c.enemy_name == Config.ENEMIES["foot"]["name"], "a piedi il nemico è il mostro")
	check(count_cards(c) == 12, "a piedi si usa lo stesso mazzo")
	for i in 6:
		skip_turn(c)
		check(c.speed == 0 and c.enemy_speed == 0 and c.overspeed_damage() == 0,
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
	var hp := c.enemy_hp
	play_only(c, "estasi")
	check(c.enemy_hp == hp - (2 + 6 * 2), "Estasi: danni per ogni carta consumata")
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
	check(c.player_block == 8 + 2 * 2, "ATSniffer42b: perdere 2 velocità con una carta dà 4 scudo in più")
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
	check(c.player_block == 8, "senza ATSniffer42b perdere velocità non dà scudo")


func test_turbo_object() -> void:
	var c := new_combat("rail", "junkiddo", "turbodiesel69")
	play_only(c, "sgasata_nera")
	check(c.speed == 1 + 1, "TurboDiesel69: una sua carta che fa danno dà 1 velocità in più")
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemy_block = 50
	play_only(c, "sgasata_nera")
	check(c.speed == 1, "se lo scudo nemico ferma tutto, niente velocità")
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	play_only(c, "iniezione")
	check(c.speed == 1, "le carte del personaggio non attivano l'oggetto del mezzo")
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	play_only(c, "accelerata_appariscente")
	var hp := c.enemy_hp
	play_only(c, "sgasata_nera")
	check(c.enemy_hp == hp - (6 + 3), "Accelerata appariscente: +3 danni per questo turno")
	skip_turn(c)
	check(c.turn_damage == 0, "il bonus ai danni dura solo un turno")


func test_block_to_damage() -> void:
	var c := new_combat("rail")
	c.player_block = 10
	c.speed = 2
	var hp := c.enemy_hp
	play_only(c, "carica_euforica")
	# -1 velocità dà 2 scudo (oggetto), poi tutto lo scudo diventa danno.
	check(c.enemy_hp == hp - 12 and c.player_block == 0, "Carica euforica: tutto lo scudo diventa danno")
	c = new_combat("foot")
	c.player_block = 10
	hp = c.enemy_hp
	play_only(c, "carica_euforica")
	check(c.enemy_hp == hp - 5 and c.player_block == 0, "Paraurti rimovibile: metà dello scudo in danno")


func test_statuses() -> void:
	var c := new_combat("foot", "junkiddo", "turbodiesel69")
	play_only(c, "accelerata_appariscente")
	check(c.enemy_fragile == 2, "Clacson: Fragile 2")
	var hp := c.enemy_hp
	play_only(c, "sgasata_nera")
	check(c.enemy_hp == hp - 6, "Fragile: 4 danni diventano 6")
	skip_turn(c)
	skip_turn(c)
	check(c.enemy_fragile == 0, "Fragile cala a ogni turno")

	c = new_combat("foot", "junkiddo", "turbodiesel69")
	play_only(c, "schianto_in_derapata")
	check(c.strength == 2, "Idraulica d'eccellenza: Forza +2")
	hp = c.enemy_hp
	play_only(c, "sgasata_nera")
	check(c.enemy_hp == hp - 6, "Forza: +2 danni alle carte")

	c = new_combat("rail", "junking", "turbodiesel69")
	play_only(c, "rottamedraco")
	hp = c.enemy_hp
	skip_turn(c)
	check(c.enemy_hp == hp - 3 and c.enemy_burn == 2, "Bruciatura: 3 danni a inizio turno nemico, poi cala di 1")


func test_creatures_on_foot() -> void:
	var c := new_combat("foot", "junking", "turbodiesel69")
	check(play_only(c, "rottamuccello"), "Rottamuccello evocabile")
	check(c.summons.size() == 1 and c.summons[0]["hp"] == 8, "la creatura resta in campo con la sua vita")
	check(c.discard_pile.is_empty(), "la carta resta con la creatura")
	var hp := c.enemy_hp
	skip_turn(c)
	check(c.enemy_hp == hp - 4, "la creatura agisce da sola a ogni turno")
	# La Forza vale anche per le creature.
	c = new_combat("foot", "junking", "turbodiesel69")
	play_only(c, "rottamuccello")
	c.strength = 2
	hp = c.enemy_hp
	c.intent_target = -1
	skip_turn(c)
	check(c.enemy_hp == hp - 6, "Forza: +2 danni anche alle creature")
	# Le creature possono essere colpite e distrutte.
	c = new_combat("foot", "junking", "turbodiesel69")
	play_only(c, "rottamuccello")
	c.intent_target = c.summons[0]["uid"]
	var creature_card: Dictionary = c.summons[0]["card"]
	check(c.intent_target_name() == "Rottamuccello", "il bersaglio dell'attacco è visibile")
	hp = c.player_hp
	c.hand.clear()
	c.end_turn()  # attacco da 10 sulla creatura da 8
	check(c.player_hp == hp, "l'attacco sulla creatura non tocca il personaggio")
	check(c.summons.is_empty(), "la creatura è distrutta")
	var returned := false
	for pile: Array in [c.hand, c.draw_pile, c.discard_pile]:
		for card: Dictionary in pile:
			returned = returned or is_same(card, creature_card)
	check(returned, "la sua carta torna in gioco")
	# Numero massimo.
	c = new_combat("foot", "junking", "turbodiesel69")
	c.energy = 10
	for i in Config.MAX_SUMMONS:
		check(play_only(c, "rottamante"), "evocazione entro il massimo")
	check(not play_only(c, "rottamante"), "oltre il massimo non si evoca")
	# Le creature a piedi non hanno durata.
	for i in 6:
		c.intent_target = -1
		skip_turn(c)
		c.intent_target = -1
	check(c.summons.size() == Config.MAX_SUMMONS, "a piedi le creature restano finché non sono distrutte")


func test_pieces_on_rail() -> void:
	var c := new_combat("rail", "junking", "atsniffer42b")
	play_only(c, "rottamante")
	check(c.summons.size() == 1 and c.summons[0]["charges"] == 3, "pezzo montato con 3 cariche")
	var piece_card: Dictionary = c.summons[0]["card"]
	var hp := c.enemy_hp
	skip_turn(c)
	check(c.enemy_hp == hp - 5 and c.summons[0]["charges"] == 2, "il pezzo lavora da solo e consuma una carica")
	skip_turn(c)
	skip_turn(c)
	check(c.summons.is_empty(), "finite le cariche il pezzo si smonta")
	var back := false
	for pile: Array in [c.hand, c.draw_pile, c.discard_pile]:
		for card: Dictionary in pile:
			back = back or is_same(card, piece_card)
	check(back, "la carta del pezzo torna in gioco")
	# I nemici non rompono i pezzi.
	c = new_combat("rail", "junking", "atsniffer42b")
	play_only(c, "rottamuccello")
	c.hand.clear()
	c.end_turn()
	check(c.summons.size() == 1, "i pezzi montati non vengono colpiti")
	# Rottamefante: rallenta entrambi e rompe lo scudo nemico.
	c = new_combat("rail", "junking", "turbodiesel69")
	play_only(c, "rottamefante")
	c.speed = 3
	c.enemy_speed = 3
	c.enemy_block = 10
	c._summon_acts(c.summons[0])
	check(c.speed == 2 and c.enemy_speed == 2 and c.enemy_block == 2, "Rottamefante in corsa: -1 velocità a entrambi, -8 scudo nemico")


func test_junking_objects() -> void:
	# In corsa: attivare un pezzo spendendo energia, una volta per turno.
	var c := new_combat("rail", "junking", "atsniffer42b")
	play_only(c, "rottamante")
	var hp := c.enemy_hp
	var energy := c.energy
	check(c.can_activate_summon(0), "il pezzo si può attivare")
	check(c.activate_summon(0), "attivazione riuscita")
	check(c.enemy_hp == hp - 5 and c.energy == energy - Config.JUNKING_ACTIVATE_COST, "l'attivazione costa energia e fa l'effetto")
	check(c.summons[0]["charges"] == 2, "l'attivazione consuma una carica")
	check(not c.activate_summon(0), "una sola attivazione per turno")
	skip_turn(c)
	check(c.can_activate_summon(0), "al turno dopo si può di nuovo")
	c = new_combat("rail", "junkiddo", "atsniffer42b")
	check(not c.can_activate_summon(0), "senza Junking niente attivazione")
	c = new_combat("foot", "junking", "atsniffer42b")
	play_only(c, "rottamante")
	check(not c.can_activate_summon(0), "a piedi l'oggetto di Junking fa altro")

	# A piedi: 50% di parare un colpo mortale, la creatura muore.
	var parried := 0
	var died := 0
	for seed_value in 200:
		c = new_combat("foot", "junking", "atsniffer42b", seed_value + 1)
		play_only(c, "rottamante")
		c.player_hp = 1
		c.intent_target = -1
		c.hand.clear()
		c.end_turn()
		if c.finished and not c.victory:
			died += 1
			check(c.summons.size() == 1, "senza parata la creatura resta")
		else:
			parried += 1
			check(c.player_hp == 1 and c.summons.is_empty(), "con la parata il colpo è annullato e la creatura muore")
	check(parried > 60 and died > 60, "la parata scatta circa metà delle volte (%d su 200)" % parried)
	# Mai più di 2 volte di fila.
	c = new_combat("foot", "junking", "atsniffer42b")
	play_only(c, "rottamante")
	c.parry_streak = Config.JUNKING_PARRY_MAX_STREAK
	check(not c._try_parry(), "non più di 2 parate di fila")
	# Senza creature niente parata.
	c = new_combat("foot", "junking", "atsniffer42b")
	check(not c._try_parry(), "senza creature niente parata")


func test_enemy_speed() -> void:
	var c := new_combat("rail", "junkiddo", "turbodiesel69")
	check(c.enemy_speed == 0, "anche il nemico parte da zero")
	skip_turn(c)
	check(c.enemy_speed == 0, "al primo turno la velocità del nemico non sale")
	skip_turn(c)
	check(c.enemy_speed == Config.SPEED_PER_TURN, "poi sale da sola a ogni turno")
	# Cala quando viene colpito: 1 ogni 5 punti di vita persi.
	c.enemy_speed = 4
	c.enemy_block = 0
	play_only(c, "sgasata_nera")  # 6 danni
	check(c.enemy_speed == 2, "6 danni tolgono 2 velocità al nemico")
	# La velocità rende più forti i suoi attacchi.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemy_speed = 3
	check(c.enemy_attack_damage(c.current_intent()) == 8 + 3 * Config.ENEMY_DAMAGE_PER_SPEED, "la velocità del nemico si somma ai suoi attacchi")
	# Sopra il limite si fa male da solo.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	skip_turn(c)  # turno 2: curva, limite 4
	c.enemy_speed = 6
	check(c.enemy_overspeed_damage() == 2 * Config.OVERSPEED_DAMAGE_PER_POINT, "anteprima del danno al nemico")
	var hp := c.enemy_hp
	skip_turn(c)  # sale a 7: 3 sopra il limite
	check(c.enemy_hp == hp - 3 * Config.OVERSPEED_DAMAGE_PER_POINT, "il nemico troppo veloce subisce danni dal tratto")


func test_lanes() -> void:
	var last := Config.TRACK_CELLS - 1
	var c := new_combat("rail", "junkiddo", "turbodiesel69")
	check(c.player_lane != c.enemy_lane, "si parte su binari diversi")
	# Strada libera: si avanza di una casella per punto.
	c.speed = 2
	c._advance(true, 2)
	check(c.speed == 4, "con la strada libera si avanza")
	# Sul bordo davanti: è l'altro a scivolare indietro.
	c.speed = last
	c.enemy_speed = 3
	c._advance(true, 1)
	check(c.speed == last and c.enemy_speed == 2, "sul bordo davanti accelerare fa arretrare l'altro")
	# L'altro è già in fondo: prende danno.
	c.enemy_speed = 0
	var hp := c.enemy_hp
	c._advance(true, 1)
	check(c.enemy_hp == hp - Config.EDGE_DAMAGE and c.enemy_speed == 0, "chi è in fondo e non può arretrare prende danno")
	# Vale anche al contrario.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemy_speed = last
	c.speed = 0
	hp = c.player_hp
	c._advance(false, 1)
	check(c.player_hp == hp - Config.EDGE_DAMAGE, "il nemico sul bordo davanti semina il giocatore in fondo")
	# Stesso binario: chi sta dietro tampona, e avanzano entrambi.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemy_lane = c.player_lane
	c.speed = 3
	c.enemy_speed = 4
	hp = c.enemy_hp
	c._advance(true, 1)
	check(c.enemy_hp == hp - Config.RAM_DAMAGE, "tamponare fa danno a chi sta davanti")
	check(c.speed == 4 and c.enemy_speed == 5, "il tamponato viene spinto avanti e avanzano entrambi")
	# Tamponare chi è sul bordo davanti: lui non avanza, tu scivoli indietro.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemy_lane = c.player_lane
	c.speed = last - 1
	c.enemy_speed = last
	c._advance(true, 1)
	check(c.enemy_speed == last and c.speed < last, "non si supera chi è sul bordo davanti")
	# Su binari diversi non ci si tocca.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.speed = 3
	c.enemy_speed = 4
	hp = c.enemy_hp
	c._advance(true, 2)
	check(c.speed == 5 and c.enemy_hp == hp, "su binari diversi si sorpassa senza toccarsi")
	# Sullo stesso binario non si arretra oltre chi sta dietro.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.enemy_lane = c.player_lane
	c.speed = 5
	c.enemy_speed = 3
	check(c._lose_speed(4) == 1 and c.speed == 4, "non si arretra oltre chi sta dietro")
	# Cambiare binario costa energia e non si entra in una casella occupata.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	var energy := c.energy
	c.speed = 2
	check(c.switch_lane() and c.player_lane == c.enemy_lane, "si cambia binario")
	check(c.energy == energy - Config.SWITCH_COST, "cambiare binario costa energia")
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c.speed = 2
	c.enemy_speed = 2
	check(not c.can_switch_lane(), "non si entra nella casella dove c'è l'altro")
	c = new_combat("foot")
	check(not c.can_switch_lane(), "a piedi non ci sono binari")
	# La velocità non supera mai l'ultima casella.
	c = new_combat("rail", "junkiddo", "turbodiesel69")
	c._advance(true, 30)
	check(c.speed == last, "la velocità si ferma all'ultima casella")


func test_big_enemy() -> void:
	var last := Config.TRACK_CELLS - 1
	var c := Combat.new()
	c.start(0, "rail", "junkiddo", "turbodiesel69")
	check(c.enemy_size == 2, "la trivella occupa due caselle")
	check(c.enemy_rear() == c.enemy_speed - 1, "il muso è la velocità, la coda sta una casella dietro")
	check(c.enemy_covers(c.enemy_speed) and c.enemy_covers(c.enemy_speed - 1) and not c.enemy_covers(c.enemy_speed - 2),
		"occupa il muso e la casella dietro")
	# Sullo stesso binario il giocatore tampona la coda, non il muso.
	c.enemy_drive = []
	c.enemy_lane = c.player_lane
	c.enemy_speed = 5
	c.speed = 3
	var hp := c.enemy_hp
	c._advance(true, 1)
	check(c.enemy_hp == hp - Config.RAM_DAMAGE, "tamponare la coda fa danno")
	check(c.speed == 4 and c.enemy_speed == 6, "il nemico grosso viene spinto avanti tutto intero")
	# Non si cambia binario dentro una delle sue caselle.
	c = Combat.new()
	c.start(0, "rail", "junkiddo", "turbodiesel69")
	c.enemy_speed = 5
	c.speed = 4
	check(not c.can_switch_lane(), "non si entra nella casella della coda")
	c.speed = 5
	check(not c.can_switch_lane(), "né in quella del muso")
	c.speed = 3
	check(c.can_switch_lane(), "dietro la coda c'è posto")
	# In fondo ci arriva prima: la coda tocca il bordo quando il muso è a 1.
	c = Combat.new()
	c.start(0, "rail", "junkiddo", "turbodiesel69")
	c.enemy_speed = 1
	c.speed = last
	hp = c.enemy_hp
	c._advance(true, 1)
	check(c.enemy_speed == 1 and c.enemy_hp == hp - Config.EDGE_DAMAGE, "con la coda sul fondo non arretra più e prende danno")
	# E non arretra sotto la sua lunghezza.
	c._enemy_back(5)
	check(c.enemy_speed == 1, "il muso non scende sotto la casella 1")


func test_enemy_drive() -> void:
	# Ogni turno il nemico a bordo fa una mossa da pilota e poi l'azione vera.
	var c := Combat.new()
	c.start(0, "rail", "junkiddo", "turbodiesel69")
	check(not c.current_drive().is_empty(), "il nemico in corsa ha una mossa da pilota")
	check(c.current_intent()["type"] in ["attack", "block"], "e un'azione vera: attacco o difesa")
	c.enemy_drive = [{"type": "speed", "amount": 2}, {"type": "switch"}, {"type": "speed", "amount": -1}]
	c.enemy_drive_index = 0
	c.enemy_speed = 3
	c.speed = 0
	var hp := c.player_hp
	c.hand.clear()
	c.end_turn()  # turno 1: accelera di 2 e attacca
	check(c.enemy_speed == 5, "la mossa da pilota: accelera")
	check(c.player_hp < hp, "e nello stesso turno attacca")
	c.hand.clear()
	c.speed = 0
	c.player_block = 1000
	c.end_turn()  # turno 2: +1 da sola, poi cambia binario
	check(c.enemy_lane == c.player_lane, "la mossa da pilota: cambia binario")
	c.hand.clear()
	c.speed = 0
	c.player_block = 1000
	var before := c.enemy_speed
	c.end_turn()  # turno 3: +1 da sola, poi frena di 1
	check(c.enemy_speed == before, "la mossa da pilota: frena")
	# A piedi non c'è mezzo: solo l'azione vera.
	c = Combat.new()
	c.start(0, "foot", "junkiddo", "turbodiesel69")
	check(c.current_drive().is_empty() and c.enemy_size == 1, "a piedi il nemico non guida e occupa un posto solo")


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
						elif c.can_switch_lane() and picker.randf() < 0.3:
							c.switch_lane()
						else:
							c.end_turn()
						check(c.speed >= 0 and c.enemy_speed >= 0 and c.energy >= 0 and c.player_block >= 0, "valori mai negativi")
						check(c.speed < Config.TRACK_CELLS and c.enemy_speed < Config.TRACK_CELLS, "nessuno esce dalle caselle")
						check(not (c.same_lane() and c.enemy_covers(c.speed)) or c.finished, "mai due nella stessa casella")
						check(c.enemy_rear() >= 0 or not c.use_speed, "la coda del nemico non esce dal fondo")
						check(c.summons.size() <= Config.MAX_SUMMONS, "mai più evocazioni del massimo")
						check(c.finished or count_cards(c) == 12, "nessuna carta persa o duplicata")
					check(c.finished, "lo scontro finisce")
					check(c.victory == (c.enemy_hp <= 0), "vittoria solo se il nemico è a zero")
					wins += 1 if c.victory else 0
					total_turns += c.turn
				print("%-9s + %-13s %-4s  %3d su %d vinte, %.1f turni in media" % [
					character, vehicle, scenario, wins, games, float(total_turns) / games])
