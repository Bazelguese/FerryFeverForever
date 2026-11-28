# FerryFeverForever — prototipo dello scontro

![Sui binari](anteprima/binari.png)

![A piedi](anteprima/a-piedi.png)

Video: `anteprima/anteprima.mp4`

Primo prototipo descritto in `DESIGN.md`, sezione 10 (punti 1-4): serve a capire
se la velocità rende gli scontri divertenti.

All'avvio si sceglie la squadra: corporazione, personaggio, mezzo e tipo di
scontro. Il menu mostra gli oggetti di partenza e il mazzo che ne risulta.

![Scelta della squadra](anteprima/menu-squadra.png)

![Junking in corsa, con i pezzi montati](anteprima/junking-in-corsa.png)

![Junking a piedi, con le creature](anteprima/junking-a-piedi.png)

Due scenari, che si alternano col pulsante "Cambia scenario":

- **Sui binari**: carrello contro trivella, in corsa, con la velocità e i limiti
  del tratto.
- **A piedi**: il lavoratore contro un mostro in una sala in rovina. Niente
  velocità: mazzo e schermo cambiano di conseguenza.

Stile: scena 3D costruita a codice con solidi semplici, resa a bassa risoluzione
(427x240) e ingrandita senza sfumare, con ombre a fasce, ombre portate, luci
calde e fredde, macchie di ruggine e contorno scuro: l'effetto è pixel art in
movimento. Inquadratura quasi isometrica, con la telecamera che deriva
lentamente e segue i colpi. Aspetto di personaggi e ambienti: proposte, non
decisioni.

## Come si apre

1. Scarica Godot 4.7 (versione standard, non .NET) da https://godotengine.org/download
2. In Godot: Importa → scegli `project.godot` in questa cartella.
3. Premi F5 per giocare.

## Dove sono le cose

| File | Contenuto |
|---|---|
| `scripts/config.gd` | Tutti i numeri (energia, velocità, tratti, nemico, oggetti). **Segnaposto, non decisioni.** |
| `scripts/roster.gd` | Corporazioni, personaggi, mezzi, oggetti di partenza e mazzi |
| `scripts/card_db.gd` | Le 16 carte a due facce (in corsa / a piedi) |
| `scripts/combat.gd` | Regole dello scontro, senza grafica |
| `scripts/select_menu.gd` | Menu di scelta della squadra |
| `scripts/main.gd` | Schermata di scontro: compone scena, scritte e mano |
| `scripts/stage3d.gd` | I due scenari, la telecamera, le animazioni |
| `scripts/models.gd` | Modelli: lavoratore, carrello, trivella, mostro, oggetti di scena |
| `scripts/kit.gd` | Mattoni e tavolozza con cui si costruiscono i modelli |
| `scripts/ui.gd` | Tavolozza, caratteri e targhe condivisi |
| `scripts/card_view.gd` | Aspetto delle carte |
| `shaders/` | Ombre a fasce, aloni, contorno da pixel art |
| `fonts/` | Jersey 20 e Pixelify Sans (licenza OFL, inclusa) |
| `scripts/hud_view.gd` | Binario in arrivo, vita, intenzione, tachimetro, energia |
| `tests/test_combat.gd` | Prove automatiche delle regole |

Prove da riga di comando:

    godot --headless --path . --script res://tests/test_combat.gd

## Regole implementate

- Energia fissa per turno, mano scartata a fine turno, blocco che svanisce,
  intenzioni del nemico visibili, vita unica (lavoratore + carretto).
- Velocità: parte da zero, +1 da sola a ogni turno dopo il primo, sale con le
  carte; alcune carte la richiedono, altre la consumano.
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
- Evocazioni di Junking: a piedi creature con una loro vita, che i nemici
  possono colpire; in corsa pezzi montati con un numero di cariche. Agiscono da
  sole a fine turno.
- Effetti di stato: Fragile, Forza, Bruciatura.
- Velocità dei nemici in corsa: sale da sola, cala se colpiti, fa danno sopra
  il limite del tratto.

## Cosa è segnaposto

Nomi ed effetti di carte e oggetti vengono da `DESIGN.md`. Tutto il resto è
provvisorio e serve solo a far girare il prototipo:

- costi in energia, danni, scudo, vita, cariche;
- numero massimo di evocazioni (3);
- come il nemico sceglie se colpire una creatura (a caso, una volta su due, e
  il bersaglio si vede nell'intenzione);
- la carta di un'evocazione resta con lei e torna negli scarti quando lascia
  il campo;
- l'oggetto di Junkiddo sconta una carta a caso tra quelle in mano, fino a
  fine scontro;
- la velocità del nemico aggiunge 1 danno per punto ai suoi attacchi;
- "a tutti i nemici": per ora il nemico è uno solo;
- creature e pezzi sono targhe a schermo, non hanno ancora un modello.
