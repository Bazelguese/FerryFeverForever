# Corsa: carica e scarica — piano di lavoro

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** la velocità decide quanto valgono le carte del mezzo, e i nemici frenano da soli prima dei limiti.

**Architecture:** le regole restano in `combat.gd` (senza grafica) e i dati in `card_db.gd`. Un solo effetto nuovo, `brake`, copre tutti gli scarichi. Quello che lo schermo annuncia (mosse dei nemici, numeri sulle carte) lo calcola `combat.gd`; l'interfaccia lo mostra soltanto.

**Tech Stack:** Godot 4.7, GDScript.

**Spec:** `docs/superpowers/specs/2026-12-22-corsa-carica-e-scarica-design.md`

## Global Constraints

- Facce a piedi, costi in energia, carte di Junkiddo, urto dei mezzi: invariati.
- Limite: 3 vita per punto, non fermata dallo scudo.
- Vita: trivella 96, esattore 120, predone 25, granchio 72, sfera 35, ragno 112.
- Testi e commenti in italiano; numeri solo nei file di dati.
- Prove: `$GODOT --headless --path . --script res://tests/test_combat.gd` → ultima riga `N controlli, 0 falliti`. `GODOT` = eseguibile di Godot 4.7.
- Le prove delle regole vecchie si riscrivono sulle nuove, non si tolgono.

## Review Focus

1. Un nemico attaccato dietro mentre hai in mano una frenata: la carta è spenta, e con una sola casella libera brucia 1 punto solo (Task 1).
2. Il nemico muore pagando il limite ed era l'ultimo: vittoria, senza che attacchi (Task 2).
3. L'anteprima delle mosse nemiche non deve cambiare lo scontro vero né far partire suoni o scritte (Task 3).
4. Sgasata sull'ultima casella (9): non si avanza, quindi il numero sulla carta è 11, non 12 (Task 4).
5. Una carta potenziata in mano mostra il numero potenziato (Task 4).

---

### Task 1: l'effetto "brake" e le carte nuove

**Files:** Modify `scripts/card_db.gd`, `scripts/combat.gd`, `scripts/main.gd` (`_card_target`, `_on_card_played`); Test `tests/test_combat.gd`

**Interfaces — Produces:**
- effetto `{"type": "brake", "max": int, "damage_per": int, "block_per": int, "turbo_bonus": int}` (ultimi tre facoltativi)
- `Combat.brake_amount(effect: Dictionary) -> int`: velocità che brucerebbe adesso, `min(max, _room_behind(PLAYER))`

- [ ] **Step 1: prove che falliscono** — `test_brake_cards()`, `test_order_example()`; TurboDiesel69 salvo dove indicato, nemico su un altro binario:
  - Schianto a 7: 20 danni, velocità 2 + 1 dell'oggetto. A 3: 12 danni. A 0: non giocabile.
  - Schianto con Forza 2 e danni del turno 3, a 5: 25 danni (sommati una volta).
  - Nemico stesso binario una casella dietro: Schianto non giocabile; due caselle dietro: brucia 1, 4 danni.
  - Inchiodata a 5: velocità 2, 12 scudo. Frenata su ATSniffer42b a 5: velocità 2, 12 scudo (6 + 6 dell'oggetto).
  - Manovra esperta a 5: velocità 2, Turbo 4; a 1: velocità 0, Turbo 2. Fuorigiri a 3: velocità 6, Guasto 3.
  - Sgasata a 7: 10 danni.
  - Esempio della spec, con 999 scudo nemico, 3 energia: Sgasata poi Schianto da 7 toglie 30 scudo e chiude a 3; il contrario 25 e chiude a 3; solo Sgasata chiude a 8 con `overspeed_damage() == 12` in curva.
  - Potenziate: Schianto+ 5 per punto, Inchiodata+ 5, Frenata+ 3, Manovra+ bonus Turbo 2, Fuorigiri+ velocità 4 e Guasto 2, Sgasata+ danni 5 + velocità e +2 velocità.
  - `is_targeted` vero per Schianto, falso per Inchiodata, Frenata e Manovra.
- [ ] **Step 2:** eseguire → falliscono.
- [ ] **Step 3:** implementare. In `combat.gd`: `brake_amount`, il caso `brake` in `_apply_effects` (usa `_lose_speed`), `can_play` falso se un `brake` brucerebbe 0. In `card_db.gd`: dati, `_improve` (+1 a ogni campo `*_per` e `turbo_bonus` presente), `is_targeted`, `main_type`, `effect_lines` ("Danni 2 + vel.", "Freni fino a 5", "4 danni per punto", "4 scudo per punto", "Turbo: persa +1"). In `main.gd`: per `brake` bersaglio, colpo, "+scudo", "-N velocità" e suono come oggi.
- [ ] **Step 4:** riscrivere le prove vecchie su Frenata, Manovra, Fuorigiri, Sgasata; tutte verdi.
- [ ] **Step 5:** commit "Carte del mezzo legate alla velocità".

### Task 2: i nemici frenano e pagano se spinti

**Files:** Modify `scripts/combat.gd` (`_enemy_turn`, `_enemy_drives`), `scripts/config.gd`; Test `tests/test_combat.gd`

**Interfaces — Produces:** `Combat.speed_cap() -> int`: il più basso fra limite attuale e prossimo, `TRACK_CELLS - 1` se nessuno.

- [ ] **Step 1: prove che falliscono** — `test_enemy_braking()`, `test_enemy_pays_when_pushed()`; TurboDiesel69, giocatore lontano:
  - turno 1 (rettilineo, poi curva 4): nemico a 6 senza mosse chiude a 4 senza danno; nemico a 3 con mossa +2 chiude a 4.
  - turno 2 (curva 4): nemico a 6 perde 6 vita e chiude a 4; al turno dopo non paga più.
  - nemico a 6 con 5 vita, unico: scontro vinto, vita del giocatore invariata.
  - nemico a 6 in curva col giocatore a 5 sullo stesso binario: paga 6 e resta a 6.
  - ragno che salta da 3 a 6 con tetto 4: chiude a 4 senza danno.
  - nemico a 7 con mossa -1 in curva: paga 9.
- [ ] **Step 2:** eseguire → falliscono.
- [ ] **Step 3:** implementare nell'ordine del §5.3 della spec; vita nuova in `config.gd`.
- [ ] **Step 4:** riscrivere `test_enemy_speed` e `test_enemy_drive` sulle regole nuove; tutte verdi.
- [ ] **Step 5:** commit "I nemici in corsa frenano da soli e pagano se spinti".

### Task 3: la mossa annunciata è quella vera

**Files:** Modify `scripts/combat.gd`, `scripts/hud_view.gd` (`_enemy_info`), `scripts/main.gd` (`_refresh`); Test `tests/test_combat.gd`

**Interfaces — Produces:**
- `Combat.copy() -> RefCounted`: copia indipendente, stessa sequenza casuale, nessun segnale collegato
- `Combat.preview_enemies() -> Array[Dictionary]`, una voce per nemico: `{"steps": int, "switch": bool, "pay": int}`
- `HudView.enemy_plans: Array[Dictionary]`

- [ ] **Step 1: prove che falliscono** — `test_enemy_preview()`:
  - per ogni scontro in corsa e ogni coppia, 12 turni passati senza giocare: `steps`, `switch` e `pay` di ogni nemico coincidono con quello che succede nel suo turno (con vita del giocatore alta perché lo scontro non finisca);
  - l'anteprima non cambia velocità, vita, mano, mazzo né `rng.state`, e non emette segnali.
- [ ] **Step 2:** eseguire → falliscono.
- [ ] **Step 3:** implementare: la copia gioca il turno dei nemici. `_enemy_info` usa `enemy_plans`: cambio di binario = icona `swap` più lo spostamento se non è zero; avanti `faster +N`; indietro `weak -N`; fermo icona nuova `hold` con "0". L'avviso usa `pay`.
- [ ] **Step 4:** tutte verdi. **Step 5:** commit "La mossa annunciata dei nemici è quella che faranno".

### Task 4: i numeri vivi sulle carte

**Files:** Modify `scripts/combat.gd`, `scripts/card_db.gd`, `scripts/card_view.gd`, `scripts/info_box.gd`, `scripts/main.gd` (`_rebuild_hand`, passaggio del puntatore); Test `tests/test_combat.gd`

**Interfaces — Produces:** `Combat.live_lines(hand_index: int) -> Array[String]`: righe coi numeri del momento, vuoto se la carta non dipende dalla velocità.

- [ ] **Step 1: prove che falliscono** — `test_live_lines()`:
  - Sgasata a 7 → `["+1 velocità", "10 danni"]`; a 9 → 11 danni; con Forza 2 a 7 → 12; Sgasata+ a 7 → `["+2 velocità", "14 danni"]`
  - Schianto a 7 → `["Freni 5", "20 danni"]`; a 3 → `["Freni 3", "12 danni"]`
  - Frenata su ATSniffer42b a 7 → `["Freni 3", "12 scudo"]`; Inchiodata a 7 → `["Freni 3", "12 scudo"]`
  - Manovra a 5 → `["Freni 3", "Turbo 4"]`; Slancio in curva a 4 → `["4 scudo"]`
  - Iniezione, e ogni carta a piedi → `[]`
- [ ] **Step 2:** eseguire → falliscono.
- [ ] **Step 3:** implementare; `CardView` disegna `live_lines` se presenti; passando sopra, il riquadro mostra la regola di `face_lines`.
- [ ] **Step 4:** tutte verdi; immagini dello scontro in corsa con `proposte/scatto.tscn` per controllare che i testi stiano nella carta.
- [ ] **Step 5:** commit "Le carte mostrano il numero del momento".

### Task 5: lo strumento di misura

**Files:** Create `tests/misura_corsa.gd`

- [ ] **Step 1:** `$GODOT --headless --path . --script res://tests/misura_corsa.gd -- <personaggio> <mezzo>` stampa, per i tre modi di giocare della spec §9, vittorie, durata, vita persa e vita minima rimasta vincendo, tratti chiusi oltre, vittorie per scontro. 12 partite per scontro. Una coppia per avvio, così le quattro girano insieme.
- [ ] **Step 2:** eseguire le quattro coppie; confrontare con gli intervalli della spec §9. Fuori intervallo: solo vita dei nemici, entro il 15%.
- [ ] **Step 3:** commit "Strumento per misurare lo scontro in corsa".

### Task 6: documenti e immagini

**Files:** Modify `DESIGN.md`, `README.md`, `DA_FARE.md`; Create `anteprima/corsa-carica-e-scarica.png`

- [ ] **Step 1:** aggiornare le sezioni elencate al §10 della spec. **Step 2:** immagine nuova dello scontro. **Step 3:** prove complete verdi, commit "Documenti: carica e scarica".
