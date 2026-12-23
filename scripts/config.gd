extends RefCounted
## Tutti i valori numerici del prototipo.
##
## I numeri di nemici e urti seguono la base di DESIGN.md §6.4. Si cambiano qui
## e da nessun'altra parte.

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
## I nemici salgono da soli e calano se colpiti, come il giocatore. Però
## frenano da soli prima dei limiti, e se qualcuno li spinge oltre pagano
## all'inizio del loro turno. Se serve che la loro velocità conti di più, ogni punto aggiunge danno ai loro attacchi. I dettagli
## sono da decidere (DESIGN.md §9).
const ENEMY_DAMAGE_PER_SPEED := 0

# --- Binari affiancati (DESIGN.md §6.2, idea in prova) ---------------------
## In corsa la velocità è una posizione: ogni binario è una fila di caselle e
## chi ha più velocità sta più avanti. La velocità va da 0 a TRACK_CELLS - 1.
const TRACK_CELLS := 10
const LANES := 2
## Danno a chi dovrebbe scivolare indietro ma è già sull'ultima casella.
const EDGE_DAMAGE := 5
## Scontro tra mezzi: ogni volta che uno sta per entrare in una casella
## occupata, da dietro o di fianco. Chi viene colpito subisce questo danno;
## chi colpisce ne subisce una parte, almeno 1. Lo scudo assorbe entrambi.
## Urto di chi non ne ha uno suo (i nemici, per ora). I mezzi del giocatore
## hanno il proprio in roster.gd.
const COLLISION_DAMAGE := 7
const COLLISION_RECOIL := 0.2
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

# --- Nemici ----------------------------------------------------------------
## Tipi di nemico. Vita e danni seguono la tabella di DESIGN.md §6.4:
## circa 50 vita e 7-8 danni a turno per scontro. I gruppi si dividono la vita;
## i predoni in tre fanno di più, ma sempre meno a mano a mano che cadono, e
## il ragno sta sulla riga degli élite. Nomi, tipo di intenzioni e mosse da
## pilota sono SEGNAPOSTO: trivella e creatura sono le prime invenzioni, gli altri quattro sono
## proposte di Claude da confermare (DESIGN.md §6.3).
##
## Campi:
##   name     nome mostrato
##   model    modello 3D (vedi stage3d.gd)
##   hp       vita
##   scale    a piedi: quanto è più grande del modello normale (1 se manca)
##   intents  azioni, eseguite in ordine e poi da capo. Sempre visibili.
##              {"type": "attack", "amount": A, "hits": H}
##              {"type": "block", "amount": A}
##              {"type": "buff", "status": "forza", "amount": A, "all": true}
##                    Forza a sé, o con "all" a tutto il gruppo
##              {"type": "debuff", "status": "guasto", "amount": A}
##                    uno stato sul giocatore (solo in corsa)
##   drive    in corsa: mosse da pilota, una per turno prima dell'azione
##              {"type": "speed", "amount": A}   negativo = frenata
##              {"type": "switch"}               cambia binario
##              {"type": "jump", "amount": A}    salta di A caselle (negativo:
##                    indietro) scavalcando chi c'è in mezzo; chi sta dove
##                    atterra è schiacciato (vedi combat.gd, _jump)
##   size     in corsa: quante caselle occupa (la velocità è il muso)
##   wide     in corsa: sta a cavallo di tutti i binari, come un muro. Non
##            cambia binario e lo si ha davanti su ogni binario
##   impact   in corsa: urto, il danno che fa quando è lui a colpire
const ENEMY_TYPES := {
	# --- In corsa -------------------------------------------------------------
	"trivella": {
		"name": "Trivella automatica", "model": "trivella", "hp": 50, "size": 2, "impact": COLLISION_DAMAGE,
		"intents": [
			{"type": "attack", "amount": 8, "hits": 1},
			{"type": "attack", "amount": 5, "hits": 2},
			{"type": "block", "amount": 8},
			{"type": "attack", "amount": 11, "hits": 1},
		],
		"drive": [
			{"type": "speed", "amount": 1},
			{"type": "switch"},
			{"type": "speed", "amount": 2},
			{"type": "speed", "amount": -1},
			{"type": "switch"},
		],
	},
	## Vagone blindato della Compagnia che riscuote i debiti: si mette davanti
	## a te e frena, così sei tu a sbattergli contro mentre è coperto.
	"esattore": {
		"name": "Carro esattore", "model": "esattore", "hp": 50, "size": 2, "impact": 9,
		"intents": [
			{"type": "block", "amount": 12},
			{"type": "attack", "amount": 11, "hits": 1},
			{"type": "debuff", "status": "guasto", "amount": 2},
			{"type": "attack", "amount": 6, "hits": 2},
		],
		"drive": [
			{"type": "switch"},
			{"type": "speed", "amount": -1},
			{"type": "speed", "amount": 1},
			{"type": "speed", "amount": -1},
		],
	},
	## Carrello a mano di scavatori rivali: poca vita, guida molto.
	"predone": {
		"name": "Carrello predone", "model": "predone", "hp": 17, "size": 1, "impact": 4,
		"intents": [
			{"type": "attack", "amount": 4, "hits": 1},
			{"type": "attack", "amount": 2, "hits": 2},
			{"type": "block", "amount": 4},
			{"type": "attack", "amount": 6, "hits": 1},
		],
		"drive": [
			{"type": "speed", "amount": 2},
			{"type": "switch"},
			{"type": "speed", "amount": -1},
			{"type": "speed", "amount": 1},
		],
	},
	## Guscio a cupola su un cingolo per rotaia, con due lanciarottami a
	## tamburo: tante raffiche piccole, e si chiude nel guscio.
	"granchio": {
		"name": "Granchio cingolato", "model": "granchio", "hp": 50, "size": 1, "impact": 7,
		"intents": [
			{"type": "attack", "amount": 3, "hits": 3},
			{"type": "block", "amount": 10},
			{"type": "attack", "amount": 11, "hits": 1},
			{"type": "attack", "amount": 4, "hits": 2},
		],
		"drive": [
			{"type": "speed", "amount": 1},
			{"type": "switch"},
			{"type": "speed", "amount": 1},
			{"type": "speed", "amount": -1},
		],
	},
	## Palla corazzata con lo sparabulloni: un turno prende la mira (e si
	## copre), quello dopo spara forte. In coppia, una mira mentre l'altra spara.
	"sfera": {
		"name": "Sfera sparabulloni", "model": "sfera", "hp": 25, "size": 1, "impact": 5,
		"intents": [
			{"type": "block", "amount": 4},
			{"type": "attack", "amount": 8, "hits": 1},
		],
		"drive": [
			{"type": "switch"},
			{"type": "speed", "amount": 1},
			{"type": "speed", "amount": -1},
		],
	},
	## Un muro che cammina, largo quanto i binari: non lo si supera cambiando
	## binario. Avanza, indietreggia e salta addosso a chi trova.
	"ragno": {
		"name": "Ragno a muro", "model": "ragno", "hp": 75, "size": 1, "impact": 10, "wide": true,
		"intents": [
			{"type": "attack", "amount": 10, "hits": 1},
			{"type": "block", "amount": 12},
			{"type": "attack", "amount": 6, "hits": 2},
			{"type": "attack", "amount": 16, "hits": 1},
		],
		"drive": [
			{"type": "speed", "amount": 1},
			{"type": "jump", "amount": 3},
			{"type": "speed", "amount": -1},
			{"type": "speed", "amount": 2},
			{"type": "jump", "amount": -3},
		],
	},
	# --- A piedi --------------------------------------------------------------
	"creatura": {
		"name": "Creatura dello strato", "model": "mostro", "hp": 50,
		"intents": [
			{"type": "attack", "amount": 9, "hits": 1},
			{"type": "block", "amount": 7},
			{"type": "attack", "amount": 5, "hits": 2},
			{"type": "attack", "amount": 11, "hits": 1},
		],
	},
	## Il fondo dello strato: la creatura, più grande. A ogni giro si dà Forza,
	## quindi più la lotta dura più fa male. Numeri della riga boss di §6.4.
	"fondo": {
		"name": "Creatura del fondo", "model": "mostro", "hp": 125, "scale": 1.2,
		"intents": [
			{"type": "attack", "amount": 10, "hits": 1},
			{"type": "block", "amount": 8},
			{"type": "attack", "amount": 6, "hits": 2},
			{"type": "buff", "status": "forza", "amount": 3},
			{"type": "attack", "amount": 16, "hits": 1},
		],
	},
	## Automa di una civiltà sepolta negli strati: si chiude, si carica, colpisce.
	"custode": {
		"name": "Custode di ottone", "model": "custode", "hp": 50,
		"intents": [
			{"type": "block", "amount": 8},
			{"type": "buff", "status": "forza", "amount": 2},
			{"type": "attack", "amount": 11, "hits": 1},
			{"type": "attack", "amount": 5, "hits": 2},
		],
	},
	## Vermi della vena viva del pianeta: piccoli, a sciami.
	"larva": {
		"name": "Larva dell'avidità", "model": "larva", "hp": 17,
		"intents": [
			{"type": "attack", "amount": 4, "hits": 1},
			{"type": "attack", "amount": 2, "hits": 2},
			{"type": "buff", "status": "forza", "amount": 1, "all": true},
		],
	},
}

## Gli scontri: chi c'è e dove parte. Ogni nodo della mappa ne sceglie uno del
## suo tipo, sempre lo stesso per lo stesso nodo (vedi pick_encounter).
## In corsa "lane" e "cell" sono binario e casella del muso; se il posto è
## occupato il nemico va nella casella libera più vicina. Nei gruppi ogni
## membro parte da un punto diverso delle sue intenzioni, così non fanno
## tutti la stessa cosa nello stesso turno.
const ENCOUNTERS := {
	"rail": {
		"trivella": {"name": "Trivella automatica", "enemies": [{"type": "trivella", "lane": 1, "cell": 3}]},
		"esattore": {"name": "Carro esattore", "enemies": [{"type": "esattore", "lane": 1, "cell": 6}]},
		"predoni": {"name": "Carrelli predoni", "enemies": [
			{"type": "predone", "lane": 1, "cell": 3},
			{"type": "predone", "lane": 1, "cell": 5},
			{"type": "predone", "lane": 0, "cell": 7},
		]},
		"granchio": {"name": "Granchio cingolato", "enemies": [{"type": "granchio", "lane": 1, "cell": 5}]},
		"sfere": {"name": "Sfere sparabulloni", "enemies": [
			{"type": "sfera", "lane": 1, "cell": 6},
			{"type": "sfera", "lane": 0, "cell": 8},
		]},
		"ragno": {"name": "Ragno a muro", "enemies": [{"type": "ragno", "lane": 0, "cell": 7}]},
	},
	"foot": {
		"creatura": {"name": "Creatura dello strato", "enemies": [{"type": "creatura"}]},
		"custode": {"name": "Custode di ottone", "enemies": [{"type": "custode"}]},
		"larve": {"name": "Larve dell'avidità", "enemies": [{"type": "larva"}, {"type": "larva"}, {"type": "larva"}]},
		"fondo": {"name": "Creatura del fondo", "enemies": [{"type": "fondo"}]},
	},
}
## Lo scontro di partenza di ogni tipo: si usa quando non se ne sceglie uno.
const DEFAULT_ENCOUNTER := {"rail": "trivella", "foot": "creatura"}
## Il fondo dello strato: non esce nei nodi normali.
const BOSS_ENCOUNTER := "fondo"


## Lo scontro di un nodo della mappa: sempre lo stesso per lo stesso nodo.
static func pick_encounter(scenario: String, node_id: int) -> String:
	var names: Array = (ENCOUNTERS[scenario] as Dictionary).keys()
	names.erase(BOSS_ENCOUNTER)
	names.sort()
	return names[absi(hash([node_id, "nemici"])) % names.size()]


# --- Suono -----------------------------------------------------------------
## Volumi generali, da 0 (muto) a 1. Le ricette dei suoni stanno in
## sound_bank.gd.
const SOUND_VOLUME := 0.6
const AMBIENCE_VOLUME := 0.45
