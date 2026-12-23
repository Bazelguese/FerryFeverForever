# FerryFeverForever — prototipo dello scontro

![Sui binari](anteprima/binari.png)

![A piedi](anteprima/a-piedi.png)

Video: `anteprima/anteprima.mp4`

Primo prototipo descritto in `DESIGN.md`, sezione 10 (punti 1-4): serve a capire
se la velocità rende gli scontri divertenti.

Ogni discesa comincia dalla **scelta della squadra**: corporazione, personaggio
e mezzo, mostrati in 3D su una pedana, con i loro oggetti di partenza. Il mazzo
che ne risulta si apre con "Vedi il mazzo"; passando sopra una carta si leggono
entrambe le sue facce.

![Scelta della squadra](anteprima/menu-squadra.png)

![Il mazzo di partenza](anteprima/menu-mazzo.png)

![Junking in corsa, con Turbo e Guasto](anteprima/junking-in-corsa.png)

![La rimessa, uno dei quattro luoghi](anteprima/luogo-rimessa.png)

![I quattro luoghi: infermeria, banco da lavoro, deposito, rimessa](anteprima/luoghi.png)

**Nemici singoli e in gruppo**, in corsa e a piedi (`DESIGN.md` §6.3). Le
carte che colpiscono un nemico solo si mirano: trascinandole sul nemico, o con
un clic sulla carta e uno sul nemico.

![Tre carrelli predoni, con una carta in attesa del bersaglio](anteprima/nemici-predoni.png)

![Larve dell'avidità: il bersaglio sotto il puntatore si accende](anteprima/nemici-larve-bersaglio.png)

![Carro esattore e custode di ottone](anteprima/nemici-singoli.png)

![I quattro modelli nuovi nell'officina](anteprima/nemici-modelli.png)

![Granchio cingolato, sfere sparabulloni, ragno a muro e il suo salto](anteprima/nemici-rotaia-in-scontro.png)

Poi si passa alla **mappa**: lo spaccato del pianeta, con la rete di binari
che scende strato dopo strato. Si clicca un nodo raggiungibile, il carrello ci
arriva e parte lo scontro; alla fine si torna sulla mappa con la vita rimasta.
Eventi e soste per ora sono segnaposto.

![Mappa](anteprima/mappa.png)

Video del giro: `anteprima/giro-mappa-scontri.mp4`

## L'officina

Dal menu di scelta della squadra, il pulsante **OFFICINA** (in alto a destra)
apre uno strumento per regolare i modelli e comporre le scene degli scontri,
guardando la scena vera del gioco.

![Banco dei modelli](anteprima/officina-modelli.png)

![Banco delle scenografie](anteprima/officina-scenografie.png)

**Banco dei modelli** — Junkiddo, Junking, ATSniffer42b, TurboDiesel69 e
i nemici (trivella, carro esattore, carrello predone, granchio cingolato,
sfera sparabulloni, ragno a muro, mostro, custode di
ottone, larva):

- *Insieme*: scala, posizione e rotazione di tutto il modello; per i mezzi,
  dove sta seduto il personaggio.
- *Pezzi*: ogni pezzo si sposta, gira, scala, nasconde e ricolora; si
  aggiungono scatole, cilindri e sfere, attaccati al gruppo del pezzo scelto
  (un pezzo aggiunto alla testa si muove con la testa).
- *Colori*: un colore si cambia in tutto il modello in una volta.
- *Pose*: passo e saltello per i personaggi; sobbalzi, affondi e simili per
  mezzi e nemici. Le animazioni dei personaggi vengono dallo scheletro e si
  scelgono in `scripts/models_atc.gd`, non da qui.

**Banco delle scenografie** — ogni scenografia parte da una delle due scene
(sui binari o a piedi) e ci aggiunge:

- *Oggetti*: barili, casse, ossa, macerie, lastre, cristalli, colonne,
  lanterne, scatole, cilindri, luci e aloni.
- *Attori*: dove stanno giocatore, nemico e mezzo fermo.
- *Camera*: un elenco di inquadrature, ciascuna con rotazione, inclinazione,
  distanza, centro, quanto resta ferma e quanto impiega a raggiungere la
  successiva (zero: stacco netto). Durante lo scontro la telecamera le
  percorre in tondo, avanti e indietro, oppure resta sulla prima. PROVA IL
  GIRO lo fa vedere in officina, con un cursore per scorrere il tempo;
  CORNICE mostra gli ingombri dell'interfaccia dello scontro.
- *Luce*: forza del sole, colore del fondo, arredo di base sì o no.

Ogni scenografia si assegna ai tipi di nodo della mappa (binari, a piedi,
fondo): quando si entra in un nodo, il gioco usa una delle scenografie
assegnate a quel tipo, sempre la stessa per lo stesso nodo. Se non ce ne sono
resta la scena di partenza. **PROVA SCONTRO** avvia subito uno scontro con la
scenografia aperta e poi torna in officina.

**Anche i luoghi della mappa** (infermeria, banco da lavoro, deposito, rimessa)
sono scenografie: i pulsanti `+INFERM`, `+BANCO`, `+DEPOSI`, `+RIMESS` ne creano
una già arredata. La scena è fatta di pezzi (tenda, brandina, fornace, porta
blindata...) che si spostano, girano, scalano, copiano e tolgono come gli altri
oggetti. Pavimenti e pareti si scelgono dall'elenco, non col clic. `PROVA LUOGO`
apre il luogo vero e poi torna in officina.

![Un luogo aperto in officina](anteprima/officina-luogo.png)

Comandi nella scena:

| | Modelli | Scenografie |
|---|---|---|
| Tasto sinistro | sceglie un pezzo e lo trascina | sceglie un oggetto o un attore e lo trascina a terra |
| Maiusc + trascina | — | alza e abbassa l'oggetto |
| Tasto destro | gira la vista | gira l'oggetto scelto; senza oggetto scelto, o nella scheda Camera, gira e inclina l'inquadratura |
| Tasto centrale | sposta il punto guardato | sposta il centro dell'inquadratura |
| Rotella | zoom (con Maiusc: scala il pezzo) | scala l'oggetto scelto; senza oggetto scelto, o nella scheda Camera, avvicina e allontana |
| Ctrl+Z, Ctrl+Y | annulla e ripete | lo stesso |
| Tab | toglie e rimette il pannello | lo stesso: la scena si vede come nello scontro |
| Canc | elimina il pezzo aggiunto | elimina l'oggetto |

Sui cursori, il tasto destro riporta al valore di partenza.

Annulla e ripeti valgono per tutto ciò che si modifica nei due banchi; un
trascinamento intero è un passo solo. Non tornano indietro le azioni sui
file: nuova scenografia, copia, elimina, rinomina.

Tutto finisce in file di testo nella cartella `dati/`, da tenere nel progetto
insieme al resto:

- `dati/modelli/<modello>.json`: i ritocchi a un modello;
- `dati/scenografie/<nome>.json`: una scenografia.

Limiti da sapere:

- I ritocchi ai pezzi riconoscono ogni pezzo dalla sua posizione nel modello.
  Se si cambia il codice che costruisce un modello (aggiungendo o togliendo
  pezzi), i ritocchi ai pezzi di quel modello possono finire sul pezzo
  sbagliato e vanno rifatti. Scala, colori e pose non ne risentono.
- Sui binari gli oggetti scorrono col terreno e si ripetono ogni 24 metri;
  le luci invece restano ferme rispetto all'inquadratura.
- La cornice degli ingombri ricalca a mano le misure dell'interfaccia dello
  scontro: se quella cambia, la cornice va aggiornata in `scripts/workshop.gd`.
- Un nodo senza scenografia assegnata usa la scena di partenza, con la
  telecamera ferma.
- Una scenografia non cambia nemici, intenzioni, tratti o numeri: quelli
  restano in `scripts/config.gd`. In una scenografia l'attore "nemico" è il
  punto attorno a cui si dispone un gruppo a piedi.
- In un gioco esportato i file `.json` vanno aggiunti a mano tra le risorse
  da esportare (filtro `dati/*`), e lì l'officina salva nella cartella utente
  invece che nel progetto.

### L'officina sul web

Per ritoccare l'aspetto di personaggi e mezzi c'è anche una pagina web: a
sinistra il gioco vero, che gira nel browser, a destra comandi normali
(cursori con il numero da digitare, elenco dei pezzi con ricerca, tavolozza).
Fa le stesse cose del banco dei modelli: insieme, pezzi, colori, movimento,
annulla e ripeti, e una prova in uno scontro vero.

La pagina tiene i ritocchi nel suo archivio e li salva da sola mentre si
lavora. "Invia a Claude" ne mette da parte una copia datata con una nota: da
lì vengono portati nei file `dati/modelli/<modello>.json` del progetto.

- `web/officina.html`: la pagina.
- `scripts/web_bridge.gd`: il ponte fra il gioco e la pagina. Si accende solo
  dentro la pagina; il gioco normale non ne risente.
- `web/costruisci.sh`: esporta il gioco per il browser e assembla tutto in
  `web/out/` (serve Godot 4.7 con i modelli di esportazione Web).

La pagina vale per i quattro modelli della squadra (Junkiddo, Junking,
ATSniffer42b, TurboDiesel69). Mostra il gioco com'era quando è stata
assemblata: dopo modifiche al codice dei modelli va assemblata e pubblicata di
nuovo.

Due tipi di scontro:

- **Sui binari**: carrello contro un mezzo nemico (trivella, carro esattore,
  granchio cingolato, ragno a muro) o un gruppo (tre carrelli predoni, due
  sfere sparabulloni), in corsa, con la velocità e i limiti del tratto. Il
  ragno sta a cavallo dei due binari e salta addosso a chi trova.
- **A piedi**: il lavoratore contro un mostro, il custode di ottone o tre larve,
  in una sala in rovina. Niente velocità: mazzo e schermo cambiano di
  conseguenza.

Stile: tutto il gioco è disegnato su una griglia di 480x270 pixel, ingrandita
quattro volte fino a 1920x1080. Scena 3D, scritte, carte e mappa stanno sulla
stessa griglia: un pixel ha la stessa misura ovunque.

- La scena 3D è costruita a codice e resa con ombre a fasce, ombre portate e
  luci calde e fredde.
- Il contorno è ricavato dalla forma (`shaders/outline.gdshader`): scuro dove
  un oggetto sta davanti a un altro o dove cambia la vernice, chiaro sugli
  spigoli.
- La telecamera non ha prospettiva e si sposta a scatti di un pixel esatto;
  la frazione che manca viene restituita spostando l'immagine già resa. Così i
  pixel non "strisciano" e il movimento resta fluido.
- La scena dello scontro usa una tavolozza fissa di 40 colori, elencata in
  `scripts/palette.gd`: dove una sfumatura cade fra due colori, i due si
  alternano a scacchiera.
- Due caratteri a pixel, ciascuno usato solo alla dimensione in cui cade
  esatto sulla griglia (vedi `scripts/ui.gd`).

- L'interfaccia dello scontro ha uno stile suo: fondo nero, righe sottili,
  frasi a spaziatura fissa con le parole chiave colorate (rosso il pericolo,
  ambra ciò che è tuo, azzurro la difesa), aloni a puntini attorno a ciò che
  è acceso. Le carte sono scure in corsa e chiare a piedi.

![Scontro in corsa](anteprima/stile-corsa.png)

![Scontro a piedi](anteprima/stile-piedi.png)

![Scelta della squadra](anteprima/stile-menu.png)

![Mappa](anteprima/stile-mappa.png)

Aspetto di personaggi e ambienti: proposte, non decisioni.

## Il suono

Effetti e sottofondi d'ambiente sono in stile 8 bit e non usano file audio:
all'avvio ogni suono viene costruito da una ricetta, con le voci delle console
degli anni '80 (onda quadra, onda triangolare, rumore).

- **Effetti**: pulsanti, carte (pescate, prese, giocate, consumate, scartate),
  colpi dati e subiti, scudo, velocità che sale e che scende, stati, evocazioni,
  inizio e fine turno, vittoria e sconfitta, viaggio del carrello sulla mappa.
- **Sottofondi**: la discarica nel menu, il pianeta sulla mappa, la sala in
  rovina a piedi. In corsa il motore sale di tono con la velocità e i giunti del
  binario battono col terreno che scorre.
- L'officina è muta; lo scontro di prova avviato da lì si sente.
- Niente musica, per ora.

Le ricette stanno in `scripts/sound_bank.gd` e sono una prima proposta, da
ascoltare e correggere. I due volumi generali stanno in `scripts/config.gd`.
Per ascoltare i suoni uno per uno fuori dal gioco:

    FFF_WAV=/una/cartella godot --headless --path . --script res://tests/test_sound.gd

Per sapere che suono è quello appena sentito, si avvia il gioco con la
variabile d'ambiente `FFF_SOUND_LOG=1`: ogni suono che parte viene scritto
nella console col nome della sua ricetta.

Video con l'audio: `anteprima/suoni.mp4`

## Come si apre

1. Scarica Godot 4.7 (versione standard, non .NET) da https://godotengine.org/download
2. In Godot: Importa → scegli `project.godot` in questa cartella.
3. Premi F5 per giocare.

## Dove sono le cose

| File | Contenuto |
|---|---|
| `scripts/config.gd` | Tutti i numeri (energia, velocità, tratti, oggetti), i tipi di nemico e gli scontri. **Segnaposto, non decisioni.** |
| `scripts/roster.gd` | Corporazioni, personaggi, mezzi, oggetti di partenza e mazzi |
| `scripts/card_db.gd` | Le 16 carte a due facce (in corsa / a piedi) |
| `scripts/combat.gd` | Regole dello scontro, senza grafica |
| `scripts/select_menu.gd` | Menu di scelta della squadra |
| `scripts/showcase3d.gd` | La vetrina 3D del menu: un personaggio o un mezzo sulla pedana |
| `scripts/run.gd` | Stato della discesa: vita, mazzo, reliquie, potenziamenti del mezzo |
| `scripts/site_screen.gd` | Schermata di un luogo: scena a sinistra, scelte a destra |
| `scripts/site_sets.gd` | I quattro luoghi come scenografie dell'officina: pezzi, posti di partenza |
| `scripts/site_chunk.gd` | Come si costruisce ogni pezzo di un luogo (tenda, fornace, porta blindata...) |
| `scripts/models_atc.gd` | Modelli di Absolute Treasure Corp.: Junkiddo, Junking, ATSniffer42b, TurboDiesel69 |
| `scripts/info_box.gd` | Riquadro che descrive carte, oggetti ed evocazioni sotto il puntatore |
| `scripts/game.gd` | Il giro: mappa, scontro, ritorno alla mappa |
| `scripts/map_data.gd` | La rete di binari e i tipi di nodo (segnaposto) |
| `scripts/map_screen.gd`, `map_section.gd` | La mappa giocabile e il suo disegno |
| `scripts/main.gd` | Schermata di scontro: compone scena, scritte e mano |
| `scripts/stage3d.gd` | I due scenari, la telecamera, le animazioni |
| `scripts/workshop.gd` | L'officina: i due banchi, i pannelli, il mouse nella scena |
| `scripts/workshop_widgets.gd` | Cursori, elenchi, griglie di colori e campo di testo dell'officina |
| `scripts/workshop_data.gd` | Lettura e scrittura dei file in `dati/` |
| `scripts/model_tweaks.gd` | Applica i ritocchi dell'officina a un modello già costruito |
| `scripts/set_props.gd` | Catalogo degli oggetti di scena di una scenografia |
| `scripts/models.gd` | Modelli: lavoratore, carrello, trivella, mostro, oggetti di scena |
| `scripts/models_enemies.gd` | Modelli e animazioni dei nemici nuovi: carro esattore, carrello predone, custode di ottone, larva |
| `scripts/models_rotaia.gd` | Modelli e movimenti di granchio cingolato, sfera sparabulloni e ragno a muro |
| `scripts/kit.gd` | Mattoni e tavolozza con cui si costruiscono i modelli |
| `scripts/puppet.gd` | Il burattino: uno scheletro con animazioni registrate a cui si appendono i pezzi di un personaggio; accetta anche pose fatte a mano |
| `modelli/` | Lo scheletro umano con le sue 76 animazioni (KayKit, licenza CC0, inclusa) e lo strumento che lo ricava |
| `scripts/ui.gd` | Tavolozza, caratteri e targhe condivisi |
| `scripts/card_view.gd` | Aspetto delle carte |
| `scripts/line_button.gd` | Pulsante a bordo sottile dello scontro |
| `shaders/` | Ombre a fasce, aloni, contorno da pixel art |
| `fonts/` | Micro 5, Jersey 15 e Departure Mono (licenze OFL, incluse) |
| `scripts/hud_view.gd` | Binario in arrivo, vita, intenzione, tachimetro, energia |
| `scripts/sound.gd` | Riproduce effetti e sottofondi; si chiama da qualunque punto (`Sound.play("hit")`) |
| `scripts/sound_bank.gd` | Le ricette di tutti i suoni e gli ambienti |
| `scripts/synth.gd` | Il sintetizzatore a 8 bit che trasforma una ricetta in un suono |
| `tests/test_combat.gd` | Prove automatiche delle regole |
| `tests/test_sound.gd` | Prove automatiche dei suoni |
| `tests/misura_corsa.gd` | Fa giocare lo scontro al computer e dice quanto è duro (in corsa; a piedi con `piedi` in coda, il fondo dello strato con `boss`) |

Prove da riga di comando:

    godot --headless --path . --script res://tests/test_combat.gd
    godot --headless --path . --script res://tests/test_sound.gd

Quanto è duro lo scontro in corsa, una coppia per volta (pochi secondi):

    godot --headless --path . --script res://tests/misura_corsa.gd -- junkiddo turbodiesel69

## Regole implementate

- Energia fissa per turno, mano scartata a fine turno, blocco che svanisce,
  intenzioni del nemico visibili, vita unica (lavoratore + carretto).
- Velocità: ogni mezzo ha la sua di partenza, +1 da sola a ogni turno dopo il
  primo, sale con le carte.
- Carica e scarica (`DESIGN.md` §6): le carte a regime valgono di più quanto più
  corri; quelle di scarico bruciano velocità fino a un tetto e valgono per ogni
  punto bruciato davvero. In mano mostrano il numero del momento.
- Calo in base al danno: 1 velocità ogni 5 punti di vita persi per un'azione
  del nemico (per eccesso). Un colpo del tutto bloccato non toglie velocità.
- Limite del tratto: ogni turno è un tratto di binario, quello attuale e il
  prossimo sono visibili. A fine turno, 3 danni per ogni punto di velocità sopra
  il limite; il blocco non li ferma.
- Squadra (`DESIGN.md` §4): un personaggio e un mezzo, 6 carte a testa, un
  oggetto di partenza a testa. Le quattro coppie di Absolute Treasure Corp.
  sono tutte giocabili.
- Carte a due facce: la stessa carta ha un effetto in corsa e uno a piedi.
- Consumare: la carta è fuori gioco fino a fine scontro.
- Carte da Pilota (personaggio) e da Veicolo (mezzo): in corsa le prime
  spostano il mezzo e cambiano binario, le seconde usano la velocità.
- Scontri tra mezzi: quando una casella occupata sta per essere occupata da un
  altro mezzo, chi viene colpito subisce l'Urto di chi colpisce (ATSniffer42b
  9, TurboDiesel69 5, nemici da 4 a 10) e chi colpisce ne subisce il 20%,
  almeno 1. Di fianco,
  il più grosso sposta l'altro; chi finisce contro il muro prende danno e
  perde 1 velocità.
- Una carta che toglie velocità non si può giocare senza abbastanza velocità; a
  uno scarico basta un punto, ma con un nemico attaccato dietro è spento.
- Effetti di stato: Fragile, Forza, Bruciatura, Fiacco, Turbo, Guasto.
- Luoghi sulla mappa (`DESIGN.md` §7.1): infermeria (cura), banco da lavoro
  (potenzia una carta su entrambe le facce), deposito (reliquia), rimessa
  (potenzia il mezzo). Ognuno ha la sua scena. Carte potenziate, reliquie e
  modifiche al mezzo restano per tutta la discesa.
- Velocità dei nemici in corsa: sale da sola e cala se colpiti. Da soli frenano
  prima dei limiti; se spinti oltre pagano 3 vita per punto all'inizio del loro
  turno. La mossa mostrata sopra di loro è lo spostamento vero.
- Nemici singoli e in gruppo (`DESIGN.md` §6.3): ognuno con vita, stati e
  intenzione suoi; agiscono uno dopo l'altro; si vince quando sono a terra
  tutti. In corsa si scontrano anche tra loro, e chi accelera dal bordo fa
  arretrare tutti gli altri.
- Bersaglio: le carte che colpiscono un nemico solo si trascinano sul nemico,
  oppure si sceglie la carta col clic e poi il nemico. Fragile e Fiacco valgono
  per tutti.

## Cosa è segnaposto

Nomi ed effetti di carte e oggetti vengono da `DESIGN.md`. Tutto il resto è
provvisorio e serve solo a far girare il prototipo:

- costi in energia, danni, scudo, vita;
- Stazza dei mezzi (urti, contraccolpo e danno del muro seguono `DESIGN.md` §6.4);
- nomi ed effetti di cinque carte di Junking (tutte tranne Manovra esperta);
- il bonus dell'oggetto di Junking (+2 bruciatura);
- i binari sono due;
- nei luoghi: quanta vita ridà l'infermeria (30%), di quanto migliora una carta
  potenziata, le tre modifiche della rimessa, i nomi dei luoghi;
- c'è una sola reliquia, di prova (Borraccia ammaccata);
- l'oggetto di Junkiddo sconta una carta a caso tra quelle in mano, fino a
  fine scontro;
- i quattro nemici nuovi (carro esattore, carrelli predoni, custode di
  ottone, larve dell'avidità): nomi, vita, intenzioni, modelli e quale scontro
  esce su quale nodo;
- creature e pezzi sono targhe a schermo, non hanno ancora un modello;
- tutti i suoni: quali sono, come suonano e quanto forte;
- l'aspetto dei due personaggi e dei due mezzi è una proposta ricavata dai
  nomi e dagli stili di gioco;
- Junkiddo e Junking sono appesi a uno scheletro con animazioni registrate:
  quali usa ciascuno, e a che velocità, sta in `scripts/models_atc.gd`.
  Mostro e trivella hanno movimenti scritti apposta in `scripts/models.gd`
  (`pose_monster`, `pose_drill`), i due mezzi del giocatore in
  `scripts/models_atc.gd` (`drive`).
