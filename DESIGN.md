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

---

## 5. I due mazzi (ispirato a Shroom and Gloom)

- **Mazzo da scontro**: usato nei combattimenti.
- **Mazzo eventi esterni**: usato negli eventi fuori dagli scontri.
- Negli scontri si usa **solo** il mazzo da scontro.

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

**Velocità (accelerazione e frenata)**
- Parte da **zero a ogni scontro**.
- Sale **da sola ogni turno** e anche **con le carte**.
- Scende quando si subiscono colpi (dal riferimento del Turbo Duel).
- Alcune carte richiedono una velocità minima, altre la consumano (dal riferimento del Turbo Duel).
- **Troppa velocità punisce**: situazioni ambientali o effetti puniscono chi va troppo veloce.
- Alcuni **eventi o condizioni** possono far partire uno scontro con un **bonus di velocità**.

---

## 7. Eventi esterni

- Esempi: scavare un punto, riparare la ferrovia danneggiata per avanzare.
- Logica ispirata alle stanze trappola di For the King: sono pensate per danneggiare, ma **non bloccano mai**.
- Esiti:
  - **caso peggiore**: si subiscono danni, ma si passa comunque;
  - **con la carta giusta** nel mazzo: si evita il danno;
  - **in alcuni casi**: si ottiene un bonus.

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

- Effetti di stato, tipi di carta, ruolo della posizione nello scontro.
- Tutti i valori numerici (vita, energia, carte pescate, soglie di velocità).
- Identità della prima corporazione, dei suoi lavoratori e dei suoi carretti.
- Struttura della mappa e contenuti della meta progressione.
- Se esiste un terzo elemento passivo (tipo reliquia iniziale) legato alla corporazione.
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
