# Scontro in corsa: carica e scarica — progetto

Le parti segnate **[Davide]** sono decisioni sue. Quelle segnate **[proposta accettata]** gliele ha fatte Claude e lui ha detto di andare avanti. Quelle segnate **[scelta di Claude]** sono da controllare in lettura.

## 1. Perché

Davide vuole uno scontro **divertente ma profondo, come Slay the Spire, senza esserne un clone** [Davide].

Oggi in corsa la velocità ha un costo (il limite del tratto) ma quasi nessun vantaggio. Le partite simulate del 22/12/2026 sulle regole attuali lo mostrano: con tre coppie su quattro basta passare il turno per battere sempre esattore, predoni, granchio e sfere, perché i nemici sfondano il limite da soli; giocando a caso si vince l'86-95% delle volte.

Il cuore nuovo, in una frase: **l'energia decide quante carte giochi, la velocità decide quanto valgono.** A ogni turno chi gioca si chiede se spendere la velocità adesso o tenerla, guardando due cose già visibili: l'intenzione del nemico e il prossimo tratto.

## 2. Obiettivi, limiti del lavoro, cosa sarebbe un fallimento

**Obiettivi**
- Essere veloci deve essere desiderabile; frenare al momento giusto deve essere la bella giocata.
- Sfondare il limite è **un azzardo che a volte conviene**, non solo un errore [Davide].
- Passare il turno non deve far vincere.
- L'ordine in cui si giocano le carte deve contare.

**Fuori da questo lavoro**
- Lo scontro a piedi: facce delle carte, regole e nemici a piedi non cambiano. È il lavoro successivo.
- Carte da trovare, ricompense, reliquie nuove, eventi.
- Carte che si potenziano oltre il limite: idea per le carte da trovare.
- Azioni nuove dei nemici, numero di binari, grafica e suoni nuovi.

**Sarebbe un fallimento se**
- prima di ogni curva la risposta fosse sempre "frena";
- per giocare servisse fare conti a mente;
- il nemico facesse qualcosa di diverso da quello che lo schermo aveva annunciato.

## 3. Vincoli

- Godot 4.7. Le regole stanno separate dalla grafica (`scripts/combat.gd`), i numeri in `scripts/config.gd`, `scripts/card_db.gd` e `scripts/roster.gd`.
- Restano: binari affiancati, dieci caselle, due facce per carta, coppie personaggio + mezzo, 3 energia, 5 carte, +1 velocità automatico a turno, 1 velocità persa ogni 5 vita persa, scontri tra mezzi, elenco dei tratti.
- Restano gli oggetti di partenza, com'è scritto in `DESIGN.md` §4.2 e §4.3.
- La posizione di norma non decide se una carta può colpire [Davide, `DESIGN.md` §6.2].
- I numeri sono di partenza: si ritoccano giocando.

## 4. Come costruirlo: le strade considerate

1. **Direttamente nel gioco** — le regole nuove sostituiscono le vecchie. La via più semplice; la versione di prima resta nella cronologia. **Scelta da Davide.**
2. **Con un interruttore vecchie/nuove regole** — permette il confronto nello stesso scontro, ma ogni modifica va fatta e provata due volte, e poi l'interruttore va tolto.
3. **Prova separata senza grafica** — scartata: la velocità va sentita, e lo schermo c'è già.

## 5. Le regole [proposta accettata]

### 5.1 La velocità è la forza delle carte del mezzo
Le carte del mezzo sono di due tipi:
- **a regime**: valgono quanto la velocità e non la spendono (Sgasata nera, Slancio in curva);
- **di scarico**: bruciano velocità e fanno un effetto per ogni punto bruciato (Schianto in derapata, Inchiodata d'emergenza, Frenata).

Come funziona uno scarico [scelta di Claude]:
- brucia da solo il massimo possibile, fino al tetto della carta: chi gioca non sceglie quanto;
- conta solo la velocità persa davvero: se dietro, sullo stesso binario, c'è un altro mezzo, non si arretra oltre;
- si può giocare se si può perdere almeno 1 velocità; altrimenti la carta è spenta;
- è una perdita di velocità come le altre, quindi fa scattare l'oggetto dell'ATSniffer42b;
- lo Schianto è un colpo solo: Forza e danni in più del turno si sommano una volta.

Gli effetti di una carta si applicano nell'ordine scritto: Sgasata nera prima accelera, poi colpisce con la velocità nuova.

### 5.2 Il limite si paga a fine turno
Come oggi: a fine turno, 3 vita per ogni punto sopra il limite del tratto attuale, e lo scudo non li ferma. Durante il turno si può stare oltre quanto si vuole: frenare con l'ultima carta evita il danno.

### 5.3 I nemici frenano da soli, e pagano se li spingi tu
Il turno di un nemico in corsa, in ordine (il dettaglio dell'ordine è scelta di Claude):
1. Bruciatura, come oggi.
2. **Se è oltre il limite del tratto attuale, paga subito** 3 vita per punto. Succede quando qualcuno ce l'ha spinto, o quando non è riuscito a frenare. Se muore, non agisce. Questo sostituisce il pagamento di oggi a fine turno.
3. Rallenta fino al **tetto**: il più basso fra il limite del tratto attuale e quello del prossimo.
4. Avanzamento automatico, mossa da pilota e azione, come oggi. Da solo non accelera mai oltre il tetto; se il salto del ragno lo porta oltre, dopo l'atterraggio frena.

Se qualcuno gli sta attaccato dietro, sullo stesso binario, non può arretrare: resta oltre, e se nel suo turno dopo è ancora oltre il limite paga. È voluto: stargli addosso prima di una curva è una giocata.

### 5.4 Quello che si vede è quello che succede
- La mossa mostrata sopra un nemico è **di quante caselle si sposterà davvero** nel suo turno, se la situazione non cambia: frenata, avanzamento automatico e mossa da pilota sommati. Oggi l'avanzamento automatico non è compreso, quindi un nemico con "-1" in realtà resta fermo [scelta di Claude]. Si aggiorna mentre si giocano le carte.
- L'avviso "TROPPO VELOCE" mostra il danno che pagherà all'inizio del suo turno.

## 6. Le carte in corsa

Le facce a piedi e i costi in energia non cambiano.

**ATSniffer42b**

| Carta | Oggi | Nuova |
|---|---|---|
| Frenata | -2 velocità, 8 scudo | Freni fino a 3: 2 scudo per punto |
| Slancio in curva | Scudo = velocità | Uguale |
| Carica euforica | -1 velocità, tutto lo scudo in danno | Uguale |
| Spinta frenetica | +2 velocità, pesca 1 | Uguale |

L'oggetto aggiunge 2 scudo per punto perso: Frenata vale quindi 4 per punto sul suo mezzo. L'urto resta 10: l'ATSniffer42b è un **ariete corazzato**, il suo scudo assorbe il contraccolpo degli scontri.

**TurboDiesel69**

| Carta | Oggi | Nuova |
|---|---|---|
| Sgasata nera | +1 velocità, 6 danni | +1 velocità, danni 2 + velocità |
| Schianto in derapata | -2 velocità, 16 danni | Freni fino a 5: 4 danni per punto |
| Inchiodata d'emergenza | -2 velocità, 8 scudo | Freni fino a 3: 4 scudo per punto |
| Accelerata appariscente | +2 velocità, +3 danni nel turno | Uguale |

**Junkiddo** ("ancora un punto": accelerate forti che si consumano) — **nessuna carta cambia**. Davide ha voluto tenere Estasi e Vandalismo com'erano.

**Junking** ("so io quando": sposta la velocità da un turno all'altro)

| Carta | Oggi | Nuova |
|---|---|---|
| Manovra esperta | -2 velocità, Turbo 3 | Freni fino a 3; Turbo pari alla velocità persa, più 1 |
| Fuorigiri | +2 velocità, Guasto 2 | +3 velocità, Guasto 3 |
| Sorpasso da re, Sputafuoco, Paraurti di fortuna, Testacoda | | Uguali |

Manovra esperta segue le regole degli scarichi (§5.1).

**Carte potenziate al banco da lavoro** [scelta di Claude]: restano le regole di oggi, tranne che per gli scarichi, che invece del +3 fisso valgono **+1 per punto** (Schianto 5, Inchiodata 5, Frenata 3); Manovra esperta+ dà Turbo pari alla velocità persa più 2.

## 7. Le scritte sulle carte

- **In mano, durante lo scontro**, le carte che dipendono dalla velocità mostrano il numero vero del momento: Sgasata nera a velocità 7 dice "10 danni"; Schianto a 7 dice "Freni 5" e "20 danni". Si aggiorna a ogni cambio di velocità.
- Il numero tiene conto della velocità che la carta stessa dà, di Forza e dei danni in più del turno. Per Frenata comprende lo scudo dell'oggetto dell'ATSniffer42b: a velocità 7 dice "12 scudo". Non tiene conto di scudo, Fragile o altro del bersaglio, né degli scontri lungo la strada [scelta di Claude].
- **Fuori dallo scontro** (menu, mazzo, banco) e negli elenchi dei mucchi c'è la regola: "Danni 2 + vel.", "Freni fino a 5", "4 danni per punto".
- Passando sopra una carta in mano si legge anche la regola che sta dietro al numero.
- Animazioni, suoni e bersaglio delle carte cambiate devono comportarsi come oggi: Schianto colpisce e si mira, Inchiodata e Frenata danno scudo, tutte e tre mostrano la velocità persa.

## 8. I nemici in corsa [proposta accettata]

> Superato lo stesso giorno: su richiesta di Davide i numeri di nemici e urti seguono la base di `DESIGN.md` §6.4. Le misure del §9 valgono per i numeri di questa tabella.

Cambia solo la vita; azioni, mosse, urto e punti di partenza restano.

| | Trivella | Esattore | Predone (x3) | Granchio | Sfera (x2) | Ragno |
|---|---|---|---|---|---|---|
| Oggi | 60 | 75 | 16 | 45 | 22 | 90 |
| Nuova | 96 | 120 | 25 | 72 | 35 | 112 |

## 9. Come si capisce che funziona

**Esempio da rispettare alla lettera** (TurboDiesel69, curva con limite 4, velocità 7, oggetto escluso):
- Sgasata, poi Schianto: 10 + 20 = 30 danni, velocità finale 3, nessun danno da limite.
- Schianto, poi Sgasata: 20 + 5 = 25 danni, velocità finale 3.
- Solo Sgasata: 10 danni, velocità 8, 12 vita persa a fine turno.

(Per provarlo senza l'oggetto basta uno scudo nemico che assorba tutto. Con l'oggetto del mezzo ogni carta che passa lo scudo dà +1 velocità, come oggi.)

**Misura.** Uno strumento ripetibile nella cartella delle prove [scelta di Claude] gioca tutte le coppie contro tutti i nemici in corsa in tre modi: passa sempre il turno; gioca a caso; gioca con attenzione (prova più giocate del turno, guarda come finisce il turno e tiene la migliore). Serve anche per i ritocchi futuri. Non fa fallire le prove: riporta i numeri.

| | Misurato sulla prova | Da ottenere |
|---|---|---|
| Passando sempre il turno | 0 vittorie, tranne contro i predoni con l'ATSniffer42b, restando con 4 vita su 70 o 14 su 80 | mai una vittoria con più del 20% della vita |
| Vittorie a caso, per coppia | 38-72% | 35-80% |
| Vittorie con attenzione, per coppia | 97-100% | almeno 90% |
| Durata con attenzione | 3-5 turni | 3-7 turni |
| Tratti con limite chiusi oltre, con attenzione | 17-46% | 15-50% |

72 partite per coppia e modo di giocare. Il giocatore attento guarda un turno solo: le carte di Junking che preparano il turno dopo le giudica solo Davide giocando.

Il giocatore attento prova 50 giocate a caso del turno, passa il turno e tiene quella col punteggio migliore: vita propria, meno 0,8 per ogni punto di vita dei nemici, più 2 per ogni punto di velocità; vincere vale più di tutto.

Se i numeri escono dagli intervalli, chi costruisce può ritoccare solo la vita dei nemici, fino al 15% in più o in meno. Oltre, si ferma e lo dice a Davide: le carte non si cambiano da soli [scelta di Claude].

**La prova vera** è Davide che gioca qualche scontro e dice se è divertente.

## 10. Documenti da aggiornare insieme al codice

`DESIGN.md` (§4.2, §4.3, §6, §6.2, §6.3, §7.1), le "Regole implementate" di `README.md` e il blocco 1 di `DA_FARE.md`, col piano per lo scontro a piedi come passo successivo. Le prove automatiche esistenti che descrivono le regole vecchie vanno riscritte sulle nuove, non tolte.

## 11. Lasciato a chi costruisce

Come rappresentare gli effetti nuovi nei dati, come calcolare la mossa annunciata dei nemici, abbreviazioni e impaginazione dei testi sulle carte, struttura dello strumento di misura.
