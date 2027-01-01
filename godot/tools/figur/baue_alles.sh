#!/usr/bin/env bash
# Kompletter Lauf: Vorlagen auswerten, Figur bauen und prüfen, Gehzyklus prüfen und rendern, Spielbilder ablegen.
# Aufruf: FIGUR=greta|otto|teo|mira|ilja|rosa FIGUR_ARBEIT=... BLENDER_USER_RESOURCES=... tools/figur/baue_alles.sh
# Voraussetzungen und Zielwerte: README.md in diesem Ordner.
set -euo pipefail
: "${FIGUR_ARBEIT:?Arbeitsordner angeben}"
: "${BLENDER_USER_RESOURCES:?Blender-Ordner mit MPFB angeben}"
export FIGUR_ARBEIT="$(realpath -m "$FIGUR_ARBEIT")"
cd "$(dirname "$0")"
export PYTHONDONTWRITEBYTECODE=1

python3 vorlagen.py
blender -b --python-exit-code 1 --python baue.py > "$FIGUR_ARBEIT/baue.log" 2>&1
grep -E "^(GESICHT|ANZUG|HUELLE|PROJEKTION|PIXEL|FREI)" "$FIGUR_ARBEIT/baue.log"
for modus in pruefen bilder spiel; do
  blender -b "$FIGUR_ARBEIT/figur.blend" --python-exit-code 1 --python lauf.py -- "$modus" > "$FIGUR_ARBEIT/lauf_$modus.log" 2>&1
done
grep -E "^(BODEN|STOFF)" "$FIGUR_ARBEIT/lauf_pruefen.log"
python3 sprites.py
python3 film.py
python3 vergleichsbild.py
python3 breiten.py
if [ -d "$FIGUR_ARBEIT/erkennung" ]; then
  python3 erkennen.py "$FIGUR_ARBEIT/bild/portrait.png" "$FIGUR_ARBEIT"/bild/k[+-]*.png
fi
