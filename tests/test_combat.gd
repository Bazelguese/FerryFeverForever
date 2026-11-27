extends SceneTree
## Prove delle regole dello scontro, senza grafica.
## Uso:  godot --headless --path . --script res://tests/test_combat.gd

const Combat := preload("res://scripts/combat.gd")
const Config := preload("res://scripts/config.gd")
const CardDB := preload("res://scripts/card_db.gd")

var failures := 0
var checks := 0


func _init() -> void:
	test_start()
	test_card_data()
	test_requires_speed()
	test_consumes_speed()
	test_speed_rises_each_turn()
	test_speed_drops_with_damage()
	test_block_fades_and_protects_speed()
	test_speed_limit()
	test_reshuffle()
	test_foot_scenario()
	test_random_playthroughs()
	print("%d controlli, %d falliti" % [checks, failures])
	quit(1 if failures > 0 else 0)


func check(condition: bool, what: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FALLITO: " + what)


func new_combat(seed_value: int = 1) -> Combat:
	var combat := Combat.new()
	combat.rng.seed = seed_value
	combat.start()
	return combat


## Mette in mano solo la carta indicata e la gioca.
func play_only(combat: Combat, id: String) -> bool:
	combat.hand.assign([id])
	return combat.play_card(0)


func test_start() -> void:
	var c := new_combat()
	check(c.speed == 0, "la velocità parte da zero")
	check(c.player_hp == Config.WORKER_HP + Config.CART_HP, "vita unica = lavoratore + carretto")
	check(c.energy == Config.ENERGY_PER_TURN, "energia piena al primo turno")
	check(c.hand.size() == Config.CARDS_PER_TURN, "mano iniziale")
	check(c.hand.size() + c.draw_pile.size() == CardDB.STARTING_DECK.size(), "tutte le carte sono nel mazzo o in mano")
	var bonus := Combat.new()
	bonus.start(2)
	check(bonus.speed == 2, "bonus di velocità a inizio scontro")


func test_card_data() -> void:
	for id: String in CardDB.STARTING_DECK:
		check(CardDB.CARDS.has(id), "carta del mazzo definita: " + id)
	for id: String in CardDB.CARDS:
		check(CardDB.describe(id) != "", "la carta ha un testo: " + id)


func test_requires_speed() -> void:
	var c := new_combat()
	c.speed = 2
	check(not play_only(c, "carica"), "Carica non giocabile sotto velocità 3")
	c.speed = 3
	var hp := c.enemy_hp
	check(play_only(c, "carica"), "Carica giocabile a velocità 3")
	check(c.enemy_hp == hp - 12, "Carica fa 12 danni")
	check(c.speed == 3, "una carta che richiede velocità non la consuma")


func test_consumes_speed() -> void:
	var c := new_combat()
	c.speed = 1
	check(not play_only(c, "frenata"), "Frenata non giocabile con velocità 1")
	c.speed = 3
	check(play_only(c, "frenata"), "Frenata giocabile con velocità 3")
	check(c.speed == 1 and c.player_block == 10, "Frenata consuma 2 velocità e dà 10 blocco")

	c = new_combat()
	c.speed = 5
	var hp := c.enemy_hp
	check(play_only(c, "speronata"), "Speronata giocabile")
	check(c.speed == 0, "Speronata consuma tutta la velocità")
	check(c.enemy_hp == hp - 20, "Speronata fa 4 danni per punto di velocità")
	check(c.energy == Config.ENERGY_PER_TURN - 2, "Speronata costa 2 energia")

	c = new_combat()
	c.energy = 0
	check(not play_only(c, "picconata"), "senza energia non si gioca")


func test_speed_rises_each_turn() -> void:
	var c := new_combat()
	c.hand.clear()
	c.end_turn()
	check(c.turn == 2, "si passa al turno 2")
	# Il primo attacco (8 danni senza blocco) toglie ceil(8/5) = 2 velocità, ma
	# la velocità era 0: resta 0 e poi sale da sola.
	check(c.speed == Config.SPEED_PER_TURN, "la velocità sale da sola a ogni turno")
	check(c.energy == Config.ENERGY_PER_TURN, "l'energia si ricarica")
	check(c.hand.size() == Config.CARDS_PER_TURN, "si pesca una nuova mano")


func test_speed_drops_with_damage() -> void:
	var c := new_combat()
	c.hand.clear()
	c.speed = 4
	var hp := c.player_hp
	c.end_turn()  # attacco da 8, nessun blocco
	check(c.player_hp == hp - 8, "l'attacco toglie 8 vita")
	check(c.speed == 4 - 2 + Config.SPEED_PER_TURN, "8 danni tolgono 2 velocità (1 ogni 5, per eccesso)")


func test_block_fades_and_protects_speed() -> void:
	var c := new_combat()
	c.hand.clear()
	c.speed = 3
	c.player_block = 20
	var hp := c.player_hp
	c.end_turn()
	check(c.player_hp == hp, "il blocco assorbe l'attacco")
	check(c.speed == 3 + Config.SPEED_PER_TURN, "un colpo del tutto bloccato non toglie velocità")
	check(c.player_block == 0, "il blocco svanisce al turno dopo")


func test_speed_limit() -> void:
	var c := new_combat()
	check(c.current_segment()["limit"] == -1, "turno 1: rettilineo senza limite")
	check(c.next_segment()["limit"] == 4, "il prossimo tratto è visibile: curva, limite 4")
	c.hand.clear()
	c.player_block = 100
	c.end_turn()
	check(c.current_segment()["name"] == "Curva", "turno 2: curva")
	c.speed = 6
	check(c.overspeed_damage() == 2 * Config.OVERSPEED_DAMAGE_PER_POINT, "anteprima del danno da eccesso")
	c.player_block = 100
	var hp := c.player_hp
	c.hand.clear()
	c.end_turn()
	check(c.player_hp == hp - 2 * Config.OVERSPEED_DAMAGE_PER_POINT, "sopra il limite si subiscono danni che il blocco non ferma")

	c = new_combat()
	c.hand.clear()
	c.player_block = 100
	c.end_turn()
	c.speed = 4
	c.player_block = 100
	hp = c.player_hp
	c.hand.clear()
	c.end_turn()
	check(c.player_hp == hp, "alla velocità del limite nessun danno")


func test_reshuffle() -> void:
	var c := new_combat()
	var total := CardDB.STARTING_DECK.size()
	for i in 8:
		c.player_block = 100
		c.speed = 0
		c.end_turn()
		check(c.hand.size() == Config.CARDS_PER_TURN, "mano piena dopo il rimescolamento")
		check(c.hand.size() + c.draw_pile.size() + c.discard_pile.size() == total, "nessuna carta persa o duplicata")


func test_foot_scenario() -> void:
	var c := Combat.new()
	c.rng.seed = 3
	c.start(5, "foot")
	check(not c.use_speed and c.speed == 0, "a piedi non c'è velocità, nemmeno col bonus")
	check(c.enemy_name == Config.ENEMIES["foot"]["name"], "a piedi il nemico è il mostro")
	check(c.hand.size() + c.draw_pile.size() == CardDB.FOOT_DECK.size(), "a piedi si usa il mazzo senza velocità")
	for id: String in CardDB.FOOT_DECK:
		var card := CardDB.get_card(id)
		check(int(card.get("req_speed", 0)) == 0 and int(card.get("use_speed", 0)) == 0, "carta a piedi senza velocità: " + id)
	for i in 6:
		c.hand.clear()
		c.player_block = 100
		c.end_turn()
		check(c.speed == 0 and c.overspeed_damage() == 0, "a piedi la velocità resta a zero e non ci sono limiti")


## Gioca molti scontri a caso: nessuno deve bloccarsi o violare le regole base.
func test_random_playthroughs() -> void:
	var wins := 0
	var total_turns := 0
	var games := 300
	var picker := RandomNumberGenerator.new()
	picker.seed = 99
	for game in games:
		var c := Combat.new()
		c.rng.seed = game + 1
		c.start(0, "rail" if game % 2 == 0 else "foot")
		var guard := 0
		while not c.finished and guard < 2000:
			guard += 1
			var playable: Array[int] = []
			for i in c.hand.size():
				if c.can_play(i):
					playable.append(i)
			if playable.is_empty():
				c.end_turn()
			else:
				c.play_card(playable[picker.randi_range(0, playable.size() - 1)])
			check(c.speed >= 0 and c.energy >= 0 and c.player_block >= 0, "valori mai negativi")
		check(c.finished, "lo scontro finisce")
		check(c.victory == (c.enemy_hp <= 0), "vittoria solo se il nemico è a zero")
		wins += 1 if c.victory else 0
		total_turns += c.turn
	print("Partite a caso: %d su %d vinte, %.1f turni in media" % [wins, games, float(total_turns) / games])
