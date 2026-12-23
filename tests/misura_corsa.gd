extends SceneTree
## Misura quanto è duro lo scontro in corsa (o a piedi), facendolo giocare al computer in
## tre modi: passando sempre il turno, a caso, con attenzione. Non è una
## prova: non fallisce mai, stampa numeri da confrontare con quelli del
## progetto (docs/superpowers/specs/2026-12-22-corsa-carica-e-scarica-design.md).
##
##   godot --headless --path . --script res://tests/misura_corsa.gd -- junkiddo turbodiesel69
##
## Una coppia per volta: le quattro si possono lanciare insieme. Con "piedi" in
## coda misura gli scontri a piedi, con "boss" quello del fondo dello strato.

const Combat := preload("res://scripts/combat.gd")
const Config := preload("res://scripts/config.gd")
const Roster := preload("res://scripts/roster.gd")

## Partite per ogni scontro e modo di giocare.
const GAMES := 12
## Giocate del turno che il giocatore attento prova prima di scegliere.
const TRIES := 50
## Oltre questi turni la partita è considerata persa.
const MAX_TURNS := 50
const STYLES := ["passa", "a caso", "attento"]

var dice := RandomNumberGenerator.new()
var scenario := "rail"
var encounters: Array = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not Roster.CHARACTERS.has(args[0]) or not Roster.VEHICLES.has(args[1]):
		print("Uso: ... --script res://tests/misura_corsa.gd -- <personaggio> <mezzo> [piedi|boss]")
		print("Personaggi: %s. Mezzi: %s." % [", ".join(Roster.CHARACTERS.keys()), ", ".join(Roster.VEHICLES.keys())])
		quit()
		return
	if args.size() > 2 and args[2] in ["piedi", "boss"]:
		scenario = "foot"
	encounters = (Config.ENCOUNTERS[scenario] as Dictionary).keys()
	encounters.erase(Config.BOSS_ENCOUNTER)
	if args.size() > 2 and args[2] == "boss":
		encounters = [Config.BOSS_ENCOUNTER]
	dice.seed = 5
	for style: String in STYLES:
		_measure(args[0], args[1], style)
	quit()


func _measure(character: String, vehicle: String, style: String) -> void:
	var games := 0
	var wins := 0
	var turns := 0
	var lost := 0
	# La vittoria più comoda: quanta vita restava, in percentuale.
	var easiest := 0
	var limited := 0
	var over := 0
	var by_encounter: Array[String] = []
	for encounter: String in encounters:
		var won := 0
		for n in GAMES:
			var c := Combat.new()
			c.rng.seed = n + 1
			c.start(0, scenario, character, vehicle, -1, encounter)
			while not c.finished and c.turn < MAX_TURNS:
				match style:
					"a caso":
						_play_random(c, 0.0)
					"attento":
						_play_careful(c)
				# Contano tutti i tratti con un limite, anche quello in cui si
				# vince: chi ha già vinto non lo paga.
				if c.use_speed and int(c.current_segment()["limit"]) >= 0:
					limited += 1
				if c.finished:
					break
				if c.overspeed_damage() > 0:
					over += 1
				c.end_turn()
			games += 1
			turns += c.turn
			if c.victory:
				won += 1
				lost += c.player_max_hp - c.player_hp
				easiest = maxi(easiest, 100 * c.player_hp / c.player_max_hp)
		wins += won
		by_encounter.append("%s %d%%" % [encounter, 100 * won / GAMES])
	print("%s + %s, %s: vinte %d%% di %d, turni %.1f, vita persa vincendo %.0f, vita rimasta al massimo %d%%, tratti con limite chiusi oltre %d%%" % [
		character, vehicle, style, 100 * wins / games, games, float(turns) / games, float(lost) / maxi(1, wins), easiest, 100 * over / maxi(1, limited)])
	print("    ", ", ".join(by_encounter))


## Le giocate possibili adesso: [posto in mano, bersaglio].
func _moves(c: Combat) -> Array:
	var out := []
	for i in c.hand.size():
		if not c.can_play(i):
			continue
		if not c.needs_target(i):
			out.append([i, -1])
			continue
		for enemy in c.alive_enemies():
			if c.can_target(i, enemy):
				out.append([i, enemy])
	return out


## Gioca carte a caso finché può, o finché decide di smettere. Rende quello
## che ha giocato.
func _play_random(c: Combat, stop_chance: float) -> Array:
	var played := []
	while not c.finished:
		var moves := _moves(c)
		if moves.is_empty() or dice.randf() < stop_chance:
			break
		var move: Array = moves[dice.randi_range(0, moves.size() - 1)]
		played.append(move)
		c.play_card(move[0], move[1])
	return played


## Prova molte giocate del turno su una copia, guarda come va a finire il
## turno e rifà la migliore. La prima prova è passare senza giocare.
func _play_careful(c: Combat) -> void:
	var best := []
	var best_score := -INF
	for attempt in TRIES:
		var twin: Combat = c.copy()
		var played := _play_random(twin, 0.08) if attempt > 0 else []
		if not twin.finished:
			twin.end_turn()
		var score := _score(twin)
		if score > best_score:
			best_score = score
			best = played
	for move: Array in best:
		c.play_card(move[0], move[1])


func _score(c: Combat) -> float:
	if c.finished:
		return 1000.0 + c.player_hp if c.victory else -1000.0
	var score := float(c.player_hp) + 2.0 * c.speed
	for enemy in c.enemies:
		score -= 0.8 * int(enemy["hp"])
	return score
