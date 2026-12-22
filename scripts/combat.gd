extends RefCounted
## Regole dello scontro, senza grafica: si possono provare anche da riga di
## comando (vedi tests/test_combat.gd). L'interfaccia sta in main.gd.
##
## I nemici sono uno o più (un gruppo): stanno in `enemies`, ciascuno col suo
## indice. Le carte che colpiscono un nemico solo hanno un bersaglio, scelto
## da chi gioca; quelle "a tutti" valgono per tutti quelli ancora in piedi.

const Config := preload("res://scripts/config.gd")
const CardDB := preload("res://scripts/card_db.gd")
const Roster := preload("res://scripts/roster.gd")

signal changed
signal logged(text: String)
signal ended(victory: bool)
## Segnali per le animazioni dell'interfaccia. "index" è il nemico.
signal turn_started(turn: int)
signal card_played(id: String, hand_index: int)
signal enemy_hit(index: int, amount: int, absorbed: int)
signal enemy_acted(index: int, intent: Dictionary)
signal enemy_died(index: int)
## Un nemico salta (vedi _jump): dalla casella "from" a "to".
signal enemy_jumped(index: int, from: int, to: int)
## kind: "attack", "overspeed", "edge", "ram", "wall".
signal player_hit(lost_hp: int, kind: String, speed_loss: int)
## Avviso breve da mostrare a schermo. side: "player" oppure "enemy"; index è
## il nemico interessato (-1 per il giocatore).
signal noted(text: String, side: String, index: int)

## In corsa, chi sta sui binari: il giocatore oppure l'indice di un nemico.
const PLAYER := -1
## Tetto di velocità quando nessun tratto ha un limite.
const NO_CAP := 1000
## Vita del giocatore nell'anteprima del turno nemico: non finisce mai.
const PREVIEW_HP := 1000000
const NOBODY := -2

var rng := RandomNumberGenerator.new()

## "rail" (in corsa, con la velocità) oppure "foot" (a piedi, senza velocità).
var scenario := "rail"
var use_speed := true
var character := Roster.DEFAULT_CHARACTER
var vehicle := Roster.DEFAULT_VEHICLE
## Lo scontro (vedi Config.ENCOUNTERS) e il suo nome.
var encounter := ""
var encounter_name := ""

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

## I nemici, uno per voce. Chi muore resta nella lista (con vita zero) ma
## lascia i binari e non agisce più. Campi:
##   uid, type, name, model     chi è
##   hp, max_hp, block          vita e scudo
##   speed, lane, size, impact  in corsa: casella del muso, binario, caselle, urto
##   wide                       in corsa: a cavallo di tutti i binari (un muro)
##   fragile, burn, fiacco, strength   stati
##   intents, intent_index      cosa fa, e a che punto è
##   drive, drive_index         mosse da pilota (vuote a piedi)
##   target                     uid della creatura puntata, -1 per il giocatore
##   lost                       vita persa nell'azione del giocatore in corso
var enemies: Array[Dictionary] = []
## Binario su cui corre il giocatore (da 0 a Config.LANES - 1). Sullo stesso
## binario chi sta dietro non può superare: tampona.
var player_lane := 0
## Stazza del mezzo del giocatore e urto (danno da scontro).
var player_size := 1
## Dalla discesa (vedi run.gd): il mazzo com'è adesso, con le carte
## potenziate, e i potenziamenti del mezzo. Vuoto e zero = squadra di partenza.
var run_deck: Array = []
var bonus_max_hp := 0
var bonus_impact := 0
var player_impact := Config.COLLISION_DAMAGE

var _next_uid := 1
## Chi è a mezz'aria in un salto: per un attimo non occupa caselle.
var _airborne := NOBODY


## Avvia lo scontro. bonus_speed serve per gli eventi o le condizioni che fanno
## partire con un bonus di velocità (DESIGN.md §6).
## start_hp: vita con cui si entra nello scontro (-1 = piena).
## encounter_id: lo scontro in Config.ENCOUNTERS ("" = quello di partenza).
func start(bonus_speed: int = 0, scenario_name: String = "rail",
		character_id: String = Roster.DEFAULT_CHARACTER, vehicle_id: String = Roster.DEFAULT_VEHICLE,
		start_hp: int = -1, encounter_id: String = "") -> void:
	scenario = scenario_name
	use_speed = scenario == "rail"
	character = character_id
	vehicle = vehicle_id
	encounter = encounter_id if (Config.ENCOUNTERS[scenario] as Dictionary).has(encounter_id) \
		else str(Config.DEFAULT_ENCOUNTER[scenario])
	var plan: Dictionary = Config.ENCOUNTERS[scenario][encounter]
	encounter_name = plan["name"]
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
	strength = 0
	turn_damage = 0
	turbo = 0
	guasto = 0
	burn_boost = false
	summons.clear()
	parry_streak = 0
	enemies.clear()
	var members: Array = plan["enemies"]
	for spec: Dictionary in members:
		_add_enemy(spec, enemies.size(), members.size())
	hand.clear()
	discard_pile.clear()
	consumed_pile.clear()
	draw_pile.clear()
	var ids: Array = run_deck if not run_deck.is_empty() else Roster.deck(character, vehicle)
	for id: String in ids:
		draw_pile.append(make_card(id))
	_shuffle(draw_pile)
	logged.emit("Inizia lo scontro contro %s." % encounter_name)
	_start_player_turn()


## Aggiunge un nemico: in corsa lo mette sulla casella libera più vicina a
## quella chiesta. In un gruppo ognuno parte da un punto diverso delle sue
## intenzioni e delle sue mosse da pilota.
func _add_enemy(spec: Dictionary, order: int, group_size: int) -> void:
	var data: Dictionary = Config.ENEMY_TYPES[spec["type"]]
	var intents: Array = data["intents"]
	var drive: Array = data.get("drive", []) if use_speed else []
	var size := int(data.get("size", 1)) if use_speed else 1
	var e := {
		"uid": _next_uid, "type": spec["type"], "name": data["name"], "model": data.get("model", spec["type"]),
		"hp": int(data["hp"]), "max_hp": int(data["hp"]), "block": 0,
		"speed": 0, "lane": 0, "size": size, "impact": int(data.get("impact", Config.COLLISION_DAMAGE)),
		"wide": bool(data.get("wide", false)) and use_speed,
		"fragile": 0, "burn": 0, "fiacco": 0, "strength": 0,
		"intents": intents, "intent_index": order % intents.size() if group_size > 1 else 0,
		"drive": drive, "drive_index": order % drive.size() if group_size > 1 and not drive.is_empty() else 0,
		"target": -1, "lost": 0, "dead": false,
	}
	_next_uid += 1
	enemies.append(e)
	if use_speed:
		_place(enemies.size() - 1, int(spec.get("lane", 1)), int(spec.get("cell", 3)))


## Cerca il posto libero più vicino: prima sullo stesso binario, avanti e
## indietro, poi sugli altri.
func _place(index: int, lane: int, cell: int) -> void:
	var e := enemies[index]
	var size := int(e["size"])
	var lanes: Array[int] = [clampi(lane, 0, Config.LANES - 1)]
	for other in Config.LANES:
		if not lanes.has(other):
			lanes.append(other)
	for l in lanes:
		for step in Config.TRACK_CELLS * 2:
			var at := cell + (step + 1) / 2 * (1 if step % 2 == 1 else -1)
			if at < size - 1 or at > Config.TRACK_CELLS - 1:
				continue
			e["lane"] = l
			e["speed"] = at
			if _collisions(index).is_empty():
				return
	# Non c'è posto (non succede con gli scontri previsti): resta dov'è.
	e["lane"] = lanes[0]
	e["speed"] = clampi(cell, size - 1, Config.TRACK_CELLS - 1)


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


## Fin dove un nemico si spinge da solo: il limite più basso tra il tratto
## attuale e il prossimo, così frena prima di arrivarci.
func speed_cap() -> int:
	var cap := NO_CAP
	for segment: Dictionary in [current_segment(), next_segment()]:
		if int(segment["limit"]) >= 0:
			cap = mini(cap, int(segment["limit"]))
	return cap


func is_alive(index: int) -> bool:
	return index >= 0 and index < enemies.size() and int(enemies[index]["hp"]) > 0


## Gli indici dei nemici ancora in piedi.
func alive_enemies() -> Array[int]:
	var out: Array[int] = []
	for i in enemies.size():
		if is_alive(i):
			out.append(i)
	return out


## La mossa da pilota che il nemico farà in questo turno, o {} se non guida.
func current_drive(index: int) -> Dictionary:
	var drive: Array = enemies[index]["drive"]
	if drive.is_empty():
		return {}
	return drive[int(enemies[index]["drive_index"]) % drive.size()]


func current_intent(index: int) -> Dictionary:
	var intents: Array = enemies[index]["intents"]
	return intents[int(enemies[index]["intent_index"]) % intents.size()]


## Danno di un colpo del nemico, compresi Forza e velocità.
func enemy_attack_damage(index: int, intent: Dictionary) -> int:
	var e := enemies[index]
	var bonus := int(e["speed"]) * Config.ENEMY_DAMAGE_PER_SPEED if use_speed else 0
	var damage := int(intent["amount"]) + bonus + int(e["strength"])
	if int(e["fiacco"]) > 0:
		damage = int(floorf(damage * Config.FIACCO_MULTIPLIER))
	return damage


## Nome della creatura puntata dal prossimo attacco, oppure "" per il giocatore.
func intent_target_name(index: int) -> String:
	var summon := _summon_by_uid(int(enemies[index]["target"]))
	return "" if summon.is_empty() else str(summon["name"])


## Danno che si subirebbe a fine turno con la velocità attuale.
func overspeed_damage() -> int:
	return _overspeed(speed)


## Danno che il nemico subirà all'inizio del suo turno se resta a questa
## velocità.
func enemy_overspeed_damage(index: int) -> int:
	return _overspeed(int(enemies[index]["speed"]))


## Una copia dello scontro, da far andare avanti senza toccare questo: nessuno
## ascolta i suoi segnali, e il caso le riserva le stesse sorprese.
func copy() -> RefCounted:
	var twin: RefCounted = (get_script() as GDScript).new()
	for property: Dictionary in get_property_list():
		var key: String = property["name"]
		if not (int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) or key == "rng":
			continue
		var value: Variant = get(key)
		if value is Array:
			# assign tiene il tipo degli elementi dell'array di arrivo.
			(twin.get(key) as Array).assign((value as Array).duplicate(true))
		elif value is Dictionary:
			twin.set(key, (value as Dictionary).duplicate(true))
		else:
			twin.set(key, value)
	twin.rng.seed = rng.seed
	twin.rng.state = rng.state
	return twin


## Cosa faranno i nemici sui binari se il turno finisse adesso, uno per
## nemico: "steps" le caselle di cui si sposterà nel suo turno (negative
## all'indietro), "switch" se cambierà binario, "jump" se ci arriverà con un
## salto, "hits" se la sua mossa ti colpirà (anche contro lo scudo), "pay" il
## danno che pagherà per la troppa velocità. Si gioca il loro turno su una
## copia, così quello che si annuncia è quello che succede.
func preview_enemies() -> Array[Dictionary]:
	var plans: Array[Dictionary] = []
	for i in enemies.size():
		plans.append({"steps": 0, "switch": false, "jump": false, "hits": false, "pay": 0})
	if not use_speed or finished:
		return plans
	var twin := copy()
	# La mossa si annuncia anche se il giocatore non arriverà a vederla.
	twin.player_hp = PREVIEW_HP
	twin._end_player_turn()
	for i in enemies.size():
		if twin.alive_enemies().is_empty():
			break
		if not twin.is_alive(i):
			continue
		var plan := plans[i]
		var from: int = twin.enemies[i]["speed"]
		# Prima brucia, poi paga il limite: chi ne muore non fa altro.
		var left: int = int(twin.enemies[i]["hp"]) - int(twin.enemies[i]["burn"])
		plan["pay"] = twin.enemy_overspeed_damage(i) if left > 0 else 0
		if left > int(plan["pay"]):
			var drive: String = twin.current_drive(i).get("type", "")
			plan["switch"] = drive == "switch" and not is_wide(i)
			plan["jump"] = drive == "jump"
		var on_hit := func(_lost: int, kind: String, _speed_loss: int) -> void:
			if kind == "ram":
				plan["hits"] = true
		twin.player_hit.connect(on_hit)
		twin._enemy_turn(i)
		twin.player_hit.disconnect(on_hit)
		plan["steps"] = int(twin.enemies[i]["speed"]) - from
	return plans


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
	# Uno scarico vuole almeno un punto da bruciare: a velocità zero, o con
	# un altro mezzo attaccato dietro, è spento.
	if use_speed:
		for effect: Dictionary in CardDB.face(card["id"], scenario)["effects"]:
			if effect["type"] == "brake" and brake_amount(effect) <= 0:
				return false
	# E una che vale solo sullo stesso binario vuole un nemico lì.
	if use_speed and CardDB.needs_same_lane(card["id"], scenario) and not same_lane():
		return false
	return energy >= card_cost(card)


## Quanta velocità brucerebbe adesso uno scarico: fino al suo tetto, ma senza
## arretrare addosso a chi sta dietro.
func brake_amount(effect: Dictionary) -> int:
	return mini(int(effect["max"]), _room_behind(PLAYER)) if use_speed else 0


## Le righe di una carta in mano coi numeri di adesso, se dipendono dalla
## velocità; vuoto se vale la regola scritta sulla carta. Contano la velocità
## che la carta stessa dà, la Forza, i danni in più del turno e lo scudo
## dell'oggetto; non contano lo stato del bersaglio né gli scontri.
func live_lines(hand_index: int) -> Array[String]:
	var none: Array[String] = []
	if not use_speed or hand_index < 0 or hand_index >= hand.size():
		return none
	var lines: Array[String] = []
	var depends := false
	var pace := speed
	var extra := strength + turn_damage
	for effect: Dictionary in CardDB.face(hand[hand_index]["id"], scenario)["effects"]:
		var per_speed := int(effect.get("per_speed", 0))
		match effect["type"]:
			"brake":
				var burned := brake_amount(effect)
				if burned <= 0:
					return none
				depends = true
				pace -= burned
				lines.append("Freni %d" % burned)
				if effect.has("damage_per"):
					lines.append("%d danni" % (burned * int(effect["damage_per"]) + extra))
				if effect.has("block_per"):
					lines.append("%d scudo" % (burned * int(effect["block_per"]) + _ats_block(burned)))
				if effect.has("turbo_bonus"):
					lines.append("Turbo %d" % (burned + int(effect["turbo_bonus"])))
				continue
			"speed":
				pace = clampi(pace + int(effect["amount"]), 0, Config.TRACK_CELLS - 1)
			"turn_damage":
				extra += int(effect["amount"])
		if per_speed == 0:
			lines.append_array(CardDB.effect_lines([effect]))
			continue
		depends = true
		var now := effect.duplicate()
		now.erase("per_speed")
		now["amount"] = int(effect["amount"]) + per_speed * pace + (extra if effect["type"] == "damage" else 0)
		lines.append_array(CardDB.effect_lines([now]))
	return lines if depends else none


## Vero se la carta colpisce un nemico solo e ce n'è più d'uno da scegliere.
func needs_target(hand_index: int) -> bool:
	if hand_index < 0 or hand_index >= hand.size():
		return false
	if not CardDB.is_targeted(hand[hand_index]["id"], scenario):
		return false
	var choices := 0
	for i in alive_enemies():
		if can_target(hand_index, i):
			choices += 1
	return choices > 1


## Vero se quel nemico può essere il bersaglio della carta.
func can_target(hand_index: int, index: int) -> bool:
	if not is_alive(index) or hand_index < 0 or hand_index >= hand.size():
		return false
	if use_speed and CardDB.needs_same_lane(hand[hand_index]["id"], scenario):
		return same_lane_as(index)
	return true


## Il bersaglio di chi non ne sceglie uno: il primo che va bene.
func default_target(hand_index: int) -> int:
	for i in alive_enemies():
		if can_target(hand_index, i):
			return i
	var alive := alive_enemies()
	return alive[0] if not alive.is_empty() else -1


## Oggetto di Junking in corsa: attivare subito un pezzo montato.
func can_activate_summon(index: int) -> bool:
	return (not finished and use_speed and character == "junking" and not summon_activated
		and index >= 0 and index < summons.size() and energy >= Config.JUNKING_ACTIVATE_COST)


# --- Binari -----------------------------------------------------------------
# Sui binari stanno il giocatore (PLAYER) e i nemici vivi (il loro indice).
# Le regole valgono per tutti allo stesso modo, anche tra nemici.

## Vero se almeno un nemico corre sul tuo binario.
func same_lane() -> bool:
	if not use_speed:
		return false
	for i in alive_enemies():
		if same_lane_as(i):
			return true
	return false


func same_lane_as(index: int) -> bool:
	return use_speed and is_alive(index) and _on_lane(index, player_lane)


## La casella più indietro occupata dal nemico: il muso è la sua velocità.
func enemy_rear(index: int) -> int:
	return int(enemies[index]["speed"]) - int(enemies[index]["size"]) + 1


## Vero se il nemico occupa quella casella (su qualunque binario sia).
func enemy_covers(index: int, cell: int) -> bool:
	return cell >= enemy_rear(index) and cell <= int(enemies[index]["speed"])


func _cell(u: int) -> int:
	return speed if u == PLAYER else int(enemies[u]["speed"])


func _set_cell(u: int, value: int) -> void:
	if u == PLAYER:
		speed = value
	else:
		enemies[u]["speed"] = value


func _lane(u: int) -> int:
	return player_lane if u == PLAYER else int(enemies[u]["lane"])


func _set_lane(u: int, value: int) -> void:
	if u == PLAYER:
		player_lane = value
	else:
		enemies[u]["lane"] = value


func _size(u: int) -> int:
	return player_size if u == PLAYER else int(enemies[u]["size"])


func _rear(u: int) -> int:
	return _cell(u) - _size(u) + 1


func _impact(u: int) -> int:
	return player_impact if u == PLAYER else int(enemies[u]["impact"])


func _unit_alive(u: int) -> bool:
	return player_hp > 0 if u == PLAYER else is_alive(u)


func _unit_name(u: int) -> String:
	return "il tuo mezzo" if u == PLAYER else str(enemies[u]["name"])


## Chi è sui binari: il giocatore e i nemici vivi.
func _units() -> Array[int]:
	var out: Array[int] = []
	if _airborne != PLAYER:
		out.append(PLAYER)
	for i in alive_enemies():
		if i != _airborne:
			out.append(i)
	return out


## Vero se il nemico sta a cavallo di tutti i binari (il ragno a muro).
func is_wide(index: int) -> bool:
	return index >= 0 and index < enemies.size() and bool(enemies[index].get("wide", false))


func _wide(u: int) -> bool:
	return u != PLAYER and is_wide(u)


## Vero se u corre su quel binario: chi è a cavallo di tutti, su ognuno.
func _on_lane(u: int, lane: int) -> bool:
	return _wide(u) or _lane(u) == lane


## I binari su cui sta u.
func _lanes_of(u: int) -> Array[int]:
	var out: Array[int] = []
	for lane in Config.LANES:
		if _on_lane(u, lane):
			out.append(lane)
	return out


## Chi occupa quella casella di quel binario, oppure NOBODY.
func _occupant(lane: int, cell: int, exclude: int) -> int:
	for v in _units():
		if v != exclude and _on_lane(v, lane) and cell >= _rear(v) and cell <= _cell(v):
			return v
	return NOBODY


## Chi, su quel binario, sta nelle caselle occupate da u.
func _overlapping(u: int, lane: int) -> Array[int]:
	var out: Array[int] = []
	for v in _units():
		if v != u and _on_lane(v, lane) and _rear(v) <= _cell(u) and _cell(v) >= _rear(u):
			out.append(v)
	return out


## Chi sta nelle caselle di u, su uno qualunque dei suoi binari.
func _collisions(u: int) -> Array[int]:
	var out: Array[int] = []
	for lane in _lanes_of(u):
		for v in _overlapping(u, lane):
			if not out.has(v):
				out.append(v)
	return out


## Chi sta subito davanti a u, su uno qualunque dei suoi binari.
func _ahead(u: int) -> Array[int]:
	var out: Array[int] = []
	for lane in _lanes_of(u):
		var v := _occupant(lane, _cell(u) + 1, u)
		if v != NOBODY and not out.has(v):
			out.append(v)
	return out


## Lo scontro è deciso: il giocatore è a terra o non resta nessun nemico.
func _over() -> bool:
	return player_hp <= 0 or alive_enemies().is_empty()


## Avanza di "amount" caselle, una alla volta. Chi ha davanti un altro mezzo
## sullo stesso binario lo tampona: gli fa danno e lo spinge avanti, e
## avanzano entrambi. Chi è già sulla prima casella non può avanzare: sono
## tutti gli altri a scivolare indietro, e chi è già in fondo prende danno.
func _advance(u: int, amount: int) -> void:
	var last := Config.TRACK_CELLS - 1
	for i in amount:
		if _over() or not _unit_alive(u):
			return
		if _cell(u) >= last:
			for v in _units():
				if v != u:
					_slide_back(v)
			continue
		# Chi è a cavallo dei binari può averne davanti più d'uno: li urta tutti.
		var ahead := _ahead(u)
		if not ahead.is_empty():
			for v in ahead:
				_ram(u, v)
				if _over() or not _unit_alive(u):
					return
				if _unit_alive(v):
					_advance(v, 1)
				if _over() or not _unit_alive(u):
					return
			if not _ahead(u).is_empty():
				continue  # gli altri non si sono potuti spostare
		_set_cell(u, _cell(u) + 1)


## Uno davanti accelera dal bordo: questo scivola indietro di una casella. Se
## è già sull'ultima, viene seminato e prende danno.
func _slide_back(u: int) -> void:
	if not _unit_alive(u):
		return
	if _rear(u) > 0:
		if u == PLAYER:
			_lose_speed(1)
		else:
			_enemy_back(u, 1)
		return
	if u == PLAYER:
		player_hp = maxi(0, player_hp - Config.EDGE_DAMAGE)
		player_hit.emit(Config.EDGE_DAMAGE, "edge", 0)
		logged.emit("Sei in fondo e non puoi arretrare: subisci %d danni." % Config.EDGE_DAMAGE)
	else:
		logged.emit("%s è in fondo e non può arretrare: subisce %d danni." % [enemies[u]["name"], Config.EDGE_DAMAGE])
		noted.emit("Seminato!", "enemy", u)
		_hurt_enemy(u, Config.EDGE_DAMAGE, 0)


## Quante caselle può arretrare senza finire addosso a chi gli sta dietro.
func _room_behind(u: int) -> int:
	var room := _rear(u)
	for v in _units():
		if v == u or _cell(v) >= _rear(u):
			continue
		for lane in _lanes_of(u):
			if _on_lane(v, lane):
				room = mini(room, _rear(u) - _cell(v) - 1)
	return maxi(0, room)


## Il nemico arretra, senza superare chi gli sta dietro sul suo binario.
func _enemy_back(index: int, amount: int) -> int:
	var lost := mini(amount, _room_behind(index))
	enemies[index]["speed"] = int(enemies[index]["speed"]) - lost
	return lost


## Scontro: chi viene colpito subisce il danno pieno, chi colpisce una parte.
## Lo scudo assorbe entrambi. Il danno è l'urto di chi colpisce.
func _ram(by: int, victim: int) -> void:
	var impact := _impact(by)
	var recoil := maxi(1, int(roundf(impact * Config.COLLISION_RECOIL)))
	if by == PLAYER:
		noted.emit("Scontro!", "enemy", victim)
		logged.emit("Ti scontri con %s." % _unit_name(victim))
	elif victim == PLAYER:
		logged.emit("%s ti viene addosso." % _unit_name(by))
	else:
		noted.emit("Scontro!", "enemy", victim)
		logged.emit("%s urta %s." % [_unit_name(by), _unit_name(victim)])
	_collision_hit(victim, impact)
	_collision_hit(by, recoil)


func _collision_hit(u: int, amount: int) -> void:
	if not _unit_alive(u):
		return
	if u == PLAYER:
		var absorbed := mini(player_block, amount)
		player_block -= absorbed
		if absorbed > 0:
			burn_boost = true
		player_hp = maxi(0, player_hp - (amount - absorbed))
		player_hit.emit(amount - absorbed, "ram", 0)
	else:
		var absorbed := mini(int(enemies[u]["block"]), amount)
		enemies[u]["block"] = int(enemies[u]["block"]) - absorbed
		_hurt_enemy(u, amount - absorbed, absorbed)


## Cambio di binario. Se le caselle d'arrivo sono occupate c'è uno scontro di
## fianco con chi ci sta. Chi colpisce resta sul suo binario, a meno che sia
## più grosso: in quel caso spinge via l'altro e prende il posto. Chi viene
## spinto e non ha un binario libero dove andare sbatte contro il muro: prende
## danno come chi finisce oltre il fondo e perde 1 velocità.
func _switch(u: int, target: int) -> void:
	if _wide(u):
		return  # sta già su tutti i binari
	var from := _lane(u)
	var hits := _overlapping(u, target)
	if hits.is_empty():
		_set_lane(u, target)
		if u == PLAYER:
			logged.emit("Cambi binario.")
		else:
			logged.emit("%s cambia binario." % _unit_name(u))
			noted.emit("Cambia binario", "enemy", u)
		return
	for v in hits:
		_ram(u, v)
		if _over() or not _unit_alive(u):
			return
		if not _unit_alive(v) or _size(u) <= _size(v) or _wide(v):
			continue  # pari o più piccolo (o un muro): lo scontro c'è, ma resta dov'è
		var beyond := target + (target - from)
		if beyond >= 0 and beyond < Config.LANES and _overlapping(v, beyond).is_empty():
			_set_lane(v, beyond)
		else:
			_wall_slam(v)
			if _over() or not _unit_alive(u):
				return
	if _overlapping(u, target).is_empty():
		_set_lane(u, target)


## Spinto contro il muro: danno come oltre il fondo, e 1 velocità in meno.
func _wall_slam(u: int) -> void:
	if u == PLAYER:
		player_hp = maxi(0, player_hp - Config.EDGE_DAMAGE)
		player_hit.emit(Config.EDGE_DAMAGE, "wall", 0)
		logged.emit("Finisci contro il muro: subisci %d danni." % Config.EDGE_DAMAGE)
	else:
		noted.emit("Contro il muro!", "enemy", u)
		_hurt_enemy(u, Config.EDGE_DAMAGE, 0)
	if _unit_alive(u):
		_slide_back(u)


# --- Azioni del giocatore --------------------------------------------------

## Gioca una carta. "target" è il nemico scelto; -1 lo sceglie da solo (serve
## quando i nemici sono uno solo, o alle prove).
func play_card(hand_index: int, target: int = -1) -> bool:
	if not can_play(hand_index):
		return false
	if not can_target(hand_index, target):
		target = default_target(hand_index)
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

	_clear_lost()
	_apply_effects(face["effects"], target)
	_end_action(CardDB.get_card(id)["owner"])
	if consumed:
		_on_consumed()

	if alive_enemies().is_empty():
		_finish(true)
	elif player_hp <= 0:
		_finish(false)  # uno scontro voluto da te può esserti fatale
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
	if alive_enemies().is_empty():
		_finish(true)
	changed.emit()
	return true


func end_turn() -> void:
	if finished:
		return
	_end_player_turn()
	if alive_enemies().is_empty():
		_finish(true)
		changed.emit()
		return
	if player_hp <= 0:
		_finish(false)
		changed.emit()
		return
	for i in enemies.size():
		if not is_alive(i):
			continue
		_enemy_turn(i)
		if _over():
			break
	if alive_enemies().is_empty():
		_finish(true)
		changed.emit()
		return
	if player_hp <= 0:
		_finish(false)
		changed.emit()
		return
	_start_player_turn()
	# L'accelerata di inizio turno può seminare l'ultimo nemico.
	if not finished and _over():
		_finish(alive_enemies().is_empty())
		changed.emit()


## Quello che succede prima che tocchi ai nemici: agiscono le evocazioni, si
## paga il limite, la mano va negli scarti.
func _end_player_turn() -> void:
	for summon: Dictionary in summons.duplicate():
		_summon_acts(summon)
		if alive_enemies().is_empty():
			return
	_apply_speed_limit()
	discard_pile.append_array(hand)
	hand.clear()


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
		_advance(PLAYER, Config.SPEED_PER_TURN)
	_apply_turbo()
	for i in alive_enemies():
		_pick_intent_target(i)
	var segment := current_segment()
	var limit: int = segment["limit"]
	var limit_text := "nessun limite" if limit < 0 else "limite di velocità %d" % limit
	logged.emit("— Turno %d: %s (%s). —" % [turn, segment["name"], limit_text])
	_draw(Config.CARDS_PER_TURN)
	turn_started.emit(turn)
	changed.emit()


## Il bersaglio dell'attacco si decide quando l'intenzione diventa visibile.
func _pick_intent_target(index: int) -> void:
	enemies[index]["target"] = -1
	if use_speed or summons.is_empty() or current_intent(index)["type"] != "attack":
		return
	if rng.randf() < Config.CREATURE_TARGET_CHANCE:
		enemies[index]["target"] = summons[rng.randi_range(0, summons.size() - 1)]["uid"]


## Applica gli effetti di una carta. "target" è il nemico scelto per gli
## effetti che ne colpiscono uno solo.
func _apply_effects(effects: Array, target: int) -> void:
	for effect: Dictionary in effects:
		var amount: int = int(effect.get("amount", 0)) + int(effect.get("per_speed", 0)) * speed
		match effect["type"]:
			"damage":
				for i in int(effect.get("hits", 1)):
					if effect.get("all", false):
						for e in alive_enemies():
							_damage_enemy(e, amount + strength + turn_damage)
					else:
						_damage_enemy(target, amount + strength + turn_damage)
			"damage_per_consumed":
				_damage_enemy(target, amount + int(effect["per_consumed"]) * consumed_pile.size() + strength + turn_damage)
			"block":
				player_block += amount
			"speed":
				if use_speed:
					if amount >= 0:
						_advance(PLAYER, amount)
					else:
						_lose_speed(-amount)
			"brake":
				var burned := _lose_speed(brake_amount(effect))
				if effect.has("damage_per") and burned > 0:
					_damage_enemy(target, burned * int(effect["damage_per"]) + strength + turn_damage)
				if effect.has("block_per"):
					player_block += burned * int(effect["block_per"])
				if effect.has("turbo_bonus"):
					turbo += burned + int(effect["turbo_bonus"])
					noted.emit("Turbo %d" % turbo, "player", PLAYER)
			"draw":
				_draw(amount)
			"block_to_damage":
				var converted := int(player_block * float(effect.get("ratio", 1.0)))
				player_block = 0
				if converted > 0:
					_damage_enemy(target, converted)
			"turn_damage":
				turn_damage += amount
			"status":
				match effect["status"]:
					"fragile":
						for e in alive_enemies():
							enemies[e]["fragile"] = int(enemies[e]["fragile"]) + amount
							noted.emit("Fragile %d" % enemies[e]["fragile"], "enemy", e)
					"forza":
						strength += amount
						noted.emit("Forza +%d" % amount, "player", PLAYER)
					"bruciatura":
						if effect.get("same_lane", false) and not same_lane_as(target):
							continue
						_burn_enemy(target, amount)
					"fiacco":
						for e in alive_enemies():
							enemies[e]["fiacco"] = int(enemies[e]["fiacco"]) + amount
							noted.emit("Fiacco %d" % enemies[e]["fiacco"], "enemy", e)
					"turbo":
						turbo += amount
						noted.emit("Turbo %d" % turbo, "player", PLAYER)
					"guasto":
						guasto += amount
						noted.emit("Guasto %d" % guasto, "player", PLAYER)
			"switch":
				if use_speed:
					_switch(PLAYER, (player_lane + 1) % Config.LANES)
			"enemy_speed":
				if use_speed and is_alive(target):
					if amount >= 0:
						_advance(target, amount)
					else:
						_enemy_back(target, -amount)
			"enemy_block_damage":
				if is_alive(target):
					enemies[target]["block"] = maxi(0, int(enemies[target]["block"]) - amount)
		if _over():
			break


## Bruciatura a un nemico. La reliquia di Junking a piedi la rende più forte
## dopo che hai perso scudo per un danno.
func _burn_enemy(index: int, amount: int) -> void:
	if not is_alive(index):
		return
	# Reliquia di Junking a piedi (in corsa vale l'altra faccia).
	if burn_boost and character == "junking" and not use_speed:
		amount += Config.JUNKING_BURN
		burn_boost = false
	enemies[index]["burn"] = int(enemies[index]["burn"]) + amount
	noted.emit("Bruciatura %d" % enemies[index]["burn"], "enemy", index)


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
		_advance(PLAYER, net)
		# Reliquia di Junking in corsa: brucia chi ti corre accanto, sul tuo binario.
		if character == "junking":
			for i in alive_enemies():
				if same_lane_as(i):
					_burn_enemy(i, Config.JUNKING_BURN)
	else:
		# Il Guasto toglie velocità; se non ne hai abbastanza, prendi danno
		# come chi viene spinto oltre il fondo.
		var lost := _lose_speed(-net)
		logged.emit("Guasto: -%d velocità." % lost)
		if lost < -net:
			player_hp = maxi(0, player_hp - Config.EDGE_DAMAGE)
			player_hit.emit(Config.EDGE_DAMAGE, "edge", 0)


func _clear_lost() -> void:
	for e: Dictionary in enemies:
		e["lost"] = 0


## Chiude un'azione del giocatore (una carta o un'evocazione che agisce).
## owner: chi ha portato la carta, oppure "" per le evocazioni.
func _end_action(owner: String) -> void:
	var any := false
	for i in enemies.size():
		var lost := int(enemies[i]["lost"])
		enemies[i]["lost"] = 0
		if lost <= 0:
			continue
		any = true
		if use_speed and is_alive(i):
			# Stesse regole del giocatore: 1 velocità ogni N punti di vita persi.
			_enemy_back(i, ceili(float(lost) / Config.SPEED_LOSS_DAMAGE_STEP))
	# Oggetto del TurboDiesel69: una volta per carta.
	if any and use_speed and vehicle == "turbodiesel69" and owner == vehicle and not _over():
		_advance(PLAYER, Config.TURBO_SPEED_GAIN)
		noted.emit("+%d velocità" % Config.TURBO_SPEED_GAIN, "player", PLAYER)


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
## Sullo stesso binario non si arretra oltre chi sta dietro.
func _lose_speed(amount: int) -> int:
	var lost := mini(amount, _room_behind(PLAYER)) if use_speed else mini(speed, amount)
	if lost <= 0:
		return 0
	speed -= lost
	# Oggetto dell'ATSniffer42b.
	var gained := _ats_block(lost)
	if gained > 0:
		player_block += gained
		noted.emit("+%d scudo" % gained, "player", PLAYER)
	return lost


## Scudo che l'oggetto dell'ATSniffer42b dà per la velocità persa.
func _ats_block(lost: int) -> int:
	return lost * Config.ATS_BLOCK_PER_SPEED_LOST if vehicle == "atsniffer42b" and use_speed else 0


func _summon(card: Dictionary, face: Dictionary) -> void:
	var data: Dictionary = face["summon"]
	var summon := {
		"uid": _next_uid, "card": card, "name": face["name"], "effects": data["effects"],
		"hp": int(data.get("hp", 0)), "max_hp": int(data.get("hp", 0)), "charges": int(data.get("charges", 0)),
	}
	_next_uid += 1
	summons.append(summon)


func _summon_acts(summon: Dictionary) -> void:
	_clear_lost()
	var alive := alive_enemies()
	_apply_effects(summon["effects"], alive[0] if not alive.is_empty() else -1)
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
	for e: Dictionary in enemies:
		if int(e["target"]) == int(summon["uid"]):
			e["target"] = -1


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


## Il turno di un nemico: bruciatura, limite del tratto, frenata, mossa da
## pilota, azione.
func _enemy_turn(index: int) -> void:
	var e := enemies[index]
	var name: String = e["name"]
	# Bruciatura: danno a inizio turno che ignora lo scudo, poi cala di 1.
	var burn := int(e["burn"])
	if burn > 0:
		logged.emit("%s brucia: %d danni." % [name, burn])
		e["burn"] = burn - 1
		_hurt_enemy(index, burn, 0)
		if not is_alive(index):
			return
	# Oltre il limite del tratto paga subito: ce l'ha spinto qualcuno, o non
	# è riuscito a frenare. Se ne muore non agisce.
	var derail := enemy_overspeed_damage(index)
	if derail > 0:
		noted.emit("Troppo veloce!", "enemy", index)
		logged.emit("%s è troppo veloce per il tratto: subisce %d danni." % [name, derail])
		_hurt_enemy(index, derail, 0)
		if not is_alive(index):
			return
	e["block"] = 0
	if use_speed:
		_brake_to_cap(index)
		if turn > 1:
			_advance(index, _room_to_cap(index, Config.SPEED_PER_TURN))
	# Prima la mossa da pilota, poi l'azione del mezzo.
	var drive := current_drive(index)
	_enemy_drives(index, drive)
	if use_speed and is_alive(index):
		# Il salto del ragno può portarlo oltre: frena appena atterrato.
		_brake_to_cap(index)
	if not (e["drive"] as Array).is_empty():
		e["drive_index"] = (int(e["drive_index"]) + 1) % (e["drive"] as Array).size()
	if player_hp <= 0 or not is_alive(index):
		return
	var intent := current_intent(index)
	enemy_acted.emit(index, intent)
	match intent["type"]:
		"attack":
			_enemy_attack(index, intent)
		"block":
			e["block"] = int(e["block"]) + int(intent["amount"])
			logged.emit("%s si difende: %d blocco." % [name, intent["amount"]])
		"buff":
			# Per ora l'unico rinforzo è la Forza: a sé o a tutto il gruppo.
			var who: Array[int] = [index]
			if intent.get("all", false):
				who = alive_enemies()
			for i in who:
				enemies[i]["strength"] = int(enemies[i]["strength"]) + int(intent["amount"])
				noted.emit("Forza +%d" % intent["amount"], "enemy", i)
			logged.emit("%s si rinforza." % name)
		"debuff":
			match str(intent["status"]):
				"guasto":
					if use_speed:
						guasto += int(intent["amount"])
						noted.emit("Guasto %d" % guasto, "player", PLAYER)
						logged.emit("%s ti manda in guasto: Guasto %d." % [name, guasto])
	if int(e["fragile"]) > 0:
		e["fragile"] = int(e["fragile"]) - 1
	if int(e["fiacco"]) > 0:
		e["fiacco"] = int(e["fiacco"]) - 1
	e["intent_index"] = (int(e["intent_index"]) + 1) % (e["intents"] as Array).size()


## Il nemico rallenta fino al tetto, se chi gli sta dietro glielo permette.
func _brake_to_cap(index: int) -> void:
	var excess := int(enemies[index]["speed"]) - speed_cap()
	if excess > 0:
		_enemy_back(index, excess)


## Di "amount" caselle, quante il nemico ne fa senza passare il tetto.
func _room_to_cap(index: int, amount: int) -> int:
	return clampi(speed_cap() - int(enemies[index]["speed"]), 0, amount)


## La mossa da pilota del nemico: accelera, frena o cambia binario.
func _enemy_drives(index: int, drive: Dictionary) -> void:
	if drive.is_empty() or not use_speed:
		return
	var name: String = enemies[index]["name"]
	match drive["type"]:
		"speed":
			var amount: int = drive["amount"]
			if amount >= 0:
				amount = _room_to_cap(index, amount)
				if amount == 0:
					logged.emit("%s tiene la velocità." % name)
					return
				logged.emit("%s accelera." % name)
				_advance(index, amount)
			else:
				logged.emit("%s frena." % name)
				_enemy_back(index, -amount)
		"jump":
			_jump(index, int(drive["amount"]))
		"switch":
			if is_wide(index):
				return
			# Viene sul tuo binario, o se ne va se c'è già.
			var lane := _lane(index)
			var target := player_lane if lane != player_lane else (lane + 1) % Config.LANES
			_switch(index, target)


## Salto: il nemico si stacca da terra e atterra "amount" caselle più avanti
## (o più indietro, se è negativo), scavalcando chi c'è in mezzo. Chi sta
## dove atterra viene schiacciato: prende il suo urto (lo scudo assorbe) e
## arretra di una casella; chi è già in fondo prende anche il danno del fondo.
## Se resta comunque occupato, atterra nella prima casella libera tornando
## verso dove era partito.
func _jump(u: int, amount: int) -> void:
	if amount == 0 or not _unit_alive(u):
		return
	var from := _cell(u)
	var size := _size(u)
	var target := clampi(from + amount, size - 1, Config.TRACK_CELLS - 1)
	if target == from:
		return
	var name := _unit_name(u)
	logged.emit("%s salta %s." % [name, "avanti" if amount > 0 else "indietro"])
	noted.emit("Salta!", "enemy", u)
	_airborne = u
	# Chi sta dove atterra.
	_set_cell(u, target)
	var crushed: Array[int] = []
	for lane in _lanes_of(u):
		for v in _units():
			if _on_lane(v, lane) and _rear(v) <= target and _cell(v) >= target - size + 1 and not crushed.has(v):
				crushed.append(v)
	_set_cell(u, from)
	for v in crushed:
		if _over():
			break
		if v == PLAYER:
			logged.emit("%s ti piomba addosso." % name)
		else:
			noted.emit("Schiacciato!", "enemy", v)
			logged.emit("%s piomba su %s." % [name, _unit_name(v)])
		_collision_hit(v, _impact(u))
		if _unit_alive(v):
			_slide_back(v)
	_airborne = NOBODY
	if _over() or not _unit_alive(u):
		return
	# Atterra: dove voleva, o il più vicino possibile tornando indietro.
	var step := -1 if target > from else 1
	var landing := from
	var at := target
	while at != from:
		_set_cell(u, at)
		if _collisions(u).is_empty():
			landing = at
			break
		at += step
	_set_cell(u, landing)
	if landing != from:
		enemy_jumped.emit(u, from, landing)


func _enemy_attack(index: int, intent: Dictionary) -> void:
	var e := enemies[index]
	var lost_hp := 0
	var damage := enemy_attack_damage(index, intent)
	for i in int(intent.get("hits", 1)):
		var target := _summon_by_uid(int(e["target"]))
		if not target.is_empty():
			target["hp"] = int(target["hp"]) - damage
			logged.emit("%s colpisce %s: %d danni." % [e["name"], target["name"], damage])
			if int(target["hp"]) <= 0:
				logged.emit("  %s è distrutto." % target["name"])
				noted.emit("%s distrutto" % target["name"], "player", PLAYER)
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
	var text := "%s attacca: perdi %d vita" % [e["name"], lost_hp]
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
	noted.emit("%s para il colpo!" % saviour["name"], "player", PLAYER)
	_remove_summon(saviour)
	return true


## Un colpo del giocatore a un nemico: Fragile, scudo, e la vita persa conta
## per il calo di velocità.
func _damage_enemy(index: int, amount: int) -> void:
	if not is_alive(index):
		return
	var e := enemies[index]
	if int(e["fragile"]) > 0:
		amount = ceili(amount * Config.FRAGILE_MULTIPLIER)
	var absorbed := mini(int(e["block"]), amount)
	e["block"] = int(e["block"]) - absorbed
	var lost := mini(int(e["hp"]), amount - absorbed)
	e["lost"] = int(e["lost"]) + lost
	logged.emit("  %d danni a %s%s." % [amount, e["name"], "" if absorbed == 0 else " (%d bloccati)" % absorbed])
	_hurt_enemy(index, amount - absorbed, absorbed)


## Toglie vita a un nemico (lo scudo è già stato contato) e lo avvisa a
## schermo. Se muore lascia i binari.
func _hurt_enemy(index: int, amount: int, absorbed: int) -> void:
	var e := enemies[index]
	if bool(e["dead"]):
		return
	e["hp"] = maxi(0, int(e["hp"]) - maxi(0, amount))
	enemy_hit.emit(index, maxi(0, amount), absorbed)
	if int(e["hp"]) <= 0:
		e["dead"] = true
		e["block"] = 0
		logged.emit("%s è fuori combattimento." % e["name"])
		enemy_died.emit(index)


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
	if finished:
		return
	finished = true
	victory = won
	logged.emit("Vittoria!" if won else "Sconfitta.")
	ended.emit(won)
