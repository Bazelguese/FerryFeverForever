# FerryFeverForever — prototipo dello scontro

![Schermata](anteprima/schermata.png)

Video: `anteprima/anteprima.mp4`

Primo prototipo descritto in `DESIGN.md`, sezione 10 (punti 1-4): serve a capire
se la velocità rende gli scontri divertenti. Tutta la grafica è disegnata a
codice (nessuna immagine esterna) ed è una proposta di stile, non definitiva.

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
| `scripts/world_view.gd` | Miniera che scorre: rocce, armature, lanterne, binari, galleria, ponte, curva |
| `scripts/cart_view.gd` | Carrello e lavoratore |
| `scripts/enemy_view.gd` | Nemico segnaposto (trivella su rotaia) |
| `scripts/card_view.gd` | Aspetto delle carte |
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
