extends SceneTree
## Prove dei suoni, senza scheda audio: ogni ricetta deve dare un suono vero.
## Uso:  godot --headless --path . --script res://tests/test_sound.gd
##
## Per ascoltarli fuori dal gioco, la variabile d'ambiente FFF_WAV indica una
## cartella in cui salvarli tutti come file .wav.

const Synth := preload("res://scripts/synth.gd")
const Bank := preload("res://scripts/sound_bank.gd")

var failures := 0
var checks := 0


func _init() -> void:
	test_recipes()
	test_loops()
	test_ambiences()
	test_names_used_by_the_game()
	export_wav()
	print("%d controlli, %d falliti" % [checks, failures])
	quit(1 if failures > 0 else 0)


func check(condition: bool, what: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		print("FALLITO: ", what)


## Picco e volume medio (RMS) di un suono.
func measure(samples: PackedFloat32Array) -> Dictionary:
	var peak := 0.0
	var sum := 0.0
	for value in samples:
		peak = maxf(peak, absf(value))
		sum += value * value
	return {"peak": peak, "rms": sqrt(sum / maxf(1.0, samples.size()))}


func test_recipes() -> void:
	var started := Time.get_ticks_msec()
	for sound: String in Bank.SOUNDS:
		var recipe: Dictionary = Bank.SOUNDS[sound]
		var samples := Synth.render(recipe)
		var m := measure(samples)
		check(samples.size() > 0, "%s: è vuoto" % sound)
		check(m["rms"] > 0.005, "%s: non si sente (volume medio %.4f)" % [sound, m["rms"]])
		# Oltre 1 il suono verrebbe tagliato e gracchierebbe.
		check(m["peak"] <= 1.0, "%s: troppo forte, verrebbe tagliato (picco %.2f)" % [sound, m["peak"]])
		check(samples.size() < Synth.RATE * 2, "%s: dura più di due secondi" % sound)
		for voice: Dictionary in recipe["voices"]:
			check(["pulse", "tri", "noise", "metal"].has(voice.get("wave", "pulse")), "%s: voce sconosciuta" % sound)
		var wav := Synth.stream(recipe)
		check(wav.data.size() == samples.size(), "%s: il file ha un'altra lunghezza" % sound)
		check(wav.loop_mode == AudioStreamWAV.LOOP_DISABLED, "%s: un effetto non deve ripetersi" % sound)
	print("Effetti: %d, costruiti in %d ms" % [Bank.SOUNDS.size(), Time.get_ticks_msec() - started])


func test_loops() -> void:
	var started := Time.get_ticks_msec()
	for loop: String in Bank.LOOPS:
		var recipe: Dictionary = Bank.LOOPS[loop]
		var samples := Synth.render(recipe, true)
		var m := measure(samples)
		check(m["rms"] > 0.005, "%s: non si sente" % loop)
		check(m["peak"] <= 1.0, "%s: troppo forte (picco %.2f)" % [loop, m["peak"]])
		var wav := Synth.stream(recipe, true)
		check(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.loop_end == samples.size(), "%s: non si ripete" % loop)
		for voice: Dictionary in recipe["voices"]:
			var seconds := float(voice["len"])
			# Tutte le voci durano quanto il sottofondo, e i tremolii fanno un
			# numero intero di giri: altrimenti alla ripetizione si sente lo stacco.
			check(is_equal_approx(seconds * Synth.RATE, samples.size()), "%s: una voce è più corta del giro" % loop)
			check(float(voice.get("end", 0.0)) == 1.0, "%s: una voce si spegne prima della ripetizione" % loop)
			var cycles := float(voice.get("trem_cycles", 1.0))
			check(is_equal_approx(cycles, roundf(cycles)), "%s: tremolio non intero" % loop)
			# Una nota ferma deve chiudere il giro a fase intera.
			if voice.has("note"):
				var hz := maxf(1.0, roundf(Synth.note_hz(float(voice["note"])) * seconds)) / seconds
				check(is_equal_approx(hz * seconds, roundf(hz * seconds)), "%s: la nota non chiude il giro" % loop)
	print("Sottofondi: %d, costruiti in %d ms" % [Bank.LOOPS.size(), Time.get_ticks_msec() - started])


func test_ambiences() -> void:
	for place: String in Bank.AMBIENCES:
		var here: Dictionary = Bank.AMBIENCES[place]
		for loop: String in here["loops"]:
			check(Bank.LOOPS.has(loop), "ambiente %s: sottofondo sconosciuto %s" % [place, loop])
		for event: Array in here["events"]:
			check(Bank.SOUNDS.has(event[0]), "ambiente %s: rumore sconosciuto %s" % [place, event[0]])
			check(float(event[1]) > 0.0 and float(event[2]) >= float(event[1]), "ambiente %s: attese sbagliate" % place)


## Ogni suono chiesto dal gioco deve esistere, e ogni ambiente pure.
func test_names_used_by_the_game() -> void:
	# Il nome può essere una scelta fra due ("a" if ... else "b"): si prendono
	# tutte le parole fra virgolette della riga.
	var word := RegEx.create_from_string("\"([a-z_]+)\"")
	var condition := RegEx.create_from_string(" if .*? else ")
	var named := RegEx.create_from_string("sound :?= \"([a-z_]+)\"")
	var place := RegEx.create_from_string("Sound\\.ambience\\(\"([a-z_]*)\"")
	var used := {}
	for file in DirAccess.get_files_at("res://scripts"):
		if not file.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string("res://scripts/" + file)
		var found_all := named.search_all(text)
		for line in text.split("\n"):
			if line.contains("Sound.play("):
				found_all.append_array(word.search_all(condition.sub(line, " ", true)))
		for found in found_all:
			used[found.get_string(1)] = true
			check(Bank.SOUNDS.has(found.get_string(1)), "%s chiede un suono che non c'è: %s" % [file, found.get_string(1)])
		for found in place.search_all(text):
			var value := found.get_string(1)
			check(value == "" or Bank.AMBIENCES.has(value), "%s chiede un ambiente che non c'è: %s" % [file, value])
	check(used.size() > 20, "il gioco chiede pochi suoni (%d): la ricerca non funziona?" % used.size())
	# Una ricetta che nessuno usa è un errore di battitura o un avanzo.
	var by_ambience := {}
	for here: Dictionary in Bank.AMBIENCES.values():
		for event: Array in here["events"]:
			by_ambience[event[0]] = true
	for sound: String in Bank.SOUNDS:
		check(used.has(sound) or by_ambience.has(sound), "nessuno usa il suono %s" % sound)


func export_wav() -> void:
	var folder := OS.get_environment("FFF_WAV")
	if folder == "":
		return
	DirAccess.make_dir_recursive_absolute(folder)
	for sound: String in Bank.SOUNDS:
		Synth.stream(Bank.SOUNDS[sound]).save_to_wav(folder.path_join(sound + ".wav"))
	for loop: String in Bank.LOOPS:
		Synth.stream(Bank.LOOPS[loop], true).save_to_wav(folder.path_join("loop_" + loop + ".wav"))
	print("File salvati in ", folder)
