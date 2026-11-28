# FerryFeverForever — prototipo dello scontro

![Sui binari](anteprima/binari.png)

![A piedi](anteprima/a-piedi.png)

Video: `anteprima/anteprima.mp4`

Primo prototipo descritto in `DESIGN.md`, sezione 10 (punti 1-4): serve a capire
se la velocità rende gli scontri divertenti.

Il gioco parte dalla **mappa**: lo spaccato del pianeta, con la rete di binari
che scende strato dopo strato. Si clicca un nodo raggiungibile, il carrello ci
arriva e parte lo scontro; alla fine si torna sulla mappa con la vita rimasta.
Eventi e soste per ora sono segnaposto.

![Mappa](anteprima/mappa.png)

Video del giro: `anteprima/giro-mappa-scontri.mp4`

Due tipi di scontro:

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
| `scripts/config.gd` | Tutti i numeri (vita, energia, velocità, tratti, nemico). **Segnaposto, non decisioni.** |
| `scripts/card_db.gd` | Le 12 carte segnaposto e il mazzo di partenza |
| `scripts/combat.gd` | Regole dello scontro, senza grafica |
| `scripts/game.gd` | Il giro: mappa, scontro, ritorno alla mappa |
| `scripts/map_data.gd` | La rete di binari e i tipi di nodo (segnaposto) |
| `scripts/map_screen.gd`, `map_section.gd` | La mappa giocabile e il suo disegno |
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
