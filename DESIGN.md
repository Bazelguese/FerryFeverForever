# Gioco dei carrelli — Documento di design

> Titolo provvisorio. È ancora fase di progettazione: niente qui è definitivo.
> Le sezioni "Decisioni prese" riportano solo le scelte fatte da Davide. Proposte non approvate, idee rimandate e punti aperti sono separati in fondo.

---

## 1. Vincoli di progetto

- **Formato**: videogioco single-player per PC (Steam).
- **Sviluppo**: una persona sola (Davide), con il motore **Godot**.
- **Obiettivo**: andare incontro al mercato. Il genere deve essere riconoscibile, ma il gioco deve essere una versione propria e non una copia o un prodotto generico.
- **Tono**: niente jumpscare e niente fughe dai mostri. L'orrore cosmico (eldritch) va bene come atmosfera e come sfondo.
- **Priorità**: al centro c'è il gameplay. La storia è contesto, come in Slay the Spire.

---

## 2. Ambientazione (contesto, il worldbuilding è ancora da definire)

- Un pianeta minerario, in un mondo post-apocalittico.
- Le città sono nate dove c'erano i complessi minerari.
- La gente usa miniere e carrelli su rotaia per cercare tesori, reliquie e qualsiasi cosa abbia valore.
- Più si scende verso il centro, più si va incontro a un male.
- **Il male**: il pianeta è vivo ed è la rappresentazione dell'avidità. Si mette in orbita attorno ai pianeti le cui civiltà sviluppano la scienza per andare nello spazio, si fa colonizzare e poi le uccide. Gli strati del pianeta sono le civiltà del passato.
- **Società**: le corporazioni sono schiaviste e i lavoratori sono schiavi.

---

## 3. Struttura del gioco

- Roguelike deckbuilder sul modello di **Slay the Spire**.
- La rete di binari fa da struttura della mappa.
- Il lavoratore (schiavo) **non deve tornare in superficie**: tornare indietro è considerato punitivo.
- C'è una **meta progressione** tra una partita e l'altra.

---

## 4. Personaggio

- **Classi = corporazioni.** Ogni corporazione ha i propri tipi di lavoratori e di carretti.
- A inizio partita si scelgono **un lavoratore e un carretto** tra quelli della corporazione.
- Sia il lavoratore sia il carretto portano carte **in entrambi i mazzi** (scontro ed eventi), così da avere personalità.
- **Vita unica**: è la somma della vita del lavoratore e di quella del carretto.
- Si parte con **una sola corporazione**. Se aggiungerne altre lo si valuta dopo, in base al valore aggiunto rispetto all'impegno.

Nel resto del documento "personaggio" e "lavoratore" indicano la stessa cosa, così come "mezzo" e "carretto".

**Chi porta cosa**
- **La corporazione dà il tema.** I suoi personaggi e i suoi mezzi lo declinano in modi diversi.
- **Il personaggio ha uno stile di gioco suo**, che non dipende dalla velocità (esempi: pistole da caricare, magia occulta, tank fisico, evocatore).
- **Il mezzo fa la sua cosa usando la velocità**, e ogni mezzo la trasforma in qualcosa di diverso (esempi: scudo, danni).
- **Lo stile di gioco finale nasce dalla coppia**: lo stesso personaggio cambia mestiere a seconda del mezzo.

**Carte da Pilota e carte da Veicolo** (in corsa)
- Le carte del **personaggio** sono carte da **Pilota**: guidano. Spostano il mezzo (accelerano, frenano, cambiano binario) e preparano le mosse; di norma non fanno danno diretto.
- Le carte del **mezzo** sono carte da **Veicolo**: sono quello che il mezzo fa con la velocità (scudo, danni).
- I nemici a bordo di un mezzo seguono la stessa divisione: un'azione da pilota e una da mezzo per turno (§6.2).

**Statistiche di partenza** (i valori sono segnaposto)
- **Personaggio**: solo la **Vita**, per ora. Il suo carattere lo danno le carte e l'oggetto.
- **Mezzo**: **Vita**, **Velocità di partenza** (la casella da cui comincia in corsa), **Stazza** (quante caselle occupa e chi sposta chi negli scontri di fianco) e **Urto** (il danno che infligge quando è lui a colpire in uno scontro; chi colpisce ne subisce il 20%, vedi §6.4).

| Mezzo | Vita | Velocità di partenza | Stazza | Urto |
|---|---|---|---|---|
| ATSniffer42b | 40 | 4 | 1 | 9 |
| TurboDiesel69 | 30 | 2 | 1 | 5 |

La Stazza è 1 per entrambi per ora (decisione di Davide). L'urto dei nemici va da 4 a 10 (§6.3).

**Protagonista e supporto**
- **A piedi**: il personaggio è il protagonista; il mezzo sta fermo accanto e lo aiuta con le sue carte, e basta: non agisce da solo e non ha regole sue (decisione di Davide).
- **Sul mezzo (in corsa)**: il mezzo è il protagonista; il personaggio è a bordo e lo aiuta.

**Oggetto di partenza**
- Il personaggio e il mezzo hanno **ciascuno un proprio oggetto di partenza**, come la reliquia iniziale degli eroi di Slay the Spire.

**Meta progressione**
- Una parte riguarda il personaggio, una parte il mezzo. I contenuti sono da definire.

### 4.1 Prima corporazione: Absolute Treasure Corp.

Nomi introdotti da Davide come esempio e usati come base di lavoro. Tema: rottami e rifiuti.

| | Nome | Stile |
|---|---|---|
| Personaggio | **Junkiddo** | Agile: gioca tante carte e le consuma |
| Personaggio | **Junking** | Pilota dei doppi movimenti: si muove ora e prepara la mossa dopo (Turbo); a piedi scudo e bruciatura |
| Mezzo | **ATSniffer42b** | Genera scudo usando la velocità |
| Mezzo | **TurboDiesel69** | Genera danni usando la velocità |

Esempio di coppie: Junking con l'ATSniffer42b fa supporto e tank; con il TurboDiesel69 usa il Turbo per arrivare addosso al nemico. (L'esempio originale parlava di creature evocate: l'evocatore è stato tolto, vedi §4.3.)

**Mazzo di partenza di una coppia**: ogni personaggio e ogni mezzo porta sempre le sue 6 carte da scontro, qualunque sia il compagno. Il mazzo di partenza è la somma delle due metà (12 carte). Vale anche per le coppie incrociate: Junkiddo + TurboDiesel69 e Junking + ATSniffer42b.

Le carte e gli oggetti di ciascuno sono in §4.2 e §4.3.

### 4.2 Coppia di partenza: Junkiddo + ATSniffer42b

**Oggetti di partenza**
- **Junkiddo**: ogni volta che consuma una carta, un'altra carta costa 1 in meno (minimo 0).
- **ATSniffer42b**: ogni volta che perdi velocità, per qualunque motivo (carte proprie o colpi nemici), ottieni il doppio in scudo.

**Carte dell'ATSniffer42b** (ogni faccia ha il suo nome)

| In corsa | Effetto | A piedi | Effetto |
|---|---|---|---|
| **Frenata** | Scarico: freni fino a 3, 2 scudo per punto | **Portellone corazzato** | Ottieni scudo (meno) |
| **Carica euforica** | Perdi velocità, trasformi scudo in danno | **Paraurti rimovibile** | Trasformi scudo in danno (meno) |
| **Slancio in curva** | A regime: scudo pari alla velocità, senza consumarla | **Portellone corazzato** | Ottieni scudo (meno) |
| **Spinta frenetica** | Aumenti velocità, peschi | **Abbaglianti** | Fiacco a tutti i nemici |

**Carte di Junkiddo**

| Carta | In corsa | A piedi |
|---|---|---|
| **Iniezione** | Aumenta la velocità | Si consuma (nessun altro effetto: è voluto) |
| **Vandalismo** | Diminuisce la velocità, cambia binario | Si consuma, infligge molto danno |
| **Rifiuto affidabile** | Si consuma, ottieni velocità | Infligge danno |
| **Estasi** | Si consuma, ottieni velocità | Infligge danno per ogni carta consumata |

I doppioni (due "Portellone corazzato"; Rifiuto affidabile ed Estasi uguali in corsa) sono voluti.

**Mazzo da scontro di partenza**: 12 carte, nessuna carta base neutra.

| Junkiddo | Copie | ATSniffer42b | Copie |
|---|---|---|---|
| Iniezione | 2 | Frenata / Portellone corazzato | 2 |
| Rifiuto affidabile | 2 | Spinta frenetica / Abbaglianti | 2 |
| Vandalismo | 1 | Slancio in curva / Portellone corazzato | 1 |
| Estasi | 1 | Carica euforica / Paraurti rimovibile | 1 |

Che cosa vogliono dire "a regime" e "scarico" è scritto in §6.

### 4.3 Seconda coppia: Junking + TurboDiesel69

**Junking non è più un evocatore** (decisione di Davide). Le creature di rottami e i pezzi montati sono stati tolti. Ora è un pilota che fa **doppi movimenti**: una mossa subito e una preparata per il turno dopo, grazie al **Turbo** (§6.1). A piedi lavora di scudo e bruciatura.

**Oggetti di partenza** (anche gli oggetti possono avere due facce)
- **Junking, in corsa**: quando ottieni velocità col Turbo, infliggi bruciatura al nemico se è sul tuo stesso binario.
- **Junking, a piedi**: quando perdi scudo per un danno (non quando svanisce da solo a inizio turno), la prossima bruciatura che infliggi vale di più.
- **TurboDiesel69**: ogni volta che una carta di questo mezzo infligge danno oltre lo scudo avversario, ottieni 1 velocità.

**Carte di Junking** (6 carte, una copia ciascuna)

| Carta | In corsa | A piedi |
|---|---|---|
| **Manovra esperta** | Scarico: freni fino a 3, ottieni Turbo pari alla velocità persa, più 1 | Infligge danno |
| **Sorpasso da re** | Cambi binario, ottieni Turbo (poco) | Infligge danno |
| **Sputafuoco** | Bruciatura al nemico, solo se è sul tuo stesso binario | Infligge bruciatura |
| **Paraurti di fortuna** | Aumenta la velocità, ottieni scudo (poco) | Ottieni scudo |
| **Fuorigiri** | +3 velocità, ottieni Guasto 3 | Infligge danno |
| **Testacoda** | Perdi velocità, cambi binario | Ottieni scudo |

"Manovra esperta" è di Davide. Gli altri cinque nomi ed effetti sono **proposte di Claude da confermare**: Davide aveva chiesto di proporli. Delle 8 carte abbozzate da Davide ne sono rimaste 6 (due erano in più).

**Carte del TurboDiesel69** (ogni faccia ha il suo nome)

| In corsa | Effetto | A piedi | Effetto |
|---|---|---|---|
| **Accelerata appariscente** | Aumenta la velocità, aumenta il danno per questo turno | **Clacson** | Fragile a tutti i nemici |
| **Inchiodata d'emergenza** | Scarico: freni fino a 3, 4 scudo per punto | **Clacson** | Fragile a tutti i nemici |
| **Sgasata nera** | A regime: +1 velocità, poi 2 danni più la velocità | **Rombo intimidatorio** | Infliggi danno (poco) |
| **Schianto in derapata** | Scarico: freni fino a 5, 4 danni per punto | **Idraulica d'eccellenza** | Ottieni Forza |

**Mazzo da scontro di partenza**: 12 carte, nessuna carta base neutra.

| Junking | Copie | TurboDiesel69 | Copie |
|---|---|---|---|
| Manovra esperta | 1 | Sgasata nera / Rombo intimidatorio | 2 |
| Sorpasso da re | 1 | Schianto in derapata / Idraulica d'eccellenza | 2 |
| Sputafuoco | 1 | Accelerata appariscente / Clacson | 1 |
| Paraurti di fortuna | 1 | Inchiodata d'emergenza / Clacson | 1 |
| Fuorigiri | 1 | | |
| Testacoda | 1 | | |

Fragile, Forza, Bruciatura, Turbo e Guasto sono descritti in §6.1.

---

## 5. I due mazzi (ispirato a Shroom and Gloom)

- **Mazzo da scontro**: usato nei combattimenti.
- **Mazzo eventi esterni**: usato negli eventi fuori dagli scontri.
- Negli scontri si usa **solo** il mazzo da scontro.
- Entrambi i mazzi contengono carte sia del personaggio sia del mezzo.

**Le due facce di una carta**
- Ogni carta ha **due effetti**: uno **"in corsa"** e uno **"a piedi"**. Vale quello dello scontro in cui ci si trova.
- Non è una regola che uno dei due sia la versione ridotta dell'altro: possono essere due effetti diversi, entrambi interessanti.
- Le due facce possono avere nomi diversi.

**Consumare**
- Una carta consumata **non è più giocabile fino alla fine dello scontro**.

---

## 6. Combattimento

| Elemento | Regola |
|---|---|
| Energia | Fissa per turno, come in Slay the Spire |
| Velocità del carretto | Secondo valore, ispirato ai Turbo Duel di Yu-Gi-Oh! 5D's (vedi sotto) |
| Pesca | La mano si scarta a fine turno |
| Difesa | Blocco che svanisce |
| Intenzioni dei nemici | Visibili |
| Mazzo | Solo il mazzo da scontro |

**Carica e scarica: come funziona la corsa** (deciso con Davide)

L'energia decide *quante* carte giochi, la velocità *quanto valgono*. Il progetto completo, con numeri e misure, è in `docs/superpowers/specs/2026-12-22-corsa-carica-e-scarica-design.md`.
- **Carte a regime**: valgono di più quanto più corri, e non consumano velocità (Sgasata nera, Slancio in curva).
- **Carte di scarico**: bruciano velocità fino a un tetto, e valgono per ogni punto bruciato davvero (Schianto in derapata, Inchiodata d'emergenza, Frenata, Manovra esperta). Vogliono almeno un punto da bruciare: con un nemico attaccato dietro sullo stesso binario sono spente.
- **L'ordine conta**: prima si sale e poi si scarica, o il contrario, e il risultato cambia.
- **Sfondare il limite è un azzardo che conviene** (scelta di Davide): chiudere il turno oltre costa 3 vita per punto, che lo scudo non ferma, ma lascia più velocità per il turno dopo.
- **In mano le carte dicono il numero del momento**; la regola sta scritta in piccolo in fondo alla carta.

**Velocità (accelerazione e frenata)**
- **Ogni mezzo ha la sua velocità di partenza**, da cui comincia ogni scontro in corsa: ATSniffer42b 4, TurboDiesel69 2. Il TurboDiesel parte più indietro proprio perché ha molte carte che accelerano. (Prima la velocità partiva da zero: con i binari non regge più, perché si comincerebbe sul bordo di fondo.)
- Sale **da sola ogni turno** e anche **con le carte**.
- Scende quando si subiscono colpi (dal riferimento del Turbo Duel).
- Alcune carte richiedono una velocità minima, altre la consumano (dal riferimento del Turbo Duel).
- **Troppa velocità punisce**: situazioni ambientali o effetti puniscono chi va troppo veloce.
- Alcuni **eventi o condizioni** possono far partire uno scontro con un **bonus di velocità**.
- **Anche i nemici in corsa hanno una velocità.** Da soli non superano mai il limite: frenano prima dei tratti stretti. Se li spingi tu oltre, pagano 3 vita per punto all'inizio del loro turno, prima di agire (dettagli in §6.2).

### 6.1 Effetti di stato

Elenco approvato da Davide. Sono modi alternativi di vincere, oltre al danno diretto. Valori e dettagli sono da definire.

**Dal genere**

| Effetto | Cosa fa |
|---|---|
| **Forza** | Aumenta i danni per tutto lo scontro |
| **Fragile** | Il nemico subisce più danni |
| **Fiacco** | Il nemico infligge meno danni |
| **Bruciatura** | Danno a ogni turno, che cala col tempo |
| **Spine** | Chi ti colpisce si fa male |
| **Condanna** | Si accumula sul nemico; quando supera la vita che gli resta, muore |

**Propri di questo gioco**

| Effetto | Cosa fa |
|---|---|
| **Deragliamento** | Dai velocità al nemico per fargli sfondare il limite del tratto: si fa male da solo |
| **Stallo** | Un nemico portato a velocità zero perde o indebolisce la sua azione |
| **Slancio** | Bonus che cresce finché non perdi velocità; si azzera al primo colpo subito |
| **Ruggine** | Si accumula sul nemico e gli mangia lo scudo a ogni turno |
| **Turbo** | A inizio del tuo prossimo turno ottieni altrettanta velocità, poi si azzera |
| **Guasto** | Il contrario del Turbo: a inizio turno perdi altrettanta velocità, poi si azzera. Turbo e Guasto si annullano a vicenda |
| **Scarto** | Bonus che crescono con le carte consumate nello scontro |

Già assegnati: Fragile (Clacson), Forza (Idraulica d'eccellenza), Bruciatura (Sputafuoco e oggetto di Junking), Fiacco (Abbaglianti), Turbo (Manovra esperta, Sorpasso da re), Guasto (Fuorigiri).

Tolti insieme all'evocatore: Ricarica (ridava cariche ai pezzi montati) e Bersaglio (più danno da creature e pezzi).

---

### 6.2 Binari affiancati (idea di Davide, in prova sul prototipo)

Nasce da un dubbio di Davide: le due facce delle carte, da sole, sono "carte in più" e non una meccanica che fa spiccare il gioco. Questa è l'idea da provare per dare al gioco in corsa qualcosa di suo.

- In corsa ci sono **più binari affiancati** (due o tre). Il giocatore sta su uno, il nemico su un altro.
- Ogni binario è una fila di **10 caselle**. La casella in cui si sta è la velocità: chi ha più velocità sta più avanti.
- **Accelerare** fa avanzare di una casella, se la strada è libera.
- **Chi è già sul bordo davanti e accelera** non avanza: sono tutti gli altri a scivolare indietro di una casella (con più nemici: tutti, decisione di Davide).
- **Chi dovrebbe scivolare indietro ma è già in fondo** prende danno.
- **Il limite del tratto** resta com'era, trasposto: a fine turno il giocatore prende danno se sta oltre la casella del limite. I nemici pagano all'inizio del loro turno, poi rallentano fino al più basso tra questo limite e il prossimo. Se gli stai attaccato dietro non possono frenare, e al turno dopo pagano ancora: è una giocata voluta.
- **Scontro**: avviene ogni volta che una casella già occupata sta per essere occupata da un altro mezzo. **Entrambi subiscono danno**: chi viene colpito subisce X, chi colpisce il 20% di X (arrotondato all'intero più vicino, minimo 1; §6.4). X è l'**Urto** del mezzo che colpisce (§4). Lo scudo assorbe. Vale anche **tra due nemici** (decisione di Davide): si tamponano, si urtano di fianco e si spingono come col giocatore.
- **Scontro da dietro**: chi avanza con l'altro davanti sullo stesso binario lo colpisce e lo spinge avanti, così avanzano entrambi.
- **Scontro di fianco** (cambiando binario dentro una casella occupata): se chi colpisce è **più grosso**, sposta l'altro sul binario accanto e ne prende il posto; se è **pari o più piccolo**, lo scontro avviene ma resta sul suo binario.
- **Contro il muro**: chi viene spostato di lato e non ha un binario dove andare sbatte contro il muro: prende danno come chi finisce oltre il fondo, e perde 1 velocità.
- **Velocità zero**: una carta che toglie una velocità fissa **non si può attivare** se non ne hai abbastanza; uno scarico vuole almeno un punto da bruciare. Chi perde velocità per altri motivi (Guasto, muro, spinta indietro) quando è già a zero prende danno.
- **Il retro dei mezzi lunghi conta per la velocità zero**: una trivella da due caselle è "in fondo" quando la sua coda tocca il fondo.
- **Si cambia binario con le carte** (carte da Pilota). Il pulsante di prova è stato tolto.
- **La posizione di norma non decide se una carta può colpire.** Unica eccezione ammessa, come compromesso: qualche effetto vale solo **sullo stesso binario** (Sputafuoco, oggetto di Junking). Niente regole più fini di così, per non complicare.
- **I nemici grossi occupano più caselle.** La trivella ne vale due: la sua velocità è la casella del muso, e la coda sta in quella dietro. Sullo stesso binario ci si scontra con la coda.
- **Ogni nemico a bordo di un mezzo fa due cose per turno**: una da pilota (accelera, frena o cambia binario) e una da mezzo (attacca, si difende e così via). Entrambe sono visibili prima che le faccia: la mossa mostrata è di quante caselle si sposterà davvero, e si aggiorna mentre giochi. Il cambio di binario e il salto del ragno hanno un'icona loro. Se la mossa finirà addosso a te, icona e numero sono rossi.
- **La scenografia rispetta i binari**: nella scena ci sono due binari affiancati, e mezzo e nemico stanno ciascuno sulla sua casella e sul suo binario. Ogni casella ha una lunghezza fissa, a terra si vedono solo le caselle dove si prende danno, come riquadri rossi con una grande X chiara che lampeggia, e la telecamera si allontana quanto serve per tenere dentro entrambi.
- Sullo schermo **i binari stanno in verticale a sinistra**, stretti (si corre verso l'alto). I tratti in arrivo restano nella fascia in alto. Le reliquie a destra.

Ancora da decidere:
- Quanto danno fanno il bordo e lo scontro (X), e quando il nemico cambia binario (segnaposto nel prototipo).
- **Quanti binari.** Possono essere più di due; il prototipo ne ha due. Con due soli binari, ogni spinta di lato finisce contro il muro. Con tre o più, le carte che cambiano binario dovranno far scegliere la direzione.

### 6.3 Nemici singoli e in gruppo (in prova sul prototipo)

Richiesta di Davide: nemici sia singoli sia in gruppo, **in entrambi gli scontri** (in corsa e a piedi), con modelli 3D nuovi fatti a codice. I nemici li ha fatti proporre a Claude: nomi, numeri e comportamenti sono **proposte da confermare**.

| Scontro | Nemico | Tipo | Vita | Cosa fa |
|---|---|---|---|---|
| In corsa | **Trivella automatica** | singolo (esistente) | 50 | 2 caselle, urto 7. Attacchi (al massimo 11) e difesa |
| In corsa | **Carro esattore** | singolo | 50 | Vagone blindato della Compagnia che riscuote i debiti. 2 caselle, urto 9. Si mette sul tuo binario e frena per farsi tamponare mentre è coperto; "pignoramento": ti mette Guasto 2 |
| In corsa | **Carrelli predoni** | gruppo di 3 | 17 l'uno | Draisine di scavatori rivali. 1 casella, urto 4, colpi piccoli, guidano molto |
| In corsa | **Granchio cingolato** | singolo | 50 | Guscio a cupola su un cingolo, due lanciarottami a tamburo. 1 casella, urto 7: raffiche piccole (3 x 3), un colpo da 11 e si chiude nel guscio |
| In corsa | **Sfere sparabulloni** | gruppo di 2 | 25 l'una | Palle corazzate con lo sparabulloni. 1 casella, urto 5. Un turno prendono la mira (scudo 4), quello dopo sparano 8; in coppia una mira mentre l'altra spara |
| In corsa | **Ragno a muro** | singolo | 75 | Largo quanto i due binari, urto 10. Avanza, indietreggia e salta (vedi sotto) |
| A piedi | **Creatura dello strato** | singolo (esistente) | 50 | Attacchi (al massimo 11) e difesa |
| A piedi | **Creatura del fondo** | boss | 125 | La creatura, più grande. Colpisce (10, 6 x 2, 16), si difende e a ogni giro di cinque turni si dà Forza 3: più la lotta dura, più fa male |
| A piedi | **Custode di ottone** | singolo | 50 | Automa di una civiltà sepolta negli strati: si difende, si dà Forza 2, poi colpisce forte |
| A piedi | **Larve dell'avidità** | gruppo di 3 | 17 l'una | Vermi della vena viva del pianeta: colpi piccoli, e a turno danno Forza 1 a tutto il gruppo |

Granchio, sfere e ragno sono modelli presi come spunto da immagini di riferimento di Davide, senza copiarle; Davide ha chiesto di metterli negli scontri. Come si presentano (granchio da solo, due sfere insieme, ragno da solo) e le regole del ragno sono scelte di Davide; i numeri sono proposte di Claude.

**Il ragno a muro** (scelte di Davide)
- **Sta a cavallo dei due binari**, su una casella: la occupa su entrambi. Non lo si supera cambiando binario, è sempre "sul tuo binario" (Sputafuoco lo colpisce sempre) e non cambia mai binario.
- Quando avanza urta chi ha davanti su qualunque binario, anche due mezzi insieme, e li spinge.
- **Salto** (mossa da pilota): salta di 3 caselle avanti o indietro, scavalcando chi c'è in mezzo. Chi sta dove atterra è **schiacciato**: prende il suo urto (lo scudo assorbe) e arretra di una casella; se è già in fondo prende anche il danno del fondo. Se il posto resta occupato, atterra nella prima casella libera tornando verso dove era partito.

**Regole dei gruppi**
- Ogni nemico ha vita, scudo, stati, intenzione e (in corsa) mossa da pilota suoi, tutti visibili sopra di lui.
- Nel turno dei nemici agiscono uno dopo l'altro.
- In un gruppo ognuno parte da un punto diverso delle sue intenzioni, così non fanno tutti la stessa cosa nello stesso turno.
- Si vince quando sono a terra tutti. Chi è a terra lascia libera la sua casella.
- Nuove intenzioni dei nemici: **Forza** (a sé o a tutto il gruppo) e **uno stato sul giocatore** (per ora solo il Guasto).

**Bersaglio delle carte**
- Le carte che colpiscono un nemico solo (danni, Bruciatura, effetti sulla velocità o sullo scudo del nemico) **si mirano**. Davide ha chiesto di provare entrambi i modi, che funzionano insieme:
  - **trascinare** la carta sul nemico;
  - **clic** sulla carta, che resta alzata, poi **clic** sul nemico (clic altrove, tasto destro o Esc per lasciarla).
- Fragile e Fiacco valgono **per tutti i nemici**, come dicono le carte ("a tutti").
- Le carte "solo sullo stesso binario" (Sputafuoco) si possono mirare solo su chi ti corre accanto. L'oggetto di Junking in corsa brucia ogni nemico sul tuo binario.
- Con un nemico solo, o uno solo colpibile, non c'è niente da scegliere.

**Sulla mappa**: ogni nodo sceglie uno scontro del suo tipo, sempre lo stesso per lo stesso nodo. Il fondo dello strato ha un nemico suo, che non esce negli altri nodi.

Ancora da decidere: quali nemici restano e quali cambiano; quanto spesso compaiono i gruppi; se i gruppi misti (un capo con gregari) servono; se il fondo dello strato avrà un'idea e un modello suoi; se il ragno deve occupare più di una casella in lunghezza (ora le zampe, più lunghe di una casella, sfiorano chi gli sta accanto).

### 6.4 Bilanciamento: la base (decisioni di Davide)

Da qui si ricavano tutti i numeri dello scontro. I numeri della corsa (nemici, urti, contraccolpo, bordo e muro) e dello scontro a piedi (carte e nemici) sono ricalcolati su questa base.

**Scala**: 1 energia vale circa **5 danni** o **5 scudo**. Un attacco base da 1 energia, senza altri effetti, fa 5. Una carta va oltre solo se ha un prezzo in più (si consuma, costa velocità, vale solo sullo stesso binario); Forza e Fragile si sommano dopo.

**Velocità**: è sia una **posizione** sui binari sia una **risorsa** che le carte consumano.

**Più strade per vincere**: non tutte le coppie devono avere carte che fanno danno diretto in corsa. Un mazzo di manovre (accelerare, cambiare binario, frenare) deve poter vincere con scontri tra mezzi, bordo e limite del tratto, come un mazzo d'attacco.

**Listino dei prezzi** (per costruire le carte; 1 energia = 5 punti)

| Cosa | Prezzo |
|---|---|
| 1 danno o 1 scudo | 1 punto |
| +1 velocità ottenuta | 2 punti |
| Velocità persa come costo della carta | +2 punti per ogni velocità |
| Pesca 1 carta | 2-3 punti |
| "Si consuma" | +2 punti |
| "Solo sullo stesso binario" | +2 punti |

Esempio: una carta da 1 energia che fa perdere 2 velocità vale 5 + 4 = 9 scudo.

**Obiettivi di uno scontro giocato bene**

| Scontro | Durata | Vita persa (sulla vita massima) |
|---|---|---|
| Normale | 4-6 turni | 10-15% |
| Élite | 6-8 turni | 25-35% |
| Boss | 10-12 turni | 40-50% |

**Valori di riferimento** (obiettivi da cui partire per carte e nemici)

| Giocatore | |
|---|---|
| Energia | 3 a turno |
| Carte pescate | 5 a turno |
| Vita (personaggio + mezzo) | circa 60 |
| Danno medio inflitto | circa 10 a turno |

| Nemico | Vita | Danno medio a turno | Colpo più forte |
|---|---|---|---|
| Normale | circa 50 | 7-8 | circa 11 |
| Élite | circa 75 | circa 10 | circa 16 |
| Boss | circa 125 | circa 12, in crescita | circa 20 |

| Fonte di danno (in corsa) | Valore | Lo scudo para? |
|---|---|---|
| Urto | circa 7 | sì |
| Contraccolpo di chi colpisce | 20% dell'Urto, all'intero più vicino, minimo 1 | sì |
| Bordo / muro | 5 | no |
| Oltre il limite del tratto | 3 per punto | no |

**La corsa sulla base: come sta** (misurata con `tests/misura_corsa.gd` e giocatore attento simulato, 22/12/2026)

| | Obiettivo (normale) | Misurato |
|---|---|---|
| Vita persa | 10-15% | 8-17% secondo la coppia |
| Durata | 4-6 turni | **2-3 turni** |
| Danno inflitto a turno | circa 10 | **circa 20-25**, da un terzo a quattro quinti dagli urti |
| Vittorie passando sempre il turno | nessuna | nessuna |
| Vittorie giocando a caso | non fissato | 97-100% |

Scelte di Claude, da confermare:
- i gruppi valgono come un nemico solo e si dividono la vita. I predoni in tre picchiano più di 7-8 a turno (10-11 finché sono tutti in piedi): col danno ridotto si vinceva passando il turno;
- il ragno sta sulla riga degli élite, perché i suoi colpi (10, 6 x 2, 16) erano già quelli. Sulla mappa però esce ancora come uno scontro normale;
- gli urti sono scesi tutti in proporzione, da 8 a 7 di media.

Ancora aperto:
- **La durata.** Tre energie a 5 danni l'una fanno già 15 danni a turno, più gli urti: 50 vita finiscono in 2-3 turni. Prove fatte, non messe nel gioco:
  - nemici con metà vita in più (circa 75): 3-4 turni, vita persa 14-27%;
  - come sopra, e una carta fa al massimo un urto per nemico (oggi +3 velocità ne fa tre): 3-5 turni, vita persa 15-29%.
- **Due carte sopra il listino**, lasciate com'erano perché approvate con "carica e scarica": Slancio in curva (scudo pari alla velocità per 0 energia) e Sgasata nera (+1 velocità e 2 danni più la velocità per 1 energia). Riportarle nel listino cambia la durata di pochi decimi di turno.
- **La vita del giocatore**: le coppie vanno da 60 a 80, la base dice circa 60. Cambiarla tocca anche lo scontro a piedi.

**Lo scontro a piedi sulla base: come sta** (stesso giocatore simulato, 23/12/2026)

| | Obiettivo (normale) | Misurato |
|---|---|---|
| Vita persa | 10-15% | 10-17% secondo la coppia |
| Durata | 4-6 turni | 4,8 di media: da 2,7 (Junkiddo + TurboDiesel69) a 7,1 (Junking + ATSniffer42b) |
| Vittorie passando sempre il turno | nessuna | nessuna |
| Vittorie giocando a caso | non fissato | 100%, perdendo il 19-31% della vita |

**Il fondo dello strato sulla base: come sta** (stesso giocatore simulato, mazzo di partenza e vita piena, 23/12/2026)

| | Obiettivo (boss) | Misurato |
|---|---|---|
| Vita persa | 40-50% | 47% di media: 43% Junkiddo + ATSniffer42b, 45% Junkiddo + TurboDiesel69, 38% Junking + ATSniffer42b, 64% Junking + TurboDiesel69 |
| Durata | 10-12 turni | 9,6 di media: da 4,8 (Junkiddo + TurboDiesel69) a 13,8 (Junking + ATSniffer42b) |

Sono 12 partite per coppia: le percentuali possono spostarsi di qualche punto.

**Junkiddo + TurboDiesel69 è la coppia veloce.** A piedi non ha carte scudo: tutto quello che gioca attacca, e il mazzo si assottiglia consumando. Per questo chiude in meno turni delle altre, pagando la stessa vita. Provato ad abbassare Fragile, Forza, Rombo, Vandalismo, Rifiuto affidabile ed Estasi, da soli e in gruppo, e a darle una carta scudo: la durata cambia di pochi decimi di turno, e i tagli al TurboDiesel69 fanno perdere a Junking fino all'82% della vita col boss. Resta solo Estasi più bassa, che porta le due coppie di Junkiddo sull'obiettivo del boss.

Le carte a piedi, ricalcolate sul listino: attacchi base 5 (Rifiuto affidabile, Manovra esperta, Sorpasso da re), Fuorigiri 6, scudi 5 (Portellone corazzato, Paraurti di fortuna, Testacoda), Sputafuoco 3 bruciatura, Estasi 2 più 3 per carta consumata. Sopra il listino resta solo Vandalismo: 10, perché deve fare "molto danno". Gli effetti non sono cambiati.

---

## 7. Eventi esterni

- Esempi: scavare un punto, riparare la ferrovia danneggiata per avanzare.
- Logica ispirata alle stanze trappola di For the King: sono pensate per danneggiare, ma **non bloccano mai**.
- Esiti:
  - **caso peggiore**: si subiscono danni, ma si passa comunque;
  - **con la carta giusta** nel mazzo: si evita il danno;
  - **in alcuni casi**: si ottiene un bonus.

---

### 7.1 Luoghi (primi nodi semplici, in prova sul prototipo)

Sono i primi nodi della mappa che non sono scontri. Non usano il secondo mazzo: si entra, si sceglie, si riparte. I quattro tipi sono di Davide.

- Sulla mappa sono **quattro nodi distinti**, ognuno con la sua icona: si vedono prima di sceglierli, quindi si pianifica il percorso.
- Ogni luogo ha **una scena sua**, con il personaggio e il mezzo dentro. Le scene devono essere piene di oggetti e avere ognuna una forma diversa (richiesta di Davide), mescolando tre stili in modo coerente: rottami arrangiati, rovine della vecchia compagnia, bancarelle abusive.
  - **Infermeria**: una tenda da campo abusiva, con teli a strisce, lanternine e una croce al neon.
  - **Banco da lavoro**: una fucina di rottami, con fornace, tubi, ingranaggi e parete degli attrezzi.
  - **Deposito**: il caveau della vecchia compagnia, con la porta blindata tonda, il colonnato e i cristalli.
  - **Rimessa**: un'officina in lamiera, con saracinesca, paranco col motore appeso e frecce al neon.
- In ogni luogo si fa **una cosa sola**, oppure si riparte senza fare niente.

| Luogo | Cosa si fa | Segnaposto |
|---|---|---|
| **Infermeria** | Cura | Ridà il 30% della vita massima |
| **Banco da lavoro** | Si potenzia una carta: migliorano **entrambe le facce** | Di quanto: danni e scudo +3, stati +1 (Guasto -1), velocità guadagnata +1, pesca +1, scarichi +1 per ogni punto bruciato; una faccia senza niente da migliorare costa 1 energia in meno |
| **Deposito** | Si prende una reliquia | Le reliquie le detta Davide: per ora ce n'è **una sola di prova** (Borraccia ammaccata: dopo ogni scontro vinto recuperi 3 vita) |
| **Rimessa** | Si potenzia il mezzo: una modifica a scelta fra tre | Corazza (+8 vita massima), Avviamento (+1 velocità di partenza), Sperone (+2 urto) |

Nomi dei luoghi, nomi delle tre modifiche e tutti i numeri sono **proposte di Claude da confermare**. Una carta potenziata si riconosce dal "+" dopo il nome e non si può potenziare due volte. Se ne hai più copie, il banco ne migliora una sola.

**Si modificano in Officina** (richiesta di Davide). Ogni luogo è una scenografia come quelle degli scontri: si crea da SCENOGRAFIE con i pulsanti +INFERM, +BANCO, +DEPOSI, +RIMESS e nasce già arredata. La scena è fatta di pezzi (la tenda, la brandina, la fornace, la porta blindata...) che si spostano, girano, scalano, copiano e tolgono come gli altri oggetti; si possono aggiungere oggetti e luci, spostare personaggio e mezzo, cambiare inquadratura e cielo. "Prova luogo" apre il luogo vero. Finché non se ne salva una, il gioco usa la scena di partenza.

Ancora da decidere: le reliquie vere; quanto spesso compare ogni luogo; se la Rimessa può toccare anche la Stazza; se i luoghi costano qualcosa.

---

## 8. Idee rimandate o proposte non decise

Proposte emerse nella discussione, **non approvate**. Non vanno implementate senza una decisione esplicita.

- **Avidità come risorsa** (rimandata): poter spendere oltre l'energia pagando in avidità. Versione ridotta proposta: costo in avidità solo su alcune carte, con effetto limitato al singolo scontro. Da provare sul prototipo.
- **Aggancio lavoratore-carretto**: bonus giocando di seguito una carta del lavoratore e una del carretto.
- **Esempi di punizione per la troppa velocità**: tratti come curve, gallerie o ponti con un limite oltre il quale si subiscono danni; nemici che colpiscono più forte sopra una certa soglia.
- **Convogli automatici** della vecchia compagnia che girano ancora secondo un orario nelle linee profonde.
- **Servitù per debito** come variante di tono alla schiavitù.
- **Strati come atti** della mappa, ognuno con un'estetica propria.

**Accantonate**: carte "peso" per il bottino, montacarichi per mettere al sicuro le reliquie.

---

## 9. Da decidere

- Tipi di carta, ruolo della posizione nello scontro.
- I valori numerici degli stati, da ricalcolare sulla base fissata in §6.4. I punti aperti della corsa sono in fondo a §6.4.
- Costi in energia e valori numerici delle carte delle due coppie.
- Effetti di stato (§6.1): quali usa la prima corporazione, quali restano per le successive, e i loro valori.
- Numero massimo di creature in campo e di pezzi montati.
- Come i nemici scelgono chi colpire quando ci sono creature in campo.
- Nemici (§6.3): quali restano, quanto spesso compaiono i gruppi.
- Binari affiancati (§6.2): se l'idea regge alla prova, e i punti ancora aperti.
- Carte da trovare in partita e carte da evento.
- Struttura della mappa e contenuti della meta progressione (di personaggio e di mezzo).
- Tipi di evento e come si risolvono nel dettaglio con le carte.

---

## 10. Primo prototipo (suggerimento di partenza, da confermare)

Obiettivo: capire se la velocità rende gli scontri divertenti, prima di costruire altro.

1. Una schermata di scontro con: energia, velocità, pesca e scarto, blocco, vita unica.
2. Un solo nemico con intenzioni visibili.
3. 10-15 carte segnaposto, alcune che alzano la velocità, alcune che la richiedono, alcune che la consumano.
4. Una regola semplice di punizione per la troppa velocità.
5. Solo dopo: un evento esterno con i tre esiti (danno, nessun danno, bonus).

Niente grafica definitiva: forme e testo bastano.
