# FerryFeverForever — cose di cui occuparci

Lista di lavoro, da aggiornare man mano. Le decisioni prese vanno poi riportate in `DESIGN.md`.

Ordine deciso da Davide: si parte dal blocco 3 (struttura della partita), puntando prima a dargli senso e personalità sul piano visivo. I blocchi 1 e 2 vengono dopo. Poi Davide ha chiesto di lavorare sulle carte e sullo scontro: il blocco 1 è ripartito.

---

## 1. Il cuore del gioco: lo scontro — IN CORSO

- **La base del bilanciamento**: FATTO (`DESIGN.md` §6.4). Scala (1 energia ≈ 5 danni), durata e vita persa per tipo di scontro, valori di riferimento, contraccolpo al 20%.
  - Da fare: ricalcolare carte, nemici, stati e limiti su questa base.
  - **Da decidere con Davide**: i numeri della corsa (`DESIGN.md` §6.3) sono stati scelti senza questa base e non la rispettano. Vita dei nemici 72-120 contro circa 50 per uno normale; contraccolpo nel gioco ancora al 75%; giocando con attenzione il computer perde il 41-54% della vita invece del 10-15%, in 3-5 turni invece di 4-6.
- FATTO, DA GIOCARE — **La corsa: carica e scarica** (`DESIGN.md` §6). La velocità decide quanto valgono le carte, sfondare il limite è un azzardo che conviene, i nemici frenano da soli e pagano se li spingi tu. Passando il turno non si vince più, salvo per un soffio contro i predoni con l'ATSniffer42b. Si misura con `tests/misura_corsa.gd`.
  - Da fare: Davide gioca qualche scontro e dice se è divertente.
- PASSO SUCCESSIVO — **Lo scontro a piedi**: ora è lo stesso gioco senza velocità, e si vince quasi sempre anche giocando a caso. Cosa prende il posto della velocità?
- **Regole ancora aperte**: gli altri effetti di stato di `DESIGN.md` §6.1.
- **Tutti i numeri**: energia, carte pescate, carte a piedi e nemici a piedi sono ancora segnaposto.

## 2. Identità e contenuti — rimandato

- **La prima corporazione**: chi è, che lavoratori e che carretti ha.
- **Il terzo elemento passivo** (tipo reliquia iniziale): esiste o no.
- **Nemici**: IN PROVA (`DESIGN.md` §6.3). Ci sono nemici singoli e in gruppo in entrambi gli scontri: trivella, carro esattore, carrelli predoni (in corsa); creatura, custode di ottone, larve dell'avidità (a piedi). Si sceglie il bersaglio trascinando la carta o con due clic.
  - Da confermare: i quattro nemici nuovi sono proposte di Claude, come trivella e mostro.
  - Da fare: gruppi misti, il fondo dello strato vero, quanto spesso compaiono i gruppi.
  - FATTO — I tre modelli di nemici su rotaia (granchio cingolato, sfera sparabulloni, ragno a muro), presi come spunto da immagini di riferimento di Davide, sono negli scontri in corsa: granchio da solo, due sfere insieme, ragno da solo (`DESIGN.md` §6.3). Il ragno sta a cavallo dei due binari e salta schiacciando chi trova dove atterra. Modelli in `scripts/models_rotaia.gd` (la tavola `proposte/nemici.tscn` li mostra ancora da soli); in scontro in `anteprima/nemici-rotaia-in-scontro.png`.
    - Da decidere: i numeri sono proposte; il ragno occupa una casella ma le sue zampe sono più lunghe e sfiorano chi gli sta accanto.
- **Le carte vere**: quelle attuali sono segnaposto, comprese le tre aggiunte per lo scontro a piedi.
- **Le proposte in sospeso** del documento: avidità come risorsa, aggancio lavoratore-carretto, convogli automatici, servitù per debito.

## 3. Struttura della partita — IN CORSO

- **La mappa**: FATTO in prima versione. Scelto lo spaccato del pianeta, con rete ramificata; è collegata agli scontri e la vita si porta da uno all'altro.
  - Da confermare: i tipi di nodo, quattro strati in una sola mappa, il nodo finale.
  - Da fare: le scene di scontro non cambiano ancora in base allo strato.
- **Gli eventi esterni** e il secondo mazzo: non esistono ancora.
- **Ricompense** dopo gli scontri e crescita del mazzo.
- **Meta progressione** tra una partita e l'altra.
- **Quando si combatte sui binari e quando a piedi.**

## 4. Aspetto — IN CORSO (priorità attuale)

Piano per lo stile a pixel, deciso con Davide. Risoluzione scelta: 480x270, gioco a 1920x1080.

1. FATTO — Griglia unica per scena, scritte, carte e mappa.
2. FATTO — Contorno ricavato dalla forma invece che dal colore.
3. FATTO — Telecamera senza prospettiva, agganciata alla griglia, con compensazione della frazione di pixel: i pixel non strisciano più e il movimento resta fluido.
4. FATTO — Tavolozza di 40 colori (`scripts/palette.gd`) con retinatura ordinata, ancorata al mondo. Vale per scontri, vetrina del menu e mappa. Da rivedere insieme: i colori scelti e quanta retinatura.
5. FATTO in prima versione — Luce calda sul mezzo del giocatore, lampo di luce e schegge sui colpi, lampada che tremola, scintille legate alla velocità, fumo che si dissolve. Non toccati: gli aloni (restano a cerchi retinati) e il pulviscolo.

Stile dell'interfaccia, deciso con Davide a partire da un video di riferimento: fondo nero, carattere a spaziatura fissa (Departure Mono), parole chiave colorate, riquadri sottili con la linea che indica l'oggetto, aloni a retinatura. Carte scure in corsa e chiare a piedi, con il carattere piccolo per nomi e regole.

- FATTO — Scontro. Regola: la scena si deve vedere. In alto il turno e, in corsa, il pannello del percorso (i tratti come caselle su un binario, col cartello del limite); vita e intenzione attaccate alle unità; tachimetro circolare ed energia in un angolo, mazzo e fine turno nell'altro.
- FATTO — Mano a ventaglio: le carte si alzano e si raddrizzano sotto il puntatore, le vicine fanno posto, e si giocano trascinandole sulla scena (o con un clic).
- FATTO — Effetti in movimento: l'intenzione del nemico si scrive lettera per lettera, annuncio del turno, la vita persa resta chiara un attimo, bordi rossi quando vieni colpito, barra del nemico che trema, aloni che pulsano, traversine che scorrono con la velocità.
- FATTO — Regia: niente stacchi. La telecamera si sposta piano fra le inquadrature delle scenografie fatte nell'officina per quel tipo di scontro (oggi due in corsa e due a piedi): resta qualche secondo su una, poi scivola fino all'altra.
- FATTO — Reliquie con icona in alto a sinistra, sotto il turno. Energia attaccata al tachimetro. In basso a destra i tre mucchi (mazzo, scarti, consumate) col numero di carte e il fine turno; premendo un mucchio si apre l'elenco delle sue carte.
- Da fare — Le icone delle reliquie sono segnaposto.
- FATTO — Enfasi nello scontro. I colpi si sentono in proporzione al danno: fermo immagine brevissimo, scossa, schegge, lampo, contraccolpo di chi è colpito e numero più grande per i colpi forti. Chi attacca si carica prima di colpire. La carta giocata vola sul suo bersaglio e lascia un'onda del colore dell'effetto. Annuncio del nemico a inizio scontro, "fuori limite" quando sfori, colpo finale con fermo immagine lungo.
- FATTO — Carte, anche nella vista del mazzo.
- FATTO — Menu di scelta della squadra e mappa.
- Da fare — L'officina ha ancora l'aspetto di prima.
- Da fare — Illustrazioni vere: ora ogni carta mostra il modello di chi la porta.

Altri punti aperti:

- **I modelli**: deciso con Davide — restano costruiti a codice, con le proporzioni di ora; nessun pacchetto a pagamento. I personaggi sono appesi a uno scheletro con animazioni registrate (libere, CC0) per farli muovere meglio.
  - FATTO — Junkiddo e Junking sullo scheletro (`scripts/puppet.gd`): stessi pezzi, ma ora spostano il peso, colpiscono con tutto il corpo e accusano i colpi. Prima e dopo in `anteprima/proposte-modelli/` (`scheletro*.png`, `film-scheletro*.mp4`).
  - FATTO — Camminata ed esultanza sono collegate al gioco. Camminata: all'inizio dello scontro a piedi e entrando in un luogo il personaggio arriva al suo posto dal mezzo fermo; premendo RIPARTI in un luogo torna al mezzo prima che si esca (circa un secondo e mezzo). Esultanza (un salto, poi l'arma alzata): alla vittoria, a piedi e sul mezzo, e nei luoghi dopo la scelta. Nel colpo a piedi non scivola più a piedi uniti: fa un passo, con i piedi piatti a terra (`Puppet.plant`). Agganci: `play_walk_in`, `play_walk_out`, `play_cheer` in `scripts/stage3d.gd`. Prima e dopo in `anteprima/proposte-modelli/camminata-esultanza.*`.
    - CORRETTO — Le armi non stavano nel pugno: erano agganciate a un palmo di distanza (dove lo scheletro originale ha il palmo della mano, mentre qui la mano è un pugno in fondo all'avambraccio). C'era da quando i personaggi stanno sullo scheletro, ma da fermi e nel colpo si notava poco; camminata ed esultanza lo hanno reso evidente. Ora il punto in cui si impugna è dentro il pugno. Il mantello di Junking era una tavola rigida sul petto e nelle animazioni nuove si staccava dalle spalle: ora è appeso dietro il collo e pende come stoffa (`_hang_cape` in `scripts/models_atc.gd`). Prima e dopo in `anteprima/proposte-modelli/armi-mantello.png`. Le altre anteprime di questa sezione sono state riprese prima di questa correzione.
    - L'esultanza registrata (`Cheer`) è stata scartata: pugni all'altezza del petto, a schermo non si notava.
    - Alla vittoria la schermata si scurisce più tardi (dopo 2,5 secondi invece di 1,3), così si vede esultare fino all'arma alzata; la schermata di vittoria dura 1,2 secondi in più. Alla sconfitta i tempi sono quelli di prima.
  - Da fare: la scheda Pose dell'officina non sceglie né regola le animazioni dei personaggi (stanno in `scripts/models_atc.gd`).
  - PROVATO E SCARTATO — Il mostro sullo stesso scheletro dei personaggi: non si muove da mostro. Le animazioni sono di una persona in piedi su due gambe: le zampe fanno passi e saltelli da uomo, le braccia si alzano libere invece di reggere il peso a terra. Resta mosso da perni. L'unica cosa che veniva meglio era la caduta quando è battuto. Prima e dopo in `anteprima/proposte-modelli/mostro-prima-dopo.mp4` e `.png`; il codice della prova è nel commit 27c478e.
  - FATTO — Il mostro ha movimenti scritti apposta (`pose_monster` in `scripts/models.gd`), restando su quattro appoggi: si impenna con tutte e due le braccia e le cala nell'affondo, sobbalza quando è colpito, sposta il peso e ogni tanto ringhia, la coda spazza il terreno. Battuto, non sprofonda più: si rovescia su un fianco e resta a terra. Prima e dopo in `anteprima/proposte-modelli/mostro-movimenti.mp4` e `.png`.
  - FATTO — La trivella si muove da macchina (`pose_drill` in `scripts/models.gd`): i pistoni vanno con le ruote, la cassa trema sulle sospensioni, mentre carica si siede indietro e manda la punta su di giri, nell'affondo la punta esce di scatto; colpita, sbanda e gli ingranaggi si impuntano. Battuta, non schizza più in avanti girandosi: si inceppa, deraglia su un fianco dalla parte opposta a chi l'ha battuta, e resta indietro col terreno. Prima e dopo in `anteprima/proposte-modelli/trivella-movimenti.mp4` e `.png`.
  - FATTO — Il fianco della trivella che si vede negli scontri era quasi vuoto (i dettagli stavano tutti dall'altra parte): ora ha un secondo occhio, un volano che gira, scaletta e finestrino della cabina, una lanterna, un tubo con la valvola e una targa di pericolo. Prima e dopo in `anteprima/proposte-modelli/trivella-fianco.png`.
  - FATTO — La caduta del mostro (`monster_fall`) e il deragliamento della trivella (`drill_derail`) hanno un suono loro, nel momento in cui toccano terra.
  - FATTO — I due mezzi del giocatore hanno movimenti loro (`drive` in `scripts/models_atc.gd`). Tutti e due: si siedono indietro per caricare e picchiano col muso nel colpo, sbandano se colpiti, perdono colpi col Guasto, e alla sconfitta danno uno scossone, si accasciano da un lato e si spengono (prima restavano fermi come niente fosse). L'ATSniffer42b alza il muso per colpire e, quando ha scudo, si chiude a riccio: muso ripiegato sotto di sé, parabola abbassata, cassa più bassa. Il TurboDiesel69 impenna con la spinta e ha fiamme sugli scarichi che seguono i giri: più velocità e più Turbo, più fuoco; nel colpo una vampata. Prima e dopo in `anteprima/proposte-modelli/atsniffer42b-movimenti.*` e `turbodiesel69-movimenti.*`.
  - FATTO — Il fianco dell'ATSniffer42b opposto al portellone era nudo: ora ha la matricola, gli attrezzi da scavo legati allo scafo e una tanica (`atsniffer42b-fianco.png`).
  - FATTO — Alla sconfitta cade anche il personaggio: a piedi all'indietro, e resta disteso; sul mezzo si accascia al suo posto, dopo lo scossone. Quando si ricomincia è di nuovo in piedi. Prima e dopo in `anteprima/proposte-modelli/pilota-sconfitta.*`.
  - FATTO — Sull'ATSniffer42b il pilota battuto non sparisce più dentro la torretta: resta piegato sul bordo davanti, testa giù, un braccio fuori e l'arma stesa sul tetto. È una posa scritta apposta (`_lean_on_rim` in `scripts/models_atc.gd`, con `Puppet.make_pose`) che si adatta alla statura del personaggio; il mezzo dice dov'è il bordo (`rim`, `rim_wall`). Il mantello di Junking è ora snodato in vita, così piegato in avanti ricade invece di restare ritto. Sul TurboDiesel69, che non ha un bordo, resta com'era. Prima e dopo in `anteprima/proposte-modelli/pilota-bordo.*`.
  - FATTO — Rassegna di tutti i personaggi su tutti i mezzi, in ogni momento (fermo, colpo, colpo subito, esultanza, sconfitta), per trovare dove il pilota sparisce o l'arma attraversa il mezzo. Sistemati: (1) Junkiddo battuto sul TurboDiesel69 spariva nell'abitacolo: ora si piega fuori dalla fiancata che si vede negli scontri. La regola è una sola per tutti: se sedendosi il pilota sparirebbe dietro il bordo del mezzo, ci si piega sopra (davanti sull'ATSniffer42b, di fianco sul TurboDiesel69); Junking sul TurboDiesel69 resta seduto perché si vede. (2) A bordo l'esultanza non ha più il salto, solo l'arma alzata: nel salto l'arma scendeva e attraversava il mezzo. (3) A bordo il colpo subito è diverso da quello a piedi, che abbassa l'arma: Junking tiene alto lo scettro (`Hit_B`), Junkiddo tiene il piede di porco sulla spalla. Prima e dopo in `anteprima/proposte-modelli/pilota-a-bordo.png`.
    - Lasciato com'è: nel colpo di Junkiddo sull'ATSniffer42b il piede di porco tocca il bordo davanti della torretta per un attimo. Le altre tre animazioni di colpo provate (fendente orizzontale, diagonale, affondo) fanno peggio: l'arma esce dal fianco o resta nascosta.
  - FATTO — A bordo i piloti stanno seduti, su tutti i mezzi (prima stavano in piedi, poco credibile). Ogni animazione ha una variante seduta (`Puppet.seated`): busto, braccia e testa fanno quello che facevano, bacino e gambe stanno fermi da seduto; il colpo, il colpo subito e l'esultanza restano quelli di prima. Il mezzo dice dove va il bacino ("seat") e `ModelsAtc.board` ci mette il pilota: i piedi arrivano più o meno in basso secondo la statura. Battuto, se piegandosi in avanti sparirebbe, si piega sul bordo come prima; altrimenti si accascia sul sedile. ATSniffer42b e TurboDiesel69 hanno ora uno schienale. Nel gioco in `anteprima/proposte-modelli/piloti-seduti.png`, tutti i momenti in `mezzi-rotaia.png`.
  - IN PROVA — Quattro mezzi nuovi su rotaia, presi come spunto da immagini di riferimento di Davide senza copiarle: slitta magnetica (scivola su due pattini e galleggia sopra i binari), cingolato (motore a V scoperto, un cingolo per rotaia, pilota su una pedana), ruotoni (due grandi ruote ad anello davanti, scocca a goccia), corazzato a piastre (piastre snodate fino alla coda, antenne, boccaporto col coperchio aperto all'indietro, appoggiato sulle piastre perché non copra il pilota). In tutti il pilota sta seduto, con uno schienale dietro, e si vede dal petto in su; battuto si piega sul bordo (davanti sulla slitta, di fianco su ruotoni e corazzato) o, se si vede lo stesso, si accascia al suo posto. Sul cingolato siede su una sella sopra la pedana: chi ha le gambe corte resta coi piedi a penzoloni. Ognuno ha movimenti suoi oltre a quelli comuni. Sono in `proposte/mezzi_rotaia.gd`, fuori dal roster: nomi, corporazione, carte e statistiche sono da decidere. Tavola: `proposte/mezzi.tscn`; anteprime in `anteprima/proposte-modelli/mezzi-rotaia.png`, `mezzi-rotaia-vicino.png` e `.mp4`.
    - Da decidere: i colori passano dalla tavolozza a 40 colori, che non ha verdi scuri né rosa: il cingolato esce ocra invece che verde, la slitta corallo come il TurboDiesel69.
- **Officina**: FATTO in prima versione. Dal menu si regolano i modelli (insieme, pezzi, colori, pose) e si compongono le scenografie degli scontri, salvate in `dati/` e richiamate dai nodi della mappa.
  - Da fare: nemico, intenzioni e tratti di binario non si scelgono ancora per scenografia.
  - Da fare: i modelli nuovi si fanno ancora a codice; l'officina ritocca quelli esistenti e aggiunge pezzi semplici.
- **Animazioni**: i personaggi usano lo scheletro; mostro, trivella e i due mezzi del giocatore hanno movimenti scritti apposta (vedi "I modelli").
- **Animazioni dell'interfaccia**: FATTO in prima versione, in stile fluido (scelta di Davide: la fluidità è la prerogativa principale del gioco). Il codice comune sta in `scripts/motion.gd`.
- **Dimensione dei personaggi a schermo** e primi piani sui colpi.
- **Leggibilità**: in galleria la scena è affollata.
- **Carte**: hanno icone generiche, non illustrazioni.
- **Suono**: FATTO in prima versione — effetti e sottofondi d'ambiente in stile 8 bit, costruiti a codice (nessun file audio), su menu, mappa e scontri. L'officina resta muta.
  - Da ascoltare e correggere insieme: le ricette in `scripts/sound_bank.gd` sono una prima proposta.
  - Da fare: non c'è ancora un modo per regolare o spegnere il volume dal gioco (per ora i due volumi stanno in `scripts/config.gd`).
  - Da fare: i sottofondi non cambiano in base allo strato della mappa né al tratto di binario (galleria, ponte).
- **Musica**: assente, per scelta in questo giro.

## 5. Base tecnica

- **Il codice è da prototipo**: carte e nemici sono scritti a mano in un file, va reso facile aggiungerne.
- **Salvataggi, menu, opzioni, schermate tra uno scontro e l'altro.**
- **Esportazione** per Windows e pagina Steam.
- **Prestazioni** su un PC vero: finora provato solo in un ambiente senza scheda grafica.

## 6. Decisioni di fondo

- **Il titolo**: FerryFeverForever significa "traghetto", mentre il gioco parla di carrelli da miniera. È voluto?
- **Quanto deve essere grande il gioco**: numero di corporazioni, atti, ore di gioco. Con un solo sviluppatore è il vincolo che decide tutto il resto.
- **Licenze** dei modelli e dei caratteri, se si comprano pacchetti.
