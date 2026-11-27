extends RefCounted
## Tutti i valori numerici del prototipo.
##
## ATTENZIONE: sono SEGNAPOSTO sulla scala di Slay the Spire, non decisioni di
## design (vedi DESIGN.md, sezione 9). Si cambiano qui e da nessun'altra parte.

# --- Giocatore -------------------------------------------------------------
## Vita unica = vita del lavoratore + vita del carretto (DESIGN.md, sezione 4).
const WORKER_HP := 40
const CART_HP := 30
const ENERGY_PER_TURN := 3
const CARDS_PER_TURN := 5

# --- Velocità --------------------------------------------------------------
## Quanto sale da sola la velocità all'inizio di ogni turno dopo il primo.
## Al primo turno resta a zero ("parte da zero a ogni scontro").
const SPEED_PER_TURN := 1
## Calo "in base al danno": si perde 1 punto di velocità ogni N punti di vita
## persi per un'azione del nemico, arrotondando per eccesso.
const SPEED_LOSS_DAMAGE_STEP := 5

# --- Punizione per la troppa velocità: limite del tratto -------------------
## A fine turno, per ogni punto di velocità sopra il limite del tratto.
const OVERSPEED_DAMAGE_PER_POINT := 3
## Se true, il blocco assorbe anche il danno da eccesso di velocità.
const OVERSPEED_DAMAGE_IS_BLOCKABLE := false
## Tratti di binario, percorsi in ordine e poi da capo: uno per turno.
## limit = -1 significa nessun limite.
const TRACK := [
	{"name": "Rettilineo", "limit": -1},
	{"name": "Curva", "limit": 4},
	{"name": "Rettilineo", "limit": -1},
	{"name": "Galleria", "limit": 5},
	{"name": "Ponte", "limit": 3},
]

# --- Nemico ----------------------------------------------------------------
const ENEMY_NAME := "Trivella automatica"
const ENEMY_HP := 60
## Intenzioni, eseguite in ordine e poi da capo. Sono sempre visibili.
const ENEMY_INTENTS := [
	{"type": "attack", "amount": 8, "hits": 1},
	{"type": "attack", "amount": 5, "hits": 2},
	{"type": "block", "amount": 8},
	{"type": "attack", "amount": 14, "hits": 1},
]

# --- Scenari ---------------------------------------------------------------
## "rail": scontro in corsa sui binari, con la velocità.
## "foot": scontro a piedi contro un mostro, senza velocità.
const ENEMIES := {
	"rail": {"name": ENEMY_NAME, "hp": ENEMY_HP, "intents": ENEMY_INTENTS},
	"foot": {
		"name": "Creatura dello strato",
		"hp": 70,
		"intents": [
			{"type": "attack", "amount": 10, "hits": 1},
			{"type": "block", "amount": 10},
			{"type": "attack", "amount": 6, "hits": 2},
			{"type": "attack", "amount": 16, "hits": 1},
		],
	},
}
