#!/bin/bash
# Bilder nur für Gebäude mit Etagen, die geprüft werden müssen (nie abgenommen oder geändert).
# Aufruf: GODOT=<Godot-Binary> tools/raumpruefung.sh [Ordner]
# Das Bildskript wird nach 250 s beendet; b_mitte.png liegt dann längst vor.
cd "$(dirname "$0")/.." || exit 1
ordner="${1:-/tmp/raumpruefung}"
godot="${GODOT:-godot}"
status="$("$godot" --headless --path . --script res://tools/raumabnahme.gd -- status 2>/dev/null | grep '/')"
echo "$status"
for gebaeude in $(echo "$status" | grep -P '\tprüfen' | cut -d/ -f1 | sort -u); do
	mkdir -p "$ordner/$gebaeude"
	timeout 250 xvfb-run -a -s "-screen 0 1920x1080x24" "$godot" --path . --resolution 1920x1080 \
		--script res://tests/pruef_gebaeude_bild.gd -- "$gebaeude" "$ordner/$gebaeude" alle >"$ordner/$gebaeude/log.txt" 2>&1
	echo "Bild: $ordner/$gebaeude/b_mitte.png"
done
