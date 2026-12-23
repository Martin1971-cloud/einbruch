#!/usr/bin/env bash
# Startet alle Tests im Godot-Projekt nacheinander und meldet die fehlgeschlagenen.
# Aufruf: GODOT=/pfad/zum/godot-binary tools/pruefe_alles.sh
# Ohne Bildschirm (z. B. auf einem Server) wird xvfb-run genutzt, wenn es installiert ist.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJEKT="$ROOT/godot"
GODOT="${GODOT:?GODOT muss auf das Godot-Binary zeigen}"
AUSGABE="${AUSGABE:-$(mktemp -d)}"

if [ -z "${DISPLAY:-}" ] && command -v xvfb-run >/dev/null 2>&1; then
	LAUF=(xvfb-run -a "$GODOT")
else
	LAUF=("$GODOT")
fi

fehler=()
anzahl=0
for test in "$PROJEKT"/tests/test_*.gd; do
	name="$(basename "$test" .gd)"
	anzahl=$((anzahl + 1))
	if timeout 600 "${LAUF[@]}" --headless --path "$PROJEKT" --script "res://tests/$name.gd" >"$AUSGABE/$name.log" 2>&1; then
		echo "ok    $name"
	else
		echo "FEHL  $name  (Log: $AUSGABE/$name.log)"
		fehler+=("$name")
	fi
done

echo "---"
echo "$anzahl Tests, ${#fehler[@]} fehlgeschlagen"
if [ "${#fehler[@]}" -gt 0 ]; then
	exit 1
fi
