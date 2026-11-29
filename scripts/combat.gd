extends RefCounted
## Regole dello scontro, senza grafica: si possono provare anche da riga di
## comando (vedi tests/test_combat.gd). L'interfaccia sta in main.gd.

const Config := preload("res://scripts/config.gd")
const CardDB := preload("res://scripts/card_db.gd")
const Roster := preload("res://scripts/roster.gd")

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
## Avviso breve da mostrare a schermo. side: "player" oppure "enemy".
signal noted(text: String, side: String)

var rng := RandomNumberGenerator.new()

## "rail" (in corsa, con la velocità) oppure "foot" (a piedi, senza velocità).
var scenario := "rail"
var use_speed := true
var character := Roster.DEFAULT_CHARACTER
var vehicle := Roster.DEFAULT_VEHICLE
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
## Forza: danni in più per tutto lo scontro, per le carte e per le evocazioni.
var strength := 0
## Danni in più solo per questo turno.
var turn_damage := 0
## Turbo: a inizio turno ottieni tanta velocità, poi si azzera. Guasto è il
## contrario. Se li hai entrambi si annullano tra loro.
var turbo := 0
var guasto := 0
## Reliquia di Junking a piedi: hai perso scudo per un danno, quindi la
## prossima bruciatura vale di più.
var burn_boost := false

## Le carte sono copie: {"id": String, "discount": int}.
var draw_pile: Array[Dictionary] = []
var hand: Array[Dictionary] = []
var discard_pile: Array[Dictionary] = []
## Carte consumate: fuori gioco fino a fine scontro.
var consumed_pile: Array[Dictionary] = []

## Creature in campo (a piedi) o pezzi montati (in corsa):
## {"uid", "card", "name", "effects", "hp", "max_hp", "charges"}.
var summons: Array[Dictionary] = []
var summon_activated := false
var parry_streak := 0

var enemy_hp := 0
var enemy_max_hp := 0
var enemy_block := 0
var enemy_speed := 0
## Binario su cui corre ciascuno (da 0 a Config.LANES - 1). Sullo stesso
## binario chi sta dietro non può superare: tampona.
var player_lane := 0
var enemy_lane := 1
var enemy_fragile := 0
var enemy_burn := 0
## Fiacco: il nemico colpisce meno forte per questi turni.
var enemy_fiacco := 0
var enemy_intent_index := 0
## Mosse da pilota del nemico (vedi Config.ENEMY_DRIVE): una per turno, prima
## dell'azione vera. Vuota per i nemici a piedi.
var enemy_drive: Array = []
var enemy_drive_index := 0
## Quante caselle occupa il nemico. La sua velocità è la casella del muso;
## il resto del corpo sta nelle caselle dietro.
var enemy_size := 1
## Stazza del mezzo del giocatore e urto (danno da scontro) dei due.
var player_size := 1
## Dalla discesa (vedi run.gd): il mazzo com'è adesso, con le carte
## potenziate, e i potenziamenti del mezzo. Vuoto e zero = squadra di partenza.
var run_deck: Array = []
var bonus_max_hp := 0
var bonus_impact := 0
var player_impact := Config.COLLISION_DAMAGE
var enemy_impact := Config.COLLISION_DAMAGE
## uid della creatura puntata dal prossimo attacco, oppure -1 per il giocatore.
var intent_target := -1

var _next_uid := 1
var _action_enemy_lost := 0


## Avvia lo scontro. bonus_speed serve per gli eventi o le condizioni che fanno
## partire con un bonus di velocità (DESIGN.md §6); di norma si parte da zero.
## start_hp: vita con cui si entra nello scontro (-1 = piena).
func start(bonus_speed: int = 0, scenario_name: String = "rail",
		character_id: String = Roster.DEFAULT_CHARACTER, vehicle_id: String = Roster.DEFAULT_VEHICLE,
		start_hp: int = -1) -> void:
	scenario = scenario_name
	use_speed = scenario == "rail"
	character = character_id
	vehicle = vehicle_id
	var enemy: Dictionary = Config.ENEMIES[scenario]
	enemy_name = enemy["name"]
	enemy_intents = enemy["intents"]
	enemy_drive = enemy.get("drive", []) if use_speed else []
	enemy_drive_index = 0
	enemy_size = int(enemy.get("size", 1)) if use_speed else 1
	enemy_impact = int(enemy.get("impact", Config.COLLISION_DAMAGE))
	player_size = Roster.size(vehicle)
	player_impact = Roster.impact(vehicle) + bonus_impact
	turn = 0
	finished = false
	victory = false
	player_max_hp = Roster.max_hp(character, vehicle) + bonus_max_hp
	player_hp = player_max_hp if start_hp < 0 else clampi(start_hp, 1, player_max_hp)
	player_block = 0
	# Ogni mezzo parte dalla sua casella; il bonus di un evento si somma.
	speed = clampi(Roster.start_speed(vehicle) + bonus_speed, 0, Config.TRACK_CELLS - 1) if use_speed else 0
	player_lane = 0
	enemy_lane = 1
	strength = 0
	turn_damage = 0
	turbo = 0
	guasto = 0
	burn_boost = false
	enemy_fiacco = 0
	enemy_max_hp = enemy["hp"]
	enemy_hp = enemy_max_hp
	enemy_block = 0
	enemy_speed = clampi(int(enemy.get("speed", 0)), enemy_size - 1, Config.TRACK_CELLS - 1) if use_speed else 0
	enemy_fragile = 0
	enemy_burn = 0
	enemy_intent_index = 0
	intent_target = -1
	summons.clear()
	parry_streak = 0
	hand.clear()
	discard_pile.clear()
	consumed_pile.clear()
	draw_pile.clear()
	var ids: Array = run_deck if not run_deck.is_empty() else Roster.deck(character, vehicle)
	for id: String in ids:
		draw_pile.append(make_card(id))
	_shuffle(draw_pile)
	logged.emit("Inizia lo scontro contro %s." % enemy_name)
	_start_player_turn()


static func make_card(id: String) -> Dictionary:
	return {"id": id, "discount": 0}


## Sostituisce la mano: serve alle prove.
func set_hand(ids: Array) -> void:
	hand.clear()
	for id: String in ids:
		hand.append(make_card(id))


# --- Informazioni per l'interfaccia ----------------------------------------

func current_segment() -> Dictionary:
	return _segment_at(turn)


func next_segment() -> Dictionary:
	return _segment_at(turn + 1)


## La mossa da pilota che il nemico farà in questo turno, o {} se non guida.
func current_drive() -> Dictionary:
	if enemy_drive.is_empty():
		return {}
	return enemy_drive[enemy_drive_index % enemy_drive.size()]


func current_intent() -> Dictionary:
	return enemy_intents[enemy_intent_index % enemy_intents.size()]


## Danno di un colpo del nemico, compresa la sua velocità.
func enemy_attack_damage(intent: Dictionary) -> int:
	var bonus := enemy_speed * Config.ENEMY_DAMAGE_PER_SPEED if use_speed else 0
	var damage := int(intent["amount"]) + bonus
	if enemy_fiacco > 0:
		damage = int(floorf(damage * Config.FIACCO_MULTIPLIER))
	return damage


## Nome della creatura puntata dal prossimo attacco, oppure "" per il giocatore.
func intent_target_name() -> String:
	var summon := _summon_by_uid(intent_target)
	return "" if summon.is_empty() else str(summon["name"])


## Danno che si subirebbe a fine turno con la velocità attuale.
func overspeed_damage() -> int:
	return _overspeed(speed)


## Danno che il nemico subirebbe a fine turno con la sua velocità attuale.
func enemy_overspeed_damage() -> int:
	return _overspeed(enemy_speed)


func card_cost(card: Dictionary) -> int:
	return maxi(0, CardDB.cost(card["id"], scenario) - int(card["discount"]))


func can_play(hand_index: int) -> bool:
	if finished or hand_index < 0 or hand_index >= hand.size():
		return false
	var card := hand[hand_index]
	if CardDB.is_summon(card["id"], scenario) and summons.size() >= Config.MAX_SUMMONS:
		return false
	# Una carta che toglie velocità non si attiva se non ne hai abbastanza.
	if use_speed and speed < CardDB.speed_needed(card["id"], scenario):
		return false
	# E una che vale solo sullo stesso binario del nemico vuole il nemico lì.
	if use_speed and CardDB.needs_same_lane(card["id"], scenario) and not same_lane():
		return false
	return energy >= card_cost(card)


## Oggetto di Junking in corsa: attivare subito un pezzo montato.
func can_activate_summon(index: int) -> bool:
	return (not finished and use_speed and character == "junking" and not summon_activated
		and index >= 0 and index < summons.size() and energy >= Config.JUNKING_ACTIVATE_COST)


# --- Binari -----------------------------------------------------------------

func same_lane() -> bool:
	return use_speed and player_lane == enemy_lane


## La casella più indietro occupata dal nemico: il muso è enemy_speed.
func enemy_rear() -> int:
	return enemy_speed - enemy_size + 1


## Vero se il nemico occupa quella casella (su qualunque binario sia).
func enemy_covers(cell: int) -> bool:
	return cell >= enemy_rear() and cell <= enemy_speed


## Avanza di "amount" caselle, una alla volta. Chi ha davanti l'altro sullo
## stesso binario lo tampona: gli fa danno e lo spinge avanti, e avanzano
## entrambi. Chi è già sulla prima casella non può avanzare: è l'altro a
## scivolare indietro, e se è già in fondo prende danno.
func _advance(is_player: bool, amount: int) -> void:
	var last := Config.TRACK_CELLS - 1
	for i in amount:
		if player_hp <= 0 or enemy_hp <= 0:
			return
		var mine := speed if is_player else enemy_speed
		if mine >= last:
			_slide_back(not is_player)
			continue
		if _blocked_ahead(is_player):
			_ram(is_player)
			_advance(not is_player, 1)
			if _blocked_ahead(is_player):
				continue  # l'altro non si è potuto spostare
		if is_player:
			speed += 1
		else:
			enemy_speed += 1


## Vero se, sullo stesso binario, la casella subito davanti è dell'altro.
## Il nemico può occupare più caselle: davanti al giocatore c'è la sua coda.
func _blocked_ahead(is_player: bool) -> bool:
	if not same_lane():
		return false
	if is_player:
		return speed + 1 == enemy_rear()
	return enemy_speed + 1 == speed


## L'altro è sul bordo davanti e accelera: questo scivola indietro di una
## casella. Se è già sull'ultima, viene seminato e prende danno.
func _slide_back(is_player: bool) -> void:
	if is_player:
		if speed > 0:
			_lose_speed(1)
			return
		player_hp = maxi(0, player_hp - Config.EDGE_DAMAGE)
		player_hit.emit(Config.EDGE_DAMAGE, "edge", 0)
		logged.emit("Sei in fondo e non puoi arretrare: subisci %d danni." % Config.EDGE_DAMAGE)
	else:
		if enemy_rear() > 0:
			_enemy_back(1)
			return
		enemy_hp = maxi(0, enemy_hp - Config.EDGE_DAMAGE)
		enemy_hit.emit(Config.EDGE_DAMAGE, 0)
		noted.emit("Seminato!", "enemy")
		logged.emit("%s è in fondo e non può arretrare: subisce %d danni." % [enemy_name, Config.EDGE_DAMAGE])


## Il nemico arretra, senza superare chi gli sta dietro sul suo binario.
func _enemy_back(amount: int) -> void:
	var lost := mini(enemy_rear(), amount)
	if same_lane() and speed < enemy_rear():
		lost = mini(lost, enemy_rear() - speed - 1)
	enemy_speed -= maxi(0, lost)


## Scontro: chi viene colpito subisce il danno pieno, chi colpisce una parte.
## Lo scudo assorbe entrambi.
func _ram(by_player: bool) -> void:
	# Il danno è l'urto di chi colpisce.
	var impact := player_impact if by_player else enemy_impact
	var recoil := int(roundf(impact * Config.COLLISION_RECOIL))
	_collision_hit(not by_player, impact)
	_collision_hit(by_player, recoil)
	if by_player:
		noted.emit("Scontro!", "enemy")
		logged.emit("Ti scontri con %s." % enemy_name)
	else:
		logged.emit("%s ti viene addosso." % enemy_name)


func _collision_hit(on_player: bool, amount: int) -> void:
	if on_player:
		var absorbed := mini(player_block, amount)
		player_block -= absorbed
		if absorbed > 0:
			burn_boost = true
		player_hp = maxi(0, player_hp - (amount - absorbed))
		player_hit.emit(amount - absorbed, "ram", 0)
	else:
		var absorbed := mini(enemy_block, amount)
		enemy_block -= absorbed
		enemy_hp = maxi(0, enemy_hp - (amount - absorbed))
		enemy_hit.emit(amount - absorbed, absorbed)


## Cambio di binario. Se la casella d'arrivo è occupata c'è uno scontro di
## fianco. Chi colpisce resta sul suo binario, a meno che sia più grosso: in
## quel caso spinge via l'altro e prende il posto. Chi viene spinto contro il
## muro (non c'è un altro binario oltre) prende danno come chi finisce oltre
## il fondo e perde 1 velocità.
func _switch(is_player: bool, target: int) -> void:
	var from := player_lane if is_player else enemy_lane
	var other_lane := enemy_lane if is_player else player_lane
	var occupied := other_lane == target and enemy_covers(speed)
	if not occupied:
		if is_player:
			player_lane = target
		else:
			enemy_lane = target
		logged.emit("Cambi binario." if is_player else "%s cambia binario." % enemy_name)
		if not is_player:
			noted.emit("Cambia binario", "enemy")
		return
	_ram(is_player)
	if player_hp <= 0 or enemy_hp <= 0:
		return
	var my_size := player_size if is_player else enemy_size
	var their_size := enemy_size if is_player else player_size
	if my_size <= their_size:
		return  # pari o più piccolo: lo scontro c'è, ma resta dov'è
	# Più grosso: spinge l'altro nel binario oltre, se esiste.
	var beyond := target + (target - from)
	if beyond >= 0 and beyond < Config.LANES:
		if is_player:
			enemy_lane = beyond
		else:
			player_lane = beyond
	else:
		_wall_slam(not is_player)
		if player_hp <= 0 or enemy_hp <= 0:
			return
		if other_lane == target and enemy_covers(speed):
			return  # l'altro è ancora lì: non c'è posto
	if is_player:
		player_lane = target
	else:
		enemy_lane = target


## Spinto contro il muro: danno come oltre il fondo, e 1 velocità in meno.
func _wall_slam(on_player: bool) -> void:
	if on_player:
		player_hp = maxi(0, player_hp - Config.EDGE_DAMAGE)
		player_hit.emit(Config.EDGE_DAMAGE, "wall", 0)
		logged.emit("Finisci contro il muro: subisci %d danni." % Config.EDGE_DAMAGE)
		if player_hp > 0:
			_slide_back(true)
	else:
		enemy_hp = maxi(0, enemy_hp - Config.EDGE_DAMAGE)
		enemy_hit.emit(Config.EDGE_DAMAGE, 0)
		noted.emit("Contro il muro!", "enemy")
		if enemy_hp > 0:
			_slide_back(false)


# --- Azioni del giocatore --------------------------------------------------

func play_card(hand_index: int) -> bool:
	if not can_play(hand_index):
		return false
	var card := hand[hand_index]
	var id: String = card["id"]
	var face := CardDB.face(id, scenario)
	card_played.emit(id, hand_index)
	hand.remove_at(hand_index)
	energy -= card_cost(card)
	logged.emit("Giochi %s." % face["name"])

	var consumed: bool = face.get("consume", false)
	if face.has("summon"):
		_summon(card, face)
	elif consumed:
		consumed_pile.append(card)
	else:
		discard_pile.append(card)

	_action_enemy_lost = 0
	_apply_effects(face["effects"])
	_end_action(CardDB.get_card(id)["owner"])
	if consumed:
		_on_consumed()

	if enemy_hp <= 0:
		_finish(true)
	changed.emit()
	return true


func activate_summon(index: int) -> bool:
	if not can_activate_summon(index):
		return false
	energy -= Config.JUNKING_ACTIVATE_COST
	summon_activated = true
	var summon := summons[index]
	logged.emit("Attivi %s." % summon["name"])
	_summon_acts(summon)
	if enemy_hp <= 0:
		_finish(true)
	changed.emit()
	return true


func end_turn() -> void:
	if finished:
		return
	for summon: Dictionary in summons.duplicate():
		_summon_acts(summon)
		if enemy_hp <= 0:
			_finish(true)
			changed.emit()
			return
	_apply_speed_limit()
	discard_pile.append_array(hand)
	hand.clear()
	if player_hp <= 0:
		_finish(false)
		changed.emit()
		return
	_enemy_turn()
	if enemy_hp <= 0:
		_finish(true)
		changed.emit()
		return
	if player_hp <= 0:
		_finish(false)
		changed.emit()
		return
	_start_player_turn()
	# L'accelerata di inizio turno può seminare il nemico.
	if enemy_hp <= 0 and not finished:
		_finish(true)
		changed.emit()


# --- Interni ---------------------------------------------------------------

func _segment_at(turn_number: int) -> Dictionary:
	return Config.TRACK[maxi(0, turn_number - 1) % Config.TRACK.size()]


func _overspeed(value: int) -> int:
	var limit: int = current_segment()["limit"]
	if not use_speed or limit < 0 or value <= limit:
		return 0
	return (value - limit) * Config.OVERSPEED_DAMAGE_PER_POINT


func _start_player_turn() -> void:
	turn += 1
	player_block = 0
	turn_damage = 0
	summon_activated = false
	energy = Config.ENERGY_PER_TURN
	if turn > 1 and use_speed:
		_advance(true, Config.SPEED_PER_TURN)
	_apply_turbo()
	_pick_intent_target()
	var segment := current_segment()
	var limit: int = segment["limit"]
	var limit_text := "nessun limite" if limit < 0 else "limite di velocità %d" % limit
	logged.emit("— Turno %d: %s (%s). —" % [turn, segment["name"], limit_text])
	_draw(Config.CARDS_PER_TURN)
	turn_started.emit(turn)
	changed.emit()


## Il bersaglio dell'attacco si decide quando l'intenzione diventa visibile.
func _pick_intent_target() -> void:
	intent_target = -1
	if use_speed or summons.is_empty() or current_intent()["type"] != "attack":
		return
	if rng.randf() < Config.CREATURE_TARGET_CHANCE:
		intent_target = summons[rng.randi_range(0, summons.size() - 1)]["uid"]


func _apply_effects(effects: Array) -> void:
	for effect: Dictionary in effects:
		var amount: int = int(effect.get("amount", 0)) + int(effect.get("per_speed", 0)) * speed
		match effect["type"]:
			"damage":
				for i in int(effect.get("hits", 1)):
					_damage_enemy(amount + strength + turn_damage)
			"damage_per_consumed":
				_damage_enemy(amount + int(effect["per_consumed"]) * consumed_pile.size() + strength + turn_damage)
			"block":
				player_block += amount
			"speed":
				if use_speed:
					if amount >= 0:
						_advance(true, amount)
					else:
						_lose_speed(-amount)
			"draw":
				_draw(amount)
			"block_to_damage":
				var converted := int(player_block * float(effect.get("ratio", 1.0)))
				player_block = 0
				if converted > 0:
					_damage_enemy(converted)
			"turn_damage":
				turn_damage += amount
			"status":
				match effect["status"]:
					"fragile":
						enemy_fragile += amount
						noted.emit("Fragile %d" % enemy_fragile, "enemy")
					"forza":
						strength += amount
						noted.emit("Forza +%d" % amount, "player")
					"bruciatura":
						if effect.get("same_lane", false) and not same_lane():
							continue
						_burn_enemy(amount)
					"fiacco":
						enemy_fiacco += amount
						noted.emit("Fiacco %d" % enemy_fiacco, "enemy")
					"turbo":
						turbo += amount
						noted.emit("Turbo %d" % turbo, "player")
					"guasto":
						guasto += amount
						noted.emit("Guasto %d" % guasto, "player")
			"switch":
				if use_speed:
					_switch(true, (player_lane + 1) % Config.LANES)
			"enemy_speed":
				if use_speed:
					if amount >= 0:
						_advance(false, amount)
					else:
						_enemy_back(-amount)
			"enemy_block_damage":
				enemy_block = maxi(0, enemy_block - amount)
		if enemy_hp <= 0:
			break


## Bruciatura al nemico. La reliquia di Junking a piedi la rende più forte
## dopo che hai perso scudo per un danno.
func _burn_enemy(amount: int) -> void:
	# Reliquia di Junking a piedi (in corsa vale l'altra faccia).
	if burn_boost and character == "junking" and not use_speed:
		amount += Config.JUNKING_BURN
		burn_boost = false
	enemy_burn += amount
	noted.emit("Bruciatura %d" % enemy_burn, "enemy")


## Turbo e Guasto scattano a inizio turno e poi si azzerano. Se ci sono
## entrambi conta solo la differenza.
func _apply_turbo() -> void:
	var net := turbo - guasto
	turbo = 0
	guasto = 0
	if not use_speed or net == 0:
		return
	if net > 0:
		logged.emit("Turbo: +%d velocità." % net)
		_advance(true, net)
		# Reliquia di Junking in corsa.
		if character == "junking" and same_lane() and enemy_hp > 0:
			_burn_enemy(Config.JUNKING_BURN)
	else:
		# Il Guasto toglie velocità; se non ne hai abbastanza, prendi danno
		# come chi viene spinto oltre il fondo.
		var lost := _lose_speed(-net)
		logged.emit("Guasto: -%d velocità." % lost)
		if lost < -net:
			player_hp = maxi(0, player_hp - Config.EDGE_DAMAGE)
			player_hit.emit(Config.EDGE_DAMAGE, "edge", 0)


## Chiude un'azione del giocatore (una carta o un'evocazione che agisce).
## owner: chi ha portato la carta, oppure "" per le evocazioni.
func _end_action(owner: String) -> void:
	if _action_enemy_lost <= 0:
		return
	if use_speed:
		# Stesse regole del giocatore: 1 velocità ogni N punti di vita persi.
		_enemy_back(ceili(float(_action_enemy_lost) / Config.SPEED_LOSS_DAMAGE_STEP))
		# Oggetto del TurboDiesel69.
		if vehicle == "turbodiesel69" and owner == vehicle:
			_advance(true, Config.TURBO_SPEED_GAIN)
			noted.emit("+%d velocità" % Config.TURBO_SPEED_GAIN, "player")
	_action_enemy_lost = 0


## Oggetto di Junkiddo: un'altra carta in mano costa meno.
func _on_consumed() -> void:
	if character != "junkiddo":
		return
	var candidates: Array[Dictionary] = []
	for card: Dictionary in hand:
		if card_cost(card) > 0:
			candidates.append(card)
	if candidates.is_empty():
		return
	var chosen := candidates[rng.randi_range(0, candidates.size() - 1)]
	chosen["discount"] = int(chosen["discount"]) + Config.JUNKIDDO_DISCOUNT
	logged.emit("  %s costa %d in meno." % [CardDB.face_name(chosen["id"], scenario), Config.JUNKIDDO_DISCOUNT])


## Perdita di velocità del giocatore, per qualunque motivo. Restituisce quanta.
func _lose_speed(amount: int) -> int:
	var lost := mini(speed, amount)
	# Sullo stesso binario non si arretra oltre chi sta dietro.
	if same_lane() and enemy_speed < speed:
		lost = mini(lost, speed - enemy_speed - 1)
	if lost <= 0:
		return 0
	speed -= lost
	# Oggetto dell'ATSniffer42b.
	if vehicle == "atsniffer42b" and use_speed:
		var gained := lost * Config.ATS_BLOCK_PER_SPEED_LOST
		player_block += gained
		noted.emit("+%d scudo" % gained, "player")
	return lost


func _summon(card: Dictionary, face: Dictionary) -> void:
	var data: Dictionary = face["summon"]
	var summon := {
		"uid": _next_uid, "card": card, "name": face["name"], "effects": data["effects"],
		"hp": int(data.get("hp", 0)), "max_hp": int(data.get("hp", 0)), "charges": int(data.get("charges", 0)),
	}
	_next_uid += 1
	summons.append(summon)


func _summon_acts(summon: Dictionary) -> void:
	_action_enemy_lost = 0
	_apply_effects(summon["effects"])
	_end_action("")
	if use_speed:
		summon["charges"] = int(summon["charges"]) - 1
		if int(summon["charges"]) <= 0:
			logged.emit("  %s ha finito le cariche e si smonta." % summon["name"])
			_remove_summon(summon)


## L'evocazione lascia il campo e la sua carta torna negli scarti.
func _remove_summon(summon: Dictionary) -> void:
	summons.erase(summon)
	discard_pile.append(summon["card"])
	if intent_target == int(summon["uid"]):
		intent_target = -1


func _summon_by_uid(uid: int) -> Dictionary:
	for summon: Dictionary in summons:
		if int(summon["uid"]) == uid:
			return summon
	return {}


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
	# Bruciatura: danno a inizio turno che ignora lo scudo, poi cala di 1.
	if enemy_burn > 0:
		enemy_hp = maxi(0, enemy_hp - enemy_burn)
		enemy_hit.emit(enemy_burn, 0)
		logged.emit("%s brucia: %d danni." % [enemy_name, enemy_burn])
		enemy_burn -= 1
		if enemy_hp <= 0:
			return
	enemy_block = 0
	if use_speed and turn > 1:
		_advance(false, Config.SPEED_PER_TURN)
	# Prima la mossa da pilota, poi l'azione del mezzo.
	_enemy_drives(current_drive())
	if not enemy_drive.is_empty():
		enemy_drive_index = (enemy_drive_index + 1) % enemy_drive.size()
	if player_hp <= 0 or enemy_hp <= 0:
		return
	var intent := current_intent()
	enemy_acted.emit(intent)
	match intent["type"]:
		"attack":
			_enemy_attack(intent)
		"block":
			enemy_block += int(intent["amount"])
			logged.emit("%s si difende: %d blocco." % [enemy_name, intent["amount"]])
	# Anche il nemico si fa male sopra il limite del tratto.
	var derail := enemy_overspeed_damage()
	if derail > 0 and player_hp > 0:
		enemy_hp = maxi(0, enemy_hp - derail)
		enemy_hit.emit(derail, 0)
		noted.emit("Troppo veloce!", "enemy")
		logged.emit("%s è troppo veloce per il tratto: subisce %d danni." % [enemy_name, derail])
	if enemy_fragile > 0:
		enemy_fragile -= 1
	if enemy_fiacco > 0:
		enemy_fiacco -= 1
	enemy_intent_index = (enemy_intent_index + 1) % enemy_intents.size()


## La mossa da pilota del nemico: accelera, frena o cambia binario.
func _enemy_drives(drive: Dictionary) -> void:
	if drive.is_empty() or not use_speed:
		return
	match drive["type"]:
		"speed":
			var amount: int = drive["amount"]
			if amount >= 0:
				logged.emit("%s accelera." % enemy_name)
				_advance(false, amount)
			else:
				logged.emit("%s frena." % enemy_name)
				_enemy_back(-amount)
		"switch":
			# Viene sul tuo binario, o se ne va se c'è già. Non può mettersi
			# dove sei tu.
			var target := player_lane if enemy_lane != player_lane else (enemy_lane + 1) % Config.LANES
			_switch(false, target)


func _enemy_attack(intent: Dictionary) -> void:
	var lost_hp := 0
	var damage := enemy_attack_damage(intent)
	for i in int(intent.get("hits", 1)):
		var target := _summon_by_uid(intent_target)
		if not target.is_empty():
			target["hp"] = int(target["hp"]) - damage
			logged.emit("%s colpisce %s: %d danni." % [enemy_name, target["name"], damage])
			if int(target["hp"]) <= 0:
				logged.emit("  %s è distrutto." % target["name"])
				noted.emit("%s distrutto" % target["name"], "player")
				_remove_summon(target)
			continue
		var absorbed := mini(player_block, damage)
		player_block -= absorbed
		if absorbed > 0:
			burn_boost = true  # reliquia di Junking: scudo perso per un danno
		var hit := damage - absorbed
		if hit >= player_hp and _try_parry():
			continue
		if hit > 0:
			parry_streak = 0
		lost_hp += hit
		player_hp = maxi(0, player_hp - hit)
	# Calo di velocità in base al danno: 1 ogni N punti di vita persi.
	var speed_loss := _lose_speed(ceili(float(lost_hp) / Config.SPEED_LOSS_DAMAGE_STEP))
	player_hit.emit(lost_hp, "attack", speed_loss)
	var text := "%s attacca: perdi %d vita" % [enemy_name, lost_hp]
	if speed_loss > 0:
		text += " e %d velocità" % speed_loss
	logged.emit(text + ".")


## Oggetto di Junking a piedi: una creatura para un attacco mortale e muore.
func _try_parry() -> bool:
	if use_speed or character != "junking" or summons.is_empty():
		return false
	if parry_streak >= Config.JUNKING_PARRY_MAX_STREAK or rng.randf() >= Config.JUNKING_PARRY_CHANCE:
		return false
	parry_streak += 1
	var saviour := summons[rng.randi_range(0, summons.size() - 1)]
	logged.emit("  %s para il colpo mortale e muore." % saviour["name"])
	noted.emit("%s para il colpo!" % saviour["name"], "player")
	_remove_summon(saviour)
	return true


func _damage_enemy(amount: int) -> void:
	if enemy_fragile > 0:
		amount = ceili(amount * Config.FRAGILE_MULTIPLIER)
	var absorbed := mini(enemy_block, amount)
	enemy_block -= absorbed
	var lost := mini(enemy_hp, amount - absorbed)
	enemy_hp -= lost
	_action_enemy_lost += lost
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


func _shuffle(cards: Array[Dictionary]) -> void:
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
