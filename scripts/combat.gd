extends RefCounted
## Regole dello scontro, senza grafica: si possono provare anche da riga di
## comando (vedi tests/test_combat.gd). L'interfaccia sta in main.gd.

const Config := preload("res://scripts/config.gd")
const CardDB := preload("res://scripts/card_db.gd")

signal changed
signal logged(text: String)
signal ended(victory: bool)
## Segnali per le animazioni dell'interfaccia.
signal turn_started(turn: int)
signal card_played(id: String, hand_index: int)
signal enemy_hit(amount: int, absorbed: int)
signal enemy_acted(intent: Dictionary)
## kind: "attack" oppure "overspeed".
signal player_hit(lost_hp: int, kind: String, speed_loss: int)

var rng := RandomNumberGenerator.new()

## "rail" (in corsa, con la velocità) oppure "foot" (a piedi, senza velocità).
var scenario := "rail"
var use_speed := true
var enemy_name := ""
var enemy_intents: Array = []

var turn := 0
var finished := false
var victory := false

var player_hp := 0
var player_max_hp := 0
var player_block := 0
var energy := 0
var speed := 0

var draw_pile: Array[String] = []
var hand: Array[String] = []
var discard_pile: Array[String] = []

var enemy_hp := 0
var enemy_max_hp := 0
var enemy_block := 0
var enemy_intent_index := 0


## Avvia lo scontro. bonus_speed serve per gli eventi o le condizioni che fanno
## partire con un bonus di velocità (DESIGN.md §6); di norma si parte da zero.
## start_hp: vita con cui si entra nello scontro (-1 = piena).
func start(bonus_speed: int = 0, scenario_name: String = "rail", start_hp: int = -1) -> void:
	scenario = scenario_name
	use_speed = scenario == "rail"
	var enemy: Dictionary = Config.ENEMIES[scenario]
	enemy_name = enemy["name"]
	enemy_intents = enemy["intents"]
	turn = 0
	finished = false
	victory = false
	player_max_hp = Config.WORKER_HP + Config.CART_HP
	player_hp = player_max_hp if start_hp < 0 else clampi(start_hp, 1, player_max_hp)
	player_block = 0
	speed = maxi(0, bonus_speed) if use_speed else 0
	enemy_max_hp = enemy["hp"]
	enemy_hp = enemy_max_hp
	enemy_block = 0
	enemy_intent_index = 0
	hand.clear()
	discard_pile.clear()
	draw_pile.assign(CardDB.DECKS[scenario])
	_shuffle(draw_pile)
	logged.emit("Inizia lo scontro contro %s." % enemy_name)
	_start_player_turn()


# --- Informazioni per l'interfaccia ----------------------------------------

func current_segment() -> Dictionary:
	return _segment_at(turn)


func next_segment() -> Dictionary:
	return _segment_at(turn + 1)


func current_intent() -> Dictionary:
	return enemy_intents[enemy_intent_index % enemy_intents.size()]


## Danno che si subirebbe a fine turno con la velocità attuale.
func overspeed_damage() -> int:
	var limit: int = current_segment()["limit"]
	if not use_speed or limit < 0 or speed <= limit:
		return 0
	return (speed - limit) * Config.OVERSPEED_DAMAGE_PER_POINT


func can_play(hand_index: int) -> bool:
	if finished or hand_index < 0 or hand_index >= hand.size():
		return false
	var card := CardDB.get_card(hand[hand_index])
	var cost: int = card["cost"]
	var req: int = card.get("req_speed", 0)
	var use: int = card.get("use_speed", 0)
	return energy >= cost and speed >= req and speed >= use


# --- Azioni del giocatore --------------------------------------------------

func play_card(hand_index: int) -> bool:
	if not can_play(hand_index):
		return false
	var id := hand[hand_index]
	var card := CardDB.get_card(id)
	card_played.emit(id, hand_index)
	hand.remove_at(hand_index)
	discard_pile.append(id)
	energy -= int(card["cost"])

	var speed_at_play := speed
	var use: int = card.get("use_speed", 0)
	if use == CardDB.USE_ALL:
		speed = 0
	else:
		speed -= use
	logged.emit("Giochi %s." % card["name"])

	for effect: Dictionary in card["effects"]:
		var value: int = int(effect.get("amount", 0)) + int(effect.get("per_speed", 0)) * speed_at_play
		match effect["type"]:
			"damage":
				for i in int(effect.get("hits", 1)):
					_damage_enemy(value)
			"block":
				player_block += value
			"speed":
				if use_speed:
					speed = maxi(0, speed + value)
			"draw":
				_draw(value)
		if enemy_hp <= 0:
			break

	if enemy_hp <= 0:
		_finish(true)
	changed.emit()
	return true


func end_turn() -> void:
	if finished:
		return
	_apply_speed_limit()
	discard_pile.append_array(hand)
	hand.clear()
	if player_hp <= 0:
		_finish(false)
		changed.emit()
		return
	_enemy_turn()
	if player_hp <= 0:
		_finish(false)
		changed.emit()
		return
	_start_player_turn()


# --- Interni ---------------------------------------------------------------

func _segment_at(turn_number: int) -> Dictionary:
	return Config.TRACK[maxi(0, turn_number - 1) % Config.TRACK.size()]


func _start_player_turn() -> void:
	turn += 1
	player_block = 0
	energy = Config.ENERGY_PER_TURN
	if turn > 1 and use_speed:
		speed += Config.SPEED_PER_TURN
	var segment := current_segment()
	var limit: int = segment["limit"]
	var limit_text := "nessun limite" if limit < 0 else "limite di velocità %d" % limit
	logged.emit("— Turno %d: %s (%s). —" % [turn, segment["name"], limit_text])
	_draw(Config.CARDS_PER_TURN)
	turn_started.emit(turn)
	changed.emit()


func _apply_speed_limit() -> void:
	var damage := overspeed_damage()
	if damage <= 0:
		return
	var segment := current_segment()
	if Config.OVERSPEED_DAMAGE_IS_BLOCKABLE:
		var absorbed := mini(player_block, damage)
		player_block -= absorbed
		damage -= absorbed
	player_hp = maxi(0, player_hp - damage)
	player_hit.emit(damage, "overspeed", 0)
	logged.emit("Troppo veloce per %s (velocità %d, limite %d): subisci %d danni." % [
		str(segment["name"]).to_lower(), speed, segment["limit"], damage])


func _enemy_turn() -> void:
	enemy_block = 0
	var intent := current_intent()
	enemy_acted.emit(intent)
	match intent["type"]:
		"attack":
			var lost_hp := 0
			for i in int(intent.get("hits", 1)):
				var damage: int = intent["amount"]
				var absorbed := mini(player_block, damage)
				player_block -= absorbed
				lost_hp += damage - absorbed
			player_hp = maxi(0, player_hp - lost_hp)
			# Calo di velocità in base al danno: 1 ogni N punti di vita persi.
			var speed_loss := mini(speed, ceili(float(lost_hp) / Config.SPEED_LOSS_DAMAGE_STEP))
			speed -= speed_loss
			player_hit.emit(lost_hp, "attack", speed_loss)
			var text := "%s attacca: perdi %d vita" % [enemy_name, lost_hp]
			if speed_loss > 0:
				text += " e %d velocità" % speed_loss
			logged.emit(text + ".")
		"block":
			enemy_block += int(intent["amount"])
			logged.emit("%s si difende: %d blocco." % [enemy_name, intent["amount"]])
	enemy_intent_index = (enemy_intent_index + 1) % enemy_intents.size()


func _damage_enemy(amount: int) -> void:
	var absorbed := mini(enemy_block, amount)
	enemy_block -= absorbed
	enemy_hp = maxi(0, enemy_hp - (amount - absorbed))
	enemy_hit.emit(amount - absorbed, absorbed)
	logged.emit("  %d danni al nemico%s." % [amount, "" if absorbed == 0 else " (%d bloccati)" % absorbed])


func _draw(count: int) -> void:
	for i in count:
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				return
			draw_pile.assign(discard_pile)
			discard_pile.clear()
			_shuffle(draw_pile)
		hand.append(draw_pile.pop_back())


func _shuffle(cards: Array[String]) -> void:
	for i in range(cards.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := cards[i]
		cards[i] = cards[j]
		cards[j] = tmp


func _finish(won: bool) -> void:
	finished = true
	victory = won
	logged.emit("Vittoria!" if won else "Sconfitta.")
	ended.emit(won)
