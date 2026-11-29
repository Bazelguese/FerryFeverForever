#!/bin/bash
# Assembla la pagina web dell'officina in web/out: il gioco esportato per il
# browser più officina.html. Serve Godot 4.7 con i modelli di esportazione Web
# (variante senza thread) installati.
#
# Uso:  web/costruisci.sh [percorso di godot]
set -e
cd "$(dirname "$0")/.."
GODOT="${1:-godot}"
OUT=web/out
TMP="$(mktemp -d)"
cp web/export_presets.cfg export_presets.cfg
"$GODOT" --headless --path . --export-release "Web" "$TMP/index.html" >/dev/null 2>&1 || true
test -f "$TMP/index.wasm" || { echo "Esportazione non riuscita: mancano i modelli di esportazione Web?"; exit 1; }
rm -rf "$OUT" && mkdir -p "$OUT"
cp "$TMP/index.js" "$OUT/godot.js"
# Il motore viaggia compresso: 40 MB sono troppi per un solo file della pagina.
gzip -9 -c "$TMP/index.wasm" > "$OUT/engine.wasm"
# Il pacchetto del gioco prende un'estensione che la pagina può servire.
cp "$TMP/index.pck" "$OUT/game.wasm"
cp "$TMP/index.audio.worklet.js" "$TMP/index.audio.position.worklet.js" "$OUT/"
WASM=$(stat -c %s "$TMP/index.wasm")
PCK=$(stat -c %s "$TMP/index.pck")
sed -e "s/__PCK_SIZE__/$PCK/" -e "s/'index.wasm': [0-9]*/'index.wasm': $WASM/" web/officina.html > "$OUT/officina.html"
rm -rf "$TMP"
ls -la "$OUT"
