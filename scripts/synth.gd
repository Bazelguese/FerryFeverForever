extends RefCounted
## Sintetizzatore a 8 bit: costruisce ogni suono del gioco da una ricetta,
## senza file audio. Le ricette stanno in sound_bank.gd.
##
## Le voci sono quelle delle console degli anni '80:
##   - "pulse": onda quadra, con "duty" 0.125, 0.25 o 0.5 (più è stretta, più
##     il timbro è sottile e nasale);
##   - "tri": onda triangolare a 16 gradini, per i bassi;
##   - "noise": rumore, per colpi, soffi e fruscii ("freq" è la sua grana:
##     bassa = rombo, alta = sibilo);
##   - "metal": rumore a ciclo corto, dal timbro metallico.
## Altezza e volume di una voce cambiano 60 volte al secondo e il volume ha
## solo 16 livelli: è questo a dare il carattere "a gradini".
##
## Una ricetta: {"voices": [voce, ...], "echo": [ritardo, forza, ripetizioni]}.
## Una voce:
##   wave, at (inizio, in secondi), len (durata)
##   note / to_note  nota di partenza e d'arrivo (60 = do centrale), oppure
##   freq / to       la stessa cosa in hertz (per il rumore: la grana)
##   curve           1 = scivola in modo uniforme; <1 = subito; >1 = alla fine
##   duty, vol
##   attack          secondi per arrivare al volume pieno
##   hold            parte della durata (da 0 a 1) tenuta a volume pieno
##   end             volume finale rispetto a quello pieno (0 = si spegne)
##   arp, arp_frames note in più (in semitoni) alternate ogni tot sessantesimi
##   vib, vib_rate   tremolio dell'altezza: semitoni e volte al secondo
##   trem, trem_cycles, trem_phase, trem_shape ("square" = a colpi)
##                   tremolio del volume: quanto, e quante volte nella durata

const RATE := 44100
const FRAMES := 60.0
const LEVELS := 15.0


## Il suono pronto da riprodurre. "loop": si ripete senza stacco.
static func stream(recipe: Dictionary, loop: bool = false) -> AudioStreamWAV:
	var samples := render(recipe, loop)
	var bytes := PackedByteArray()
	bytes.resize(samples.size())
	for i in samples.size():
		bytes[i] = int(roundf(clampf(samples[i], -1.0, 1.0) * 127.0)) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


## I campioni del suono, fra -1 e 1.
static func render(recipe: Dictionary, loop: bool = false) -> PackedFloat32Array:
	var voices: Array = recipe["voices"]
	var length := 0.0
	for voice: Dictionary in voices:
		length = maxf(length, float(voice.get("at", 0.0)) + float(voice["len"]))
	var body := int(roundf(length * RATE))
	var echo: Array = recipe.get("echo", [])
	var tail := 0
	if not echo.is_empty() and not loop:
		tail = int(float(echo[0]) * RATE) * int(echo[2])
	var out := PackedFloat32Array()
	out.resize(body + tail)
	for voice: Dictionary in voices:
		_voice(out, voice, body, loop)
	if tail > 0:
		var dry := out.slice(0, body)
		var step := int(float(echo[0]) * RATE)
		var gain := 1.0
		for repeat in int(echo[2]):
			gain *= float(echo[1])
			var offset := step * (repeat + 1)
			for i in body:
				out[i + offset] += dry[i] * gain
	return out


static func note_hz(note: float) -> float:
	return 440.0 * pow(2.0, (note - 69.0) / 12.0)


static func _hz(voice: Dictionary, note_key: String, hz_key: String, fallback: float) -> float:
	if voice.has(note_key):
		return note_hz(float(voice[note_key]))
	return float(voice.get(hz_key, fallback))


static func _voice(out: PackedFloat32Array, voice: Dictionary, limit: int, loop: bool) -> void:
	var wave: String = voice.get("wave", "pulse")
	var start := int(roundf(float(voice.get("at", 0.0)) * RATE))
	var count := mini(int(roundf(float(voice["len"]) * RATE)), limit - start)
	if count <= 0:
		return
	var seconds := float(count) / RATE
	var from := _hz(voice, "note", "freq", 440.0)
	var to := _hz(voice, "to_note", "to", from)
	var curve := float(voice.get("curve", 1.0))
	var duty := float(voice.get("duty", 0.5))
	var volume := float(voice.get("vol", 1.0))
	var attack := float(voice.get("attack", 0.0))
	var hold := float(voice.get("hold", 0.0))
	var end := float(voice.get("end", 0.0))
	var arp: Array = voice.get("arp", [])
	var arp_frames := int(voice.get("arp_frames", 2))
	var vib := float(voice.get("vib", 0.0))
	var vib_rate := float(voice.get("vib_rate", 6.0))
	var trem := float(voice.get("trem", 0.0))
	var trem_cycles := float(voice.get("trem_cycles", 1.0))
	var trem_phase := float(voice.get("trem_phase", 0.0))
	var trem_square: bool = voice.get("trem_shape", "") == "square"
	var tonal := wave == "pulse" or wave == "tri"
	# In un suono che si ripete, una nota ferma fa un numero intero di cicli:
	# così la fine si attacca all'inizio senza scatto.
	if loop and tonal and is_equal_approx(from, to) and arp.is_empty() and vib == 0.0:
		from = maxf(1.0, roundf(from * seconds)) / seconds
		to = from
	var tap := 6 if wave == "metal" else 1
	var lfsr := 1
	var phase := 0.0
	# Onda quadra senza componente continua: la media resta a zero.
	var high := 2.0 * (1.0 - duty)
	var low := -2.0 * duty
	var per_frame := RATE / FRAMES
	var frames := int(ceilf(count / per_frame))
	for f in frames:
		var a := int(f * per_frame)
		var b := mini(count, int((f + 1) * per_frame))
		var t := float(a) / count
		var time := float(a) / RATE
		var hz := from * pow(to / from, pow(t, curve))
		if not arp.is_empty():
			hz *= pow(2.0, float(arp[(f / arp_frames) % arp.size()]) / 12.0)
		if vib != 0.0:
			hz *= pow(2.0, vib * sin(TAU * vib_rate * time) / 12.0)
		var env := 1.0
		if t > hold and hold < 1.0:
			env = lerpf(1.0, end, (t - hold) / (1.0 - hold))
		if attack > 0.0:
			env *= minf(1.0, time / attack)
		if trem > 0.0:
			var cycle := fposmod(t * trem_cycles + trem_phase, 1.0)
			var open := (1.0 if cycle < 0.5 else 0.0) if trem_square else 0.5 + 0.5 * cos(TAU * cycle)
			env *= 1.0 - trem * (1.0 - open)
		var amp := roundf(env * LEVELS) / LEVELS * volume
		var step := hz / RATE
		if amp <= 0.0:
			# Voce muta in questo sessantesimo: avanza solo la fase.
			phase = fposmod(phase + step * (b - a), 1.0)
			continue
		var at := start + a
		match wave:
			"pulse":
				var up := high * amp
				var down := low * amp
				for i in b - a:
					phase += step
					if phase >= 1.0:
						phase -= 1.0
					out[at + i] += up if phase < duty else down
			"tri":
				for i in b - a:
					phase += step
					if phase >= 1.0:
						phase -= 1.0
					var s := int(phase * 32.0)
					out[at + i] += ((s if s < 16 else 31 - s) / 7.5 - 1.0) * amp
			_:
				for i in b - a:
					phase += step
					while phase >= 1.0:
						phase -= 1.0
						lfsr = (lfsr >> 1) | (((lfsr ^ (lfsr >> tap)) & 1) << 14)
					out[at + i] += amp if lfsr & 1 else -amp
