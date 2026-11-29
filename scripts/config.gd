extends RefCounted
## Tutti i valori numerici del prototipo.
##
## ATTENZIONE: sono SEGNAPOSTO sulla scala di Slay the Spire, non decisioni di
## design (vedi DESIGN.md, sezione 9). Si cambiano qui e da nessun'altra parte.

# --- Giocatore -------------------------------------------------------------
## La vita (personaggio + mezzo) sta in roster.gd.
const ENERGY_PER_TURN := 3
const CARDS_PER_TURN := 5

# --- Oggetti di partenza (DESIGN.md §4.2 e §4.3) ---------------------------
## ATSniffer42b: scudo ottenuto per ogni punto di velocità perso.
const ATS_BLOCK_PER_SPEED_LOST := 2
## TurboDiesel69: velocità ottenuta quando una sua carta supera lo scudo nemico.
const TURBO_SPEED_GAIN := 1
## Junkiddo: sconto dato a un'altra carta in mano quando ne consuma una.
const JUNKIDDO_DISCOUNT := 1
## Junking in corsa: energia per attivare subito un pezzo montato.
const JUNKING_ACTIVATE_COST := 1
## Junking a piedi: probabilità di parata e limite di parate di fila.
const JUNKING_PARRY_CHANCE := 0.5
const JUNKING_PARRY_MAX_STREAK := 2

# --- Evocazioni ------------------------------------------------------------
## Numero massimo di creature in campo o di pezzi montati.
const MAX_SUMMONS := 3
## A piedi, probabilità che un attacco del nemico punti una creatura invece
## del personaggio (se ce ne sono). La regola vera è da decidere.
const CREATURE_TARGET_CHANCE := 0.5

# --- Effetti di stato (DESIGN.md §6.1) -------------------------------------
## Fragile: moltiplicatore dei danni subiti dal nemico.
const FRAGILE_MULTIPLIER := 1.5

# --- Velocità dei nemici in corsa ------------------------------------------
## I nemici stanno alle stesse regole: salgono da soli, calano se colpiti,
## si fanno male sopra il limite del tratto. In più, perché la loro velocità
## conti qualcosa, ogni punto aggiunge danno ai loro attacchi. I dettagli
## sono da decidere (DESIGN.md §9).
const ENEMY_DAMAGE_PER_SPEED := 0

# --- Binari affiancati (DESIGN.md §6.2, idea in prova) ---------------------
## In corsa la velocità è una posizione: ogni binario è una fila di caselle e
## chi ha più velocità sta più avanti. La velocità va da 0 a TRACK_CELLS - 1.
const TRACK_CELLS := 10
const LANES := 2
## Danno a chi dovrebbe scivolare indietro ma è già sull'ultima casella.
const EDGE_DAMAGE := 6
## Scontro tra mezzi: ogni volta che uno sta per entrare in una casella
## occupata, da dietro o di fianco. Chi viene colpito subisce questo danno;
## chi colpisce ne subisce una parte. Lo scudo assorbe entrambi.
## Urto di chi non ne ha uno suo (i nemici, per ora). I mezzi del giocatore
## hanno il proprio in roster.gd.
const COLLISION_DAMAGE := 8
const COLLISION_RECOIL := 0.75
## Reliquia di Junking: bruciatura in più (a piedi) o inflitta (in corsa).
const JUNKING_BURN := 2
## Fiacco: moltiplicatore dei danni inflitti dal nemico.
const FIACCO_MULTIPLIER := 0.75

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
## Un nemico a bordo di un mezzo fa due cose per turno: una da pilota (questa
## lista: accelera, frena, cambia binario) e una da mezzo (le intenzioni qui
## sopra: attacca, si difende). Le due liste girano ciascuna per conto suo.
## "speed" con un numero negativo è una frenata. Segnaposto.
const ENEMY_DRIVE := [
	{"type": "speed", "amount": 1},
	{"type": "switch"},
	{"type": "speed", "amount": 2},
	{"type": "speed", "amount": -1},
	{"type": "switch"},
]

# --- Suono -----------------------------------------------------------------
## Volumi generali, da 0 (muto) a 1. Le ricette dei suoni stanno in
## sound_bank.gd.
const SOUND_VOLUME := 0.6
const AMBIENCE_VOLUME := 0.45

# --- Scenari ---------------------------------------------------------------
## "rail": scontro in corsa sui binari, con la velocità.
## "foot": scontro a piedi contro un mostro, senza velocità.
const ENEMIES := {
	## "speed": velocità di partenza del nemico. Segnaposto.
	## "size": quante caselle occupa. La trivella è grossa: ne vale due.
	"rail": {"name": ENEMY_NAME, "hp": ENEMY_HP, "intents": ENEMY_INTENTS, "drive": ENEMY_DRIVE, "speed": 3, "size": 2},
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
