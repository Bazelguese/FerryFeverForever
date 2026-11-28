extends Node
## Tutto l'audio del gioco: effetti e sottofondi d'ambiente.
##
## Non ci sono file audio: all'avvio ogni suono viene costruito dalla sua
## ricetta (sound_bank.gd) col sintetizzatore a 8 bit (synth.gd).
##
## Si usa da qualunque punto, senza aggiungere nulla alla scena:
##   Sound.play("hit")          un effetto
##   Sound.ambience("rail")     il sottofondo: "menu", "map", "rail", "foot",
##                              oppure "" per il silenzio
##   Sound.roll(metri, velocità)  in corsa, a ogni fotogramma
##
## I volumi generali stanno in config.gd.
##
## Per sapere che suono è quello appena sentito: con la variabile d'ambiente
## FFF_SOUND_LOG=1 ogni suono che parte viene scritto nella console col suo nome.

const Synth := preload("res://scripts/synth.gd")
const Bank := preload("res://scripts/sound_bank.gd")
const Config := preload("res://scripts/config.gd")

## Tutto passa di qui: un limitatore tiene a bada i momenti in cui molti
## effetti forti suonano insieme, che altrimenti gracchierebbero.
const MAIN_BUS := "Suono"
const SFX_BUS := "Effetti"
const AMBIENCE_BUS := "Ambiente"
## Quanti effetti possono suonare insieme.
const VOICES := 12
## Secondi per passare da un ambiente all'altro.
const FADE := 0.8
## Metri di binario fra un giunto e l'altro: ogni giunto sono due colpi.
const JOINT := 8.0

## Falso: gli effetti tacciono (l'officina è uno strumento di lavoro).
static var enabled := true
static var logging := OS.get_environment("FFF_SOUND_LOG") != ""

static var _node = null


## Suona un effetto. pitch: altezza (1 = com'è); delay: fra quanti secondi;
## volume: da 0 a 1.
static func play(sound: String, pitch: float = 1.0, delay: float = 0.0, volume: float = 1.0) -> void:
	var node = _instance()
	if node != null and enabled:
		node._request(sound, pitch, delay, volume)


## Cambia il sottofondo, sfumando dal precedente.
static func ambience(place: String) -> void:
	var node = _instance()
	if node != null:
		node._set_ambience(place)


## In corsa: di quanti metri è avanzato il terreno in questo fotogramma, e la
## velocità mostrata dal tachimetro. Fa battere i giunti e salire il motore.
static func roll(advance: float, speed: float) -> void:
	var node = _instance()
	if node != null:
		node._roll(advance, speed)


static func _instance():
	if _node == null or not is_instance_valid(_node):
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null:
			return null
		_node = (load("res://scripts/sound.gd") as GDScript).new()
		_node.name = "Sound"
		# Chi chiama può essere ancora in costruzione: si entra in scena subito dopo.
		tree.root.add_child.call_deferred(_node)
	return _node


# --- Il nodo che suona -----------------------------------------------------

var _streams := {}
var _built := false
var _thread: Thread
var _players: Array[AudioStreamPlayer] = []
var _clock := 0.0
## Effetti in attesa: [quando, nome, altezza, volume, canale].
var _pending: Array = []
var _last := {}
var _last_loud := -10.0

var _place := ""
var _loops := {}
var _levels := {}
## Prossimo istante di ogni rumore sparso dell'ambiente.
var _event_at: Array[float] = []
var _travelled := 0.0
var _moving := 0.0
var _speed := 0.0


func _ready() -> void:
	if _add_bus(MAIN_BUS, 1.0, "Master"):
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index(MAIN_BUS), limiter)
	_add_bus(SFX_BUS, Config.SOUND_VOLUME, MAIN_BUS)
	_add_bus(AMBIENCE_BUS, Config.AMBIENCE_VOLUME, MAIN_BUS)
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_players.append(player)
	for loop: String in Bank.LOOPS:
		var player := AudioStreamPlayer.new()
		player.bus = AMBIENCE_BUS
		add_child(player)
		_loops[loop] = player
		_levels[loop] = 0.0
	# Costruire i suoni richiede un momento: lo si fa in disparte, senza
	# fermare il gioco. Finché non sono pronti, semplicemente non suona nulla.
	_thread = Thread.new()
	_thread.start(_build)


func _exit_tree() -> void:
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()


## Aggiunge un canale che versa in "into". Falso se c'era già.
func _add_bus(bus: String, volume: float, into: String) -> bool:
	if AudioServer.get_bus_index(bus) >= 0:
		return false
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, into)
	AudioServer.set_bus_volume_db(index, linear_to_db(volume))
	return true


func _build() -> void:
	var streams := {}
	for sound: String in Bank.SOUNDS:
		streams[sound] = Synth.stream(Bank.SOUNDS[sound])
	for loop: String in Bank.LOOPS:
		streams[loop] = Synth.stream(Bank.LOOPS[loop], true)
	_on_built.call_deferred(streams)


func _on_built(streams: Dictionary) -> void:
	_thread.wait_to_finish()
	_streams = streams
	for loop: String in _loops:
		(_loops[loop] as AudioStreamPlayer).stream = streams[loop]
	_pending.clear()
	_built = true


## bus: i rumori che fanno parte dell'ambiente (i giunti del binario, le gocce)
## suonano col volume dell'ambiente e non coprono i suoni di contorno.
func _request(sound: String, pitch: float, delay: float, volume: float, bus: String = SFX_BUS) -> void:
	if not Bank.SOUNDS.has(sound):
		push_warning("Suono sconosciuto: %s" % sound)
		return
	var recipe: Dictionary = Bank.SOUNDS[sound]
	var at := _clock + maxf(0.0, delay)
	if recipe.get("shy", false):
		if at < _last_loud + 0.12:
			return
	else:
		var gap := float(recipe.get("gap", 0.0))
		if gap > 0.0 and _last.has(sound) and at < float(_last[sound]) + gap:
			at = float(_last[sound]) + gap
		_last[sound] = at
		if bus == SFX_BUS:
			_last_loud = maxf(_last_loud, at)
	_pending.append([at, sound, pitch, volume, bus])


func _process(delta: float) -> void:
	_clock += delta
	if not _built:
		return
	var i := 0
	while i < _pending.size():
		var entry: Array = _pending[i]
		if float(entry[0]) <= _clock:
			_pending.remove_at(i)
			_fire(entry[1], entry[2], entry[3], entry[4])
		else:
			i += 1
	_update_ambience(delta)


func _fire(sound: String, pitch: float, volume: float, bus: String) -> void:
	var recipe: Dictionary = Bank.SOUNDS[sound]
	# Il primo riproduttore libero; se sono tutti occupati, quello che ha
	# cominciato da più tempo.
	var chosen := _players[0]
	var oldest := -1.0
	for player in _players:
		if not player.playing:
			chosen = player
			break
		if player.get_playback_position() > oldest:
			oldest = player.get_playback_position()
			chosen = player
	if logging:
		print("suono %8.2f  %-12s %s" % [_clock, sound, "(ambiente)" if bus == AMBIENCE_BUS else ""])
	var vary := float(recipe.get("vary", 0.0))
	chosen.bus = bus
	chosen.stream = _streams[sound]
	chosen.pitch_scale = maxf(0.05, pitch * (1.0 + randf_range(-vary, vary)))
	chosen.volume_db = linear_to_db(maxf(0.001, volume * float(recipe.get("vol", 1.0))))
	chosen.play()


# --- Ambiente --------------------------------------------------------------

func _set_ambience(place: String) -> void:
	if place == _place:
		return
	_place = place
	_travelled = 0.0
	_moving = 0.0
	_speed = 0.0
	_event_at.clear()
	var events: Array = Bank.AMBIENCES.get(place, {}).get("events", [])
	for event: Array in events:
		# Il primo arriva presto, perché il posto si faccia sentire subito.
		_event_at.append(_clock + randf_range(float(event[1]), float(event[2])) * 0.4)


func _roll(advance: float, speed: float) -> void:
	_speed = speed
	_moving = 1.0 if advance > 0.0 else 0.0
	if _place != "rail" or not _built:
		return
	_travelled += advance
	if _travelled >= JOINT:
		_travelled = fmod(_travelled, JOINT)
		# I due assi passano sul giunto uno dopo l'altro: più vicini se si corre.
		_request("clack", 1.0, 0.0, 1.0, AMBIENCE_BUS)
		_request("clack", 0.92, clampf(0.16 - speed * 0.012, 0.07, 0.16), 0.85, AMBIENCE_BUS)


func _update_ambience(delta: float) -> void:
	var here: Dictionary = Bank.AMBIENCES.get(_place, {})
	var wanted: Dictionary = here.get("loops", {})
	var on_rail: bool = here.get("rail", false)
	for loop: String in _loops:
		var player: AudioStreamPlayer = _loops[loop]
		var target := float(wanted.get(loop, 0.0))
		if on_rail and loop == "engine":
			# Il motore sale di tono con la velocità.
			player.pitch_scale = clampf(0.85 + _speed * 0.07, 0.85, 1.8)
			target *= 0.8 + minf(0.2, _speed * 0.04)
		elif on_rail and loop == "rumble":
			# Le ruote si sentono solo se il mezzo va.
			player.pitch_scale = clampf(0.9 + _speed * 0.05, 0.9, 1.5)
			target *= _moving * minf(1.0, 0.55 + _speed * 0.09)
		else:
			player.pitch_scale = 1.0
		var level := move_toward(float(_levels[loop]), target, delta / FADE)
		_levels[loop] = level
		if level > 0.001:
			player.volume_db = linear_to_db(level)
			if not player.playing:
				player.play()
		elif player.playing:
			player.stop()
	var events: Array = here.get("events", [])
	for i in mini(events.size(), _event_at.size()):
		if _clock >= _event_at[i]:
			var event: Array = events[i]
			_event_at[i] = _clock + randf_range(float(event[1]), float(event[2]))
			_fire(event[0], 1.0, float(event[3]), AMBIENCE_BUS)
