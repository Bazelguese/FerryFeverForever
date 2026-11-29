extends RefCounted
## Le ricette di tutti i suoni del gioco. Come si scrive una ricetta è spiegato
## in synth.gd; chi le suona è sound.gd.
##
## ATTENZIONE: sono una prima proposta, da ascoltare e correggere. Si cambiano
## qui e da nessun'altra parte.
##
## Oltre alle voci, un effetto può avere:
##   vol   volume con cui viene suonato (1 se manca)
##   vary  di quanto cambia a caso l'altezza ogni volta (0.05 = 5%)
##   gap   distanza minima, in secondi, fra due ripetizioni: se lo stesso suono
##         è chiesto due volte insieme, il secondo aspetta
##   shy   vero per i suoni di contorno (puntatore sopra un pulsante): tacciono
##         se nello stesso momento sta suonando altro

# --- Effetti ---------------------------------------------------------------
const SOUNDS := {
	# Interfaccia.
	"hover": {"shy": true, "voices": [
		{"wave": "pulse", "duty": 0.125, "note": 84, "len": 0.025, "vol": 0.16, "end": 0.5}]},
	"click": {"voices": [
		{"wave": "pulse", "duty": 0.25, "note": 76, "len": 0.035, "vol": 0.32, "end": 0.7},
		{"wave": "pulse", "duty": 0.25, "note": 83, "at": 0.035, "len": 0.06, "vol": 0.32}]},
	"close": {"voices": [
		{"wave": "pulse", "duty": 0.25, "note": 79, "len": 0.035, "vol": 0.32, "end": 0.7},
		{"wave": "pulse", "duty": 0.25, "note": 72, "at": 0.035, "len": 0.07, "vol": 0.32}]},
	"denied": {"gap": 0.2, "voices": [
		{"wave": "pulse", "duty": 0.5, "note": 46, "len": 0.06, "vol": 0.4, "end": 1.0},
		{"wave": "pulse", "duty": 0.5, "note": 44, "at": 0.09, "len": 0.1, "vol": 0.4, "end": 0.5}]},
	"switch": {"voices": [
		{"wave": "pulse", "duty": 0.25, "note": 69, "to_note": 76, "len": 0.07, "vol": 0.3, "end": 0.6}]},
	"thud": {"vary": 0.06, "voices": [
		{"wave": "noise", "freq": 900, "to": 220, "len": 0.08, "vol": 0.3},
		{"wave": "tri", "note": 45, "to_note": 30, "len": 0.12, "vol": 0.6}]},
	"page": {"voices": [
		{"wave": "noise", "freq": 1800, "to": 7000, "len": 0.09, "vol": 0.26, "hold": 0.4}]},
	"confirm": {"voices": [
		{"wave": "pulse", "duty": 0.25, "note": 60, "len": 0.05, "vol": 0.3, "end": 0.8},
		{"wave": "pulse", "duty": 0.25, "note": 64, "at": 0.05, "len": 0.05, "vol": 0.3, "end": 0.8},
		{"wave": "pulse", "duty": 0.25, "note": 67, "at": 0.10, "len": 0.05, "vol": 0.3, "end": 0.8},
		{"wave": "pulse", "duty": 0.25, "note": 72, "at": 0.15, "len": 0.2, "vol": 0.3, "hold": 0.3},
		{"wave": "tri", "note": 48, "len": 0.35, "vol": 0.5, "hold": 0.6}]},
	"notice": {"voices": [
		{"wave": "tri", "note": 67, "len": 0.08, "vol": 0.6, "end": 0.8},
		{"wave": "tri", "note": 72, "at": 0.08, "len": 0.2, "vol": 0.6},
		{"wave": "pulse", "duty": 0.125, "note": 84, "at": 0.08, "len": 0.1, "vol": 0.1}]},

	# Mappa.
	"node_hover": {"shy": true, "voices": [
		{"wave": "tri", "note": 76, "len": 0.04, "vol": 0.5, "end": 0.4}]},
	"clack": {"vary": 0.05, "voices": [
		{"wave": "metal", "freq": 2600, "len": 0.03, "vol": 0.3},
		{"wave": "tri", "note": 43, "to_note": 36, "len": 0.05, "vol": 0.5}]},
	"arrive": {"voices": [
		{"wave": "pulse", "duty": 0.125, "note": 90, "to_note": 86, "len": 0.14, "vol": 0.12, "hold": 0.5},
		{"wave": "noise", "freq": 700, "to": 250, "at": 0.12, "len": 0.08, "vol": 0.35},
		{"wave": "tri", "note": 43, "to_note": 31, "at": 0.12, "len": 0.12, "vol": 0.6}]},
	"fight": {"voices": [
		{"wave": "pulse", "duty": 0.5, "note": 45, "to_note": 33, "len": 0.42, "vol": 0.3, "hold": 0.4},
		{"wave": "pulse", "duty": 0.25, "note": 57, "to_note": 45, "len": 0.3, "vol": 0.12},
		{"wave": "noise", "freq": 700, "to": 150, "len": 0.45, "vol": 0.3}]},

	# Carte.
	"deal": {"vary": 0.08, "gap": 0.05, "voices": [
		{"wave": "noise", "freq": 7000, "to": 3000, "len": 0.035, "vol": 0.24}]},
	"discard": {"vary": 0.08, "gap": 0.035, "voices": [
		{"wave": "noise", "freq": 3200, "to": 1500, "len": 0.03, "vol": 0.18}]},
	"card_hover": {"shy": true, "voices": [
		{"wave": "pulse", "duty": 0.125, "note": 79, "len": 0.02, "vol": 0.14}]},
	"card_grab": {"voices": [
		{"wave": "noise", "freq": 4000, "to": 8000, "len": 0.03, "vol": 0.22},
		{"wave": "pulse", "duty": 0.125, "note": 72, "len": 0.025, "vol": 0.14}]},
	"card_back": {"voices": [
		{"wave": "noise", "freq": 5000, "to": 2000, "len": 0.05, "vol": 0.2}]},
	"card_play": {"vary": 0.03, "voices": [
		{"wave": "noise", "freq": 1500, "to": 7000, "len": 0.1, "vol": 0.24, "hold": 0.3},
		{"wave": "pulse", "duty": 0.25, "note": 67, "to_note": 79, "len": 0.09, "vol": 0.26}]},
	"consume": {"voices": [
		{"wave": "noise", "freq": 9000, "to": 600, "len": 0.32, "vol": 0.36},
		{"wave": "pulse", "duty": 0.125, "note": 84, "to_note": 60, "len": 0.25, "vol": 0.12}]},
	"summon": {"vary": 0.05, "voices": [
		{"wave": "metal", "freq": 2500, "len": 0.04, "vol": 0.3},
		{"wave": "metal", "freq": 1800, "at": 0.06, "len": 0.04, "vol": 0.3},
		{"wave": "metal", "freq": 3200, "at": 0.12, "len": 0.06, "vol": 0.3},
		{"wave": "pulse", "duty": 0.5, "note": 50, "to_note": 62, "at": 0.04, "len": 0.16, "vol": 0.22}]},
	"summon_lost": {"voices": [
		{"wave": "metal", "freq": 3000, "to": 500, "len": 0.25, "vol": 0.35},
		{"wave": "pulse", "duty": 0.5, "note": 60, "to_note": 45, "len": 0.2, "vol": 0.2}]},

	# Colpi.
	"hit": {"vary": 0.07, "gap": 0.09, "voices": [
		{"wave": "noise", "freq": 5000, "to": 900, "len": 0.12, "vol": 0.45, "curve": 0.6},
		{"wave": "pulse", "duty": 0.5, "note": 52, "to_note": 33, "len": 0.1, "vol": 0.4}]},
	"clang": {"vary": 0.05, "gap": 0.09, "voices": [
		{"wave": "metal", "freq": 6000, "len": 0.16, "vol": 0.3},
		{"wave": "pulse", "duty": 0.125, "note": 91, "len": 0.03, "vol": 0.14, "end": 1.0},
		{"wave": "pulse", "duty": 0.125, "note": 86, "at": 0.03, "len": 0.1, "vol": 0.14}]},
	"hurt": {"vary": 0.05, "gap": 0.1, "voices": [
		{"wave": "noise", "freq": 2500, "to": 300, "len": 0.22, "vol": 0.38, "curve": 0.6},
		{"wave": "pulse", "duty": 0.5, "note": 43, "to_note": 26, "len": 0.2, "vol": 0.26},
		{"wave": "tri", "note": 38, "to_note": 26, "len": 0.22, "vol": 0.34}]},
	"overspeed": {"voices": [
		{"wave": "pulse", "duty": 0.25, "note": 81, "len": 0.06, "vol": 0.24, "end": 1.0},
		{"wave": "pulse", "duty": 0.25, "note": 75, "at": 0.06, "len": 0.06, "vol": 0.24, "end": 1.0},
		{"wave": "pulse", "duty": 0.25, "note": 81, "at": 0.12, "len": 0.06, "vol": 0.24, "end": 1.0},
		{"wave": "pulse", "duty": 0.25, "note": 75, "at": 0.18, "len": 0.06, "vol": 0.24, "end": 1.0},
		{"wave": "metal", "freq": 4500, "to": 1500, "at": 0.1, "len": 0.34, "vol": 0.24, "hold": 0.3},
		{"wave": "tri", "note": 40, "to_note": 28, "at": 0.1, "len": 0.25, "vol": 0.36}]},
	"lunge_rail": {"voices": [
		{"wave": "metal", "freq": 900, "to": 2600, "len": 0.2, "vol": 0.3, "hold": 0.6},
		{"wave": "pulse", "duty": 0.25, "note": 40, "to_note": 52, "len": 0.2, "vol": 0.2}]},
	"lunge_foot": {"voices": [
		{"wave": "pulse", "duty": 0.5, "note": 36, "to_note": 31, "len": 0.3, "vol": 0.34, "hold": 0.5,
			"vib": 0.8, "vib_rate": 24.0},
		{"wave": "noise", "freq": 500, "to": 1600, "len": 0.2, "vol": 0.2}]},

	# Scudo, velocità, stati.
	"shield": {"voices": [
		{"wave": "tri", "note": 60, "len": 0.04, "vol": 0.6, "end": 1.0},
		{"wave": "tri", "note": 67, "at": 0.04, "len": 0.04, "vol": 0.6, "end": 1.0},
		{"wave": "tri", "note": 72, "at": 0.08, "len": 0.12, "vol": 0.6},
		{"wave": "pulse", "duty": 0.125, "note": 84, "at": 0.08, "len": 0.08, "vol": 0.1}]},
	"enemy_shield": {"voices": [
		{"wave": "tri", "note": 48, "len": 0.05, "vol": 0.6, "end": 1.0},
		{"wave": "tri", "note": 55, "at": 0.05, "len": 0.05, "vol": 0.6, "end": 1.0},
		{"wave": "tri", "note": 58, "at": 0.10, "len": 0.14, "vol": 0.6},
		{"wave": "metal", "freq": 3000, "at": 0.10, "len": 0.06, "vol": 0.16}]},
	"speed_up": {"voices": [
		{"wave": "pulse", "duty": 0.25, "note": 57, "to_note": 69, "len": 0.16, "vol": 0.26, "hold": 0.5},
		{"wave": "noise", "freq": 1000, "to": 4000, "len": 0.16, "vol": 0.14}]},
	"speed_down": {"voices": [
		{"wave": "pulse", "duty": 0.125, "note": 88, "to_note": 76, "len": 0.22, "vol": 0.14, "hold": 0.4},
		{"wave": "noise", "freq": 5000, "to": 1500, "len": 0.2, "vol": 0.2}]},
	"buff": {"gap": 0.12, "voices": [
		{"wave": "pulse", "duty": 0.25, "note": 64, "len": 0.06, "vol": 0.26, "end": 0.8},
		{"wave": "pulse", "duty": 0.25, "note": 71, "at": 0.06, "len": 0.12, "vol": 0.26}]},
	"debuff": {"gap": 0.12, "voices": [
		{"wave": "pulse", "duty": 0.25, "note": 70, "len": 0.07, "vol": 0.26, "end": 0.8},
		{"wave": "pulse", "duty": 0.25, "note": 64, "at": 0.07, "len": 0.14, "vol": 0.26, "vib": 0.4, "vib_rate": 14.0}]},

	# Turni e fine scontro.
	"turn": {"voices": [
		{"wave": "pulse", "duty": 0.25, "note": 69, "len": 0.07, "vol": 0.24, "end": 0.8},
		{"wave": "pulse", "duty": 0.25, "note": 76, "at": 0.07, "len": 0.16, "vol": 0.24},
		{"wave": "tri", "note": 45, "len": 0.22, "vol": 0.4, "hold": 0.4}]},
	"end_turn": {"voices": [
		{"wave": "pulse", "duty": 0.5, "note": 57, "len": 0.05, "vol": 0.3, "end": 0.8},
		{"wave": "pulse", "duty": 0.5, "note": 52, "at": 0.05, "len": 0.09, "vol": 0.3}]},
	"explode": {"voices": [
		{"wave": "noise", "freq": 6000, "to": 200, "len": 0.7, "vol": 0.5, "curve": 0.5},
		{"wave": "tri", "note": 43, "to_note": 21, "len": 0.5, "vol": 0.5}]},
	"crash": {"voices": [
		{"wave": "noise", "freq": 3000, "to": 150, "len": 0.6, "vol": 0.5, "curve": 0.5},
		{"wave": "metal", "freq": 2200, "to": 700, "len": 0.3, "vol": 0.2},
		{"wave": "pulse", "duty": 0.5, "note": 45, "to_note": 24, "len": 0.4, "vol": 0.3}]},
	# Il mostro battuto che tocca terra: un tonfo grosso e un rimbalzo.
	"monster_fall": {"voices": [
		{"wave": "noise", "freq": 1400, "to": 120, "len": 0.45, "vol": 0.4, "curve": 0.5},
		{"wave": "tri", "note": 36, "to_note": 19, "len": 0.4, "vol": 0.48},
		{"wave": "noise", "freq": 700, "to": 150, "at": 0.24, "len": 0.2, "vol": 0.16},
		{"wave": "tri", "note": 31, "to_note": 20, "at": 0.24, "len": 0.22, "vol": 0.28}]},
	# La trivella che deraglia: lo schianto, la lamiera che striscia, uno
	# stridio che si allontana.
	"drill_derail": {"voices": [
		{"wave": "noise", "freq": 2600, "to": 160, "len": 0.55, "vol": 0.32, "curve": 0.5},
		{"wave": "tri", "note": 38, "to_note": 20, "len": 0.4, "vol": 0.36},
		{"wave": "metal", "freq": 3200, "to": 500, "len": 0.5, "vol": 0.22, "curve": 0.6},
		{"wave": "metal", "freq": 5200, "to": 2400, "at": 0.3, "len": 0.5, "vol": 0.1, "hold": 0.3,
			"trem": 0.6, "trem_cycles": 7}]},
	"victory": {"voices": [
		{"wave": "pulse", "duty": 0.25, "note": 72, "len": 0.09, "vol": 0.26, "end": 0.8},
		{"wave": "pulse", "duty": 0.25, "note": 76, "at": 0.09, "len": 0.09, "vol": 0.26, "end": 0.8},
		{"wave": "pulse", "duty": 0.25, "note": 79, "at": 0.18, "len": 0.09, "vol": 0.26, "end": 0.8},
		{"wave": "pulse", "duty": 0.25, "note": 84, "at": 0.27, "len": 0.4, "vol": 0.26, "hold": 0.4,
			"vib": 0.15, "vib_rate": 7.0},
		{"wave": "pulse", "duty": 0.5, "note": 64, "len": 0.09, "vol": 0.12, "end": 0.8},
		{"wave": "pulse", "duty": 0.5, "note": 67, "at": 0.09, "len": 0.09, "vol": 0.12, "end": 0.8},
		{"wave": "pulse", "duty": 0.5, "note": 72, "at": 0.18, "len": 0.09, "vol": 0.12, "end": 0.8},
		{"wave": "pulse", "duty": 0.5, "note": 76, "at": 0.27, "len": 0.4, "vol": 0.12, "hold": 0.4},
		{"wave": "tri", "note": 48, "len": 0.27, "vol": 0.45, "end": 1.0},
		{"wave": "tri", "note": 55, "at": 0.27, "len": 0.4, "vol": 0.45, "hold": 0.5}]},
	"defeat": {"voices": [
		{"wave": "pulse", "duty": 0.5, "note": 67, "len": 0.16, "vol": 0.26, "end": 0.7},
		{"wave": "pulse", "duty": 0.5, "note": 63, "at": 0.16, "len": 0.16, "vol": 0.26, "end": 0.7},
		{"wave": "pulse", "duty": 0.5, "note": 60, "at": 0.32, "len": 0.16, "vol": 0.26, "end": 0.7},
		{"wave": "pulse", "duty": 0.5, "note": 55, "at": 0.48, "len": 0.55, "vol": 0.26, "hold": 0.2,
			"vib": 0.3, "vib_rate": 5.0},
		{"wave": "tri", "note": 43, "len": 0.48, "vol": 0.45, "end": 1.0},
		{"wave": "tri", "note": 36, "at": 0.48, "len": 0.55, "vol": 0.45, "hold": 0.3}]},

	# Rumori sparsi degli ambienti.
	"drip": {"vary": 0.12, "echo": [0.16, 0.4, 2], "voices": [
		{"wave": "pulse", "duty": 0.125, "note": 98, "to_note": 92, "len": 0.035, "vol": 0.16}]},
	"clank": {"vary": 0.15, "echo": [0.22, 0.45, 2], "voices": [
		{"wave": "metal", "freq": 1800, "len": 0.12, "vol": 0.22},
		{"wave": "pulse", "duty": 0.5, "note": 52, "len": 0.08, "vol": 0.1}]},
	"creak": {"vary": 0.15, "echo": [0.25, 0.35, 1], "voices": [
		{"wave": "pulse", "duty": 0.25, "note": 40, "to_note": 45, "len": 0.4, "vol": 0.12, "attack": 0.08,
			"hold": 0.5, "vib": 0.6, "vib_rate": 9.0}]},
}

# --- Sottofondi che si ripetono --------------------------------------------
const LOOPS := {
	# Il motore del mezzo: un borbottio a colpi regolari. Sale con la velocità.
	"engine": {"voices": [
		{"wave": "tri", "note": 36, "len": 1.0, "vol": 0.6, "end": 1.0, "trem": 0.6, "trem_cycles": 14,
			"trem_shape": "square"},
		{"wave": "pulse", "duty": 0.25, "note": 48, "len": 1.0, "vol": 0.12, "end": 1.0, "trem": 1.0,
			"trem_cycles": 14, "trem_shape": "square"}]},
	# Le ruote sul ferro.
	"rumble": {"voices": [
		{"wave": "noise", "freq": 420, "len": 2.0, "vol": 0.24, "end": 1.0, "trem": 0.35, "trem_cycles": 6}]},
	# Aria che passa nelle gallerie: due soffi che crescono e calano sfasati.
	"wind": {"voices": [
		{"wave": "noise", "freq": 2400, "len": 6.0, "vol": 0.13, "end": 1.0, "trem": 0.85, "trem_cycles": 1},
		{"wave": "noise", "freq": 900, "len": 6.0, "vol": 0.12, "end": 1.0, "trem": 0.7, "trem_cycles": 2,
			"trem_phase": 0.3}]},
	# Il pianeta, sotto: una nota bassa che pulsa piano. Non troppo bassa: le
	# casse piccole sotto i 100 hertz non rendono quasi nulla.
	"drone": {"voices": [
		{"wave": "tri", "note": 43, "len": 8.0, "vol": 0.5, "end": 1.0, "trem": 0.5, "trem_cycles": 1},
		{"wave": "tri", "note": 50, "len": 8.0, "vol": 0.22, "end": 1.0, "trem": 0.8, "trem_cycles": 3,
			"trem_phase": 0.5},
		{"wave": "pulse", "duty": 0.125, "note": 55, "len": 8.0, "vol": 0.03, "end": 1.0, "trem": 1.0,
			"trem_cycles": 2, "trem_phase": 0.25}]},
	# La discarica della corporazione: ronzio di lampade e aria ferma.
	"hum": {"voices": [
		{"wave": "pulse", "duty": 0.5, "note": 43, "len": 4.0, "vol": 0.05, "end": 1.0},
		{"wave": "tri", "note": 50, "len": 4.0, "vol": 0.28, "end": 1.0, "trem": 0.4, "trem_cycles": 2},
		{"wave": "noise", "freq": 6000, "len": 4.0, "vol": 0.02, "end": 1.0}]},
}

# --- Ambienti --------------------------------------------------------------
## Ogni ambiente: i sottofondi col loro volume, e i rumori sparsi
## ([nome, attesa minima, attesa massima in secondi, volume]).
## "rail": motore e ruote seguono la velocità del mezzo, e i giunti del
## binario battono col terreno che scorre.
const AMBIENCES := {
	"menu": {"loops": {"hum": 0.8}, "events": [["clank", 5.0, 11.0, 0.5], ["creak", 9.0, 18.0, 0.6]]},
	"map": {"loops": {"drone": 0.8, "wind": 0.5}, "events": [["drip", 3.0, 8.0, 0.5], ["clank", 8.0, 16.0, 0.35]]},
	"foot": {"loops": {"wind": 0.9}, "events": [["drip", 2.0, 6.0, 0.7], ["creak", 7.0, 15.0, 0.7]]},
	"rail": {"loops": {"engine": 0.7, "rumble": 0.6}, "events": [], "rail": true},
}
