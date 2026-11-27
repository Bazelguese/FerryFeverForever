# FerryFeverForever — prototipo dello scontro

![Schermata](anteprima/schermata.png)

Video: `anteprima/anteprima.mp4`

Primo prototipo descritto in `DESIGN.md`, sezione 10 (punti 1-4): serve a capire
se la velocità rende gli scontri divertenti.

Stile: scena 3D fatta di solidi semplici, resa a bassa risoluzione (427x240) e
ingrandita senza sfumare, con ombre a fasce e contorno scuro: l'effetto è
pixel art in movimento. Tutto è costruito a codice, senza immagini esterne.
È una proposta di stile, non definitiva.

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
| `scripts/main.gd` | Schermata di scontro: compone scena, scritte e mano |
| `scripts/stage3d.gd` | Scena 3D: miniera, binari, carrello, lavoratore, nemico segnaposto |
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
