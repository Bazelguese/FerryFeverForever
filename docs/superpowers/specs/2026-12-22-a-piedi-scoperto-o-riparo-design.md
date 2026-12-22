# Scontro a piedi: allo scoperto o al riparo — progetto

Le parti segnate **[Davide]** sono decisioni sue. Quelle segnate **[scelta di Claude]** sono da controllare in lettura.

## 1. Perché

Davide vuole scontri **divertenti ma profondi, come Slay the Spire, senza esserne un clone** [Davide]. La corsa ha la sua scelta: spendo la velocità adesso o la tengo? A piedi, tolta la velocità, non è entrato niente al suo posto: restano energia, attacco e scudo, il mezzo in campo non fa nulla, e giocando a caso si vince il 98-100% delle volte (partite simulate del 22/12/2026).

Il cuore nuovo, in una frase: **a ogni turno decidi se finire vicino al mezzo o in faccia al nemico.**

## 2. Obiettivi, limiti, cosa sarebbe un fallimento

**Obiettivi**
- A fine turno la scelta tra restare fuori e tornare al mezzo non deve essere ovvia.
- L'ordine in cui si giocano le carte deve contare.
- Il mezzo deve servire anche da fermo (`DESIGN.md` §4: "sta fermo accanto e lo aiuta").
- Vita persa e durata vicine alla base di `DESIGN.md` §6.4: 10-15% e 4-6 turni.

**Fuori da questo lavoro**
- Numeri ed effetti delle carte a piedi: non cambiano.
- Nemici nuovi, bottino, monete, reliquie nuove, scontro in corsa.
- Oggetti di partenza dei mezzi a piedi: restano senza effetto. Il contributo del mezzo è il riparo.

**Sarebbe un fallimento se**
- convenisse sempre la stessa posizione, in ogni turno o contro ogni nemico;
- chi gioca prendesse danni doppi senza averli visti annunciati;
- servisse fare moltiplicazioni a mente.

## 3. Le strade considerate

1. **Allo scoperto o al riparo.** Usa la divisione che c'è già, carte del personaggio e carte del mezzo; non chiede carte nuove. Somiglia alle posture della Sentinella di Slay the Spire, ma qui è ogni carta a spostarti, secondo la metà della squadra che la gioca. **Scelta da Davide.**
2. **Avidità e bottino.** La più legata alla storia, ma prima va costruito qualcosa da farci col bottino.
3. **Motore acceso.** Si carica il mezzo e lo si scarica: troppo simile alla corsa.

## 4. Le regole

Valgono solo a piedi, per tutte le coppie e tutti i nemici, compreso il fondo dello strato.

1. Sei sempre in uno di due posti: **al riparo** (accanto al mezzo) o **allo scoperto**. Lo scontro comincia al riparo.
2. Giocare una carta del **personaggio** ti porta allo scoperto; giocare una carta del **mezzo** ti riporta al riparo. Se sei già lì, resti. Lo spostamento avviene dopo gli effetti della carta.
3. La posizione **resta** da un turno all'altro finché una carta non la cambia. Passare senza giocare non ti sposta.
4. **Allo scoperto ogni colpo dei nemici fa il doppio.** Il doppio si applica al danno finale del colpo (dopo Forza e Fiacco) e prima dello scudo. Gli attacchi a più colpi raddoppiano colpo per colpo.
5. **Se cominci il turno allo scoperto hai 1 energia e 1 carta in più** per quel turno.
6. Al riparo i danni sono quelli normali, senza premio.

Conta dove sei **quando tocca ai nemici**: durante il tuo turno puoi entrare e uscire quanto vuoi.

**Iniezione**, che a piedi si consuma soltanto, diventa anche il modo gratuito di uscire: costa 0 ed è una carta del personaggio. Continua a far scattare l'oggetto di Junkiddo e a caricare Estasi, come oggi: può quindi farti uscire e insieme scontare la carta del mezzo con cui rientri. È la giocata tipica di Junkiddo, e si tiene [scelta di Claude].

Le carte del mezzo a piedi costano 1. Diventano gratis solo con lo sconto di Junkiddo o con Paraurti rimovibile potenziato: va bene così, nessun costo minimo [scelta di Claude].

**Esempi da rispettare**
- Il nemico annuncia 16. Giochi Rifiuto affidabile e poi Portellone corazzato (6 scudo): sei al riparo, perdi 10 vita.
- Stesse carte in ordine inverso: sei allo scoperto, il colpo vale 32, perdi 26 vita, e il turno dopo hai 4 energie e 6 carte.
- Il nemico annuncia che si difende: chiudere allo scoperto non costa niente e dà il premio.

## 5. Quello che si vede

- **Il personaggio si sposta davvero** in scena: al riparo sta accanto al mezzo, allo scoperto sta avanti. Si usa la camminata che c'è già da e verso il mezzo, abbastanza rapida da non far aspettare chi gioca.
- **Il danno annunciato sopra il nemico è quello che prenderesti se finissi il turno adesso**: raddoppia appena esci e torna normale appena rientri. Resta il numero di oggi, danno per colpo e numero di colpi, prima dello scudo ("5x2" diventa "10x2"). Tiene conto anche di quello che faranno prima gli altri nemici: se una larva dà Forza al gruppo, chi agisce dopo di lei annuncia già il colpo più forte [scelta di Claude]. Oggi a piedi non succede.
- **Una scritta fissa sul cruscotto** dice dove sei e cosa comporta: "AL RIPARO", oppure "ALLO SCOPERTO" con "danni doppi, poi +1 energia +1 carta".
- **Ogni carta in mano dice dove ti porta**, con un segno piccolo visibile anche a carta abbassata, diverso per "esce" e "torna".
- La prima volta che cambi posto in uno scontro compare una scritta breve sopra il personaggio.
- Un suono per l'uscita e uno per il rientro; vanno bene quelli esistenti.

In corsa niente di tutto questo compare.

## 6. I numeri

Vita, colpi e intenzioni dei nemici a piedi **non cambiano** [scelta di Claude]: creatura 70, custode 80, tre larve da 14. Sono sopra i circa 50 della base, ma con questa vita durata e vita persa cadono vicino agli obiettivi.

Prova fatta su una copia fuori dal gioco: 48 partite per coppia e modo di giocare, giocatore simulato che guarda un turno avanti. Vita persa in media:

| Coppia | Sceglie ogni volta | Il più possibile fuori | Il più possibile al riparo | A caso |
|---|---|---|---|---|
| Junkiddo + ATSniffer42b | 6% | 16% | 9% | 22% |
| Junkiddo + TurboDiesel69 | 8% | 15% | 10% | 20% |
| Junking + ATSniffer42b | 11% | 26% | 14% | 41% |
| Junking + TurboDiesel69 | 15% | 25% | 25% | 53% |

Chi sceglie finisce allo scoperto il 41-59% dei turni e vince in 2,5-5,9 turni. A caso si vince ancora il 93-100% delle volte, pagando molto di più.

Provati e scartati: premio di sola energia (a Junkiddo uscire non rendeva quasi niente); premio di sole 2 carte (Junking ci guadagnava poco); danno del 50% in più invece del doppio (stare quasi sempre fuori costava troppo poco).

## 7. Come si capisce che funziona

Uno strumento ripetibile nella cartella delle prove, come quello della corsa, gioca le quattro coppie contro i tre scontri a piedi in cinque modi: passa, a caso, sceglie, il più possibile fuori, il più possibile al riparo.

- **Sceglie** è il giocatore attento della corsa (50 giocate a caso del turno, tiene quella col punteggio migliore dopo il turno dei nemici), con in più 3 punti per ogni energia e 2 per ogni carta oltre quelle normali all'inizio del turno dopo. Senza quei punti vedrebbe il costo di stare fuori e non il premio.
- **Le due abitudini fisse** scelgono le carte allo stesso modo, ma scartano le giocate che finiscono nel posto sbagliato, se ce n'è una che finisce in quello giusto.
- **Vita persa** conta tutte le partite, anche quelle perse (che valgono 100%).

| | Da ottenere |
|---|---|
| Passando sempre il turno | nessuna vittoria |
| "Sceglie" contro le due abitudini fisse | perde meno vita di entrambe, con ogni coppia (un punto di scarto è tollerato) |
| Turni finiti allo scoperto, scegliendo | 30-70% |
| Vita persa, scegliendo, media delle quattro coppie | 8-15% |
| Durata, scegliendo, media delle quattro coppie | 3,5-6 turni |

Se i numeri escono, chi costruisce può ritoccare solo la vita dei nemici a piedi, fino al 15% in più o in meno. Oltre, si ferma e lo dice a Davide.

**La prova vera** è Davide che gioca e dice se è divertente.

## 8. Limiti conosciuti

- **Junkiddo + TurboDiesel69** vince in 2-3 turni: troppo in fretta per la base. Dipende dalle sue carte, non dalla posizione, e qui le carte non si toccano.
- **A caso si vince quasi sempre.** La differenza la fa la vita, che resta per tutta la discesa.
- **Fuorigiri (9 danni) e Vandalismo (16)** sono sopra il listino di §6.4. Restano così finché non lo decide Davide.

## 9. Documenti da aggiornare insieme al codice

`DESIGN.md` (§4, §6, §6.2 dove si dice che gli scontri a piedi restano da decidere, §6.4), "Regole implementate" e "Cosa è segnaposto" di `README.md`, blocco 1 di `DA_FARE.md`.

## 10. Lasciato a chi costruisce

Come tenere la posizione nei dati, forma e colore dei segni sulle carte e della scritta, durata della camminata, suoni scelti, struttura dello strumento di misura (nuovo o in comune con quello della corsa).
