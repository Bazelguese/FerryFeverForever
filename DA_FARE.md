# FerryFeverForever — cose di cui occuparci

Lista di lavoro, da aggiornare man mano. Le decisioni prese vanno poi riportate in `DESIGN.md`.

Ordine deciso da Davide: si parte dal blocco 3 (struttura della partita), puntando prima a dargli senso e personalità sul piano visivo. I blocchi 1 e 2 vengono dopo.

---

## 1. Il cuore del gioco: lo scontro — rimandato

- **La velocità è divertente?** Oggi si vince giocando carte a caso: va reso il nemico una minaccia e poi giocato davvero.
- **Regole ancora aperte**: effetti di stato, tipi di carta, ruolo della posizione.
- **La punizione per la troppa velocità**: provato solo il limite del tratto.
- **Lo scontro a piedi**: ora è lo stesso gioco senza velocità. Cosa lo rende interessante al suo posto?
- **Tutti i numeri**: vita, energia, carte pescate, danni. Sono ancora segnaposto.

## 2. Identità e contenuti — rimandato

- **La prima corporazione**: chi è, che lavoratori e che carretti ha.
- **Il terzo elemento passivo** (tipo reliquia iniziale): esiste o no.
- **Nemici**: trivella e mostro sono invenzioni da confermare o sostituire, più tutti gli altri.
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

- **I modelli**: deciso con Davide — restano costruiti a codice, con le proporzioni di ora; nessun pacchetto a pagamento per il momento. I personaggi si appendono a uno scheletro con animazioni registrate (libere, CC0) per farli muovere meglio.
  - FATTO come prova — Junkiddo sullo scheletro (`scripts/puppet.gd`): stessi pezzi, ma ora sposta il peso, colpisce con tutto il corpo e accusa i colpi. Prima e dopo in `anteprima/proposte-modelli/scheletro.png` e `film-scheletro.mp4`. Da guardare insieme e confermare.
  - Da fare, se la prova convince: Junking; poi togliere la versione di prima di Junkiddo (`junkiddo_perni`), tenuta solo per il confronto.
  - Da fare: usare le altre animazioni già pronte (camminata, caduta, esultanza) nei momenti del gioco: oggi lo scontro usa solo fermo, colpo e colpo subito.
  - Da fare: la scheda Pose dell'officina non regola ancora un personaggio su scheletro.
  - Da decidere: il mostro e la trivella restano mossi da perni? Creature e pezzi non hanno ancora un modello.
  - I generatori automatici di modelli restano un'opzione (va dichiarato su Steam); servono un abbonamento e una chiave di Davide.
  - Prova fatta: un personaggio importato da file (con scheletro e animazioni registrate) regge la resa a pixel accanto a quelli a codice, e i pezzi a codice si possono appendere alle sue ossa. Tavole in `anteprima/proposte-modelli/`, scena in `proposte/modelli.gd`.
- **Officina**: FATTO in prima versione. Dal menu si regolano i modelli (insieme, pezzi, colori, pose) e si compongono le scenografie degli scontri, salvate in `dati/` e richiamate dai nodi della mappa.
  - Da fare: nemico, intenzioni e tratti di binario non si scelgono ancora per scenografia.
  - Da fare: i modelli nuovi si fanno ancora a codice; l'officina ritocca quelli esistenti e aggiunge pezzi semplici.
- **Animazioni dei personaggi**: rotazioni fatte a codice, tranne Junkiddo che ora usa lo scheletro (vedi "I modelli").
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
