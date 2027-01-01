#!/usr/bin/env bash
# Feste Prüf-Pipeline: führt alle Tests aus (headless), fasst Ergebnisse zusammen.
# Aufruf: GODOT=/pfad/zu/godot tools/pruefe_alles.sh [Ausgabeordner]
# Rückgabe: 0 = alles grün, 1 = mindestens ein Test schlägt fehl oder hat Skriptfehler.
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
OUT="${1:-/tmp/einbruch_pruefung}"
mkdir -p "$OUT"
SUMMARY="$OUT/zusammenfassung.txt"
: > "$SUMMARY"
# Meldungen der Testumgebung (Software-Rendering, kein Tonausgerät, leerer Shader-Cache): keine Projektfehler
UMGEBUNGS_WARNUNGEN='Could not set V-Sync mode|Failed to load cached shader|All audio drivers failed'
fail=0
total=0
for f in tests/test_*.gd; do
  t=$(basename "$f" .gd)
  total=$((total+1))
  # Tests mit Screenshots brauchen ein Bild (virtuelles Display); reine Logik-Tests laufen direkt headless (schneller)
  if grep -q "save_png" "tests/$t.gd"; then
    timeout 600 xvfb-run -a "$GODOT" --path . --script "res://tests/$t.gd" > "$OUT/$t.txt" 2>&1
  else
    timeout 600 "$GODOT" --headless --path . --script "res://tests/$t.gd" > "$OUT/$t.txt" 2>&1
  fi
  rc=$?
  fails=$(grep -c '  FAIL' "$OUT/$t.txt")
  errs=$(grep -c 'SCRIPT ERROR\|Parse Error' "$OUT/$t.txt")
  warns=$(grep 'WARNING' "$OUT/$t.txt" | grep -v -E "$UMGEBUNGS_WARNUNGEN" | grep -c .)
  if [ "$rc" -ne 0 ] || [ "$fails" -ne 0 ] || [ "$errs" -ne 0 ] || [ "$warns" -ne 0 ]; then
    fail=$((fail+1))
    echo "FEHLER  $t  (rc=$rc, fehlgeschlagen=$fails, Skriptfehler=$errs, Warnungen=$warns)" | tee -a "$SUMMARY"
    # Wortlaut mit ausgeben: auf dem CI-Rechner kommt man an die Ausgabedateien nicht heran
    grep -A2 'WARNING' "$OUT/$t.txt" | grep -v -E "$UMGEBUNGS_WARNUNGEN" | head -12
  else
    echo "ok      $t" >> "$SUMMARY"
  fi
done
# Texttabelle: fehlende englische Fassungen sind ein Fehler, feste deutsche Texte nur eine Warnung
if python3 tools/texte_pruefen.py > "$OUT/texte.txt" 2>&1; then
  echo "ok      texte_pruefen" >> "$SUMMARY"
else
  fail=$((fail+1))
  echo "FEHLER  texte_pruefen (fehlende englische Texte, siehe $OUT/texte.txt)" | tee -a "$SUMMARY"
fi
echo "" | tee -a "$SUMMARY"
echo "Tests: $total · Fehler: $fail · Ausgabe: $OUT" | tee -a "$SUMMARY"
# Übersetzungen: gleiche Schlüssel in Deutsch und Englisch, keine deutschen Texte direkt im Code
if python3 tools/pruef_texte.py > "$OUT/uebersetzungen.txt" 2>&1; then echo "Übersetzungen: ok" | tee -a "$SUMMARY"; else echo "Übersetzungen: Auffälligkeiten, siehe $OUT/uebersetzungen.txt" | tee -a "$SUMMARY"; fail=$((fail+1)); fi
# Gebäudedaten gegen die Schemata in daten/schema/, und die Doku docs/GEBAEUDE_FORMAT.md muss aus ihnen erzeugt sein
if python3 tools/schema_pruefen.py > "$OUT/schema.txt" 2>&1; then echo "Gebäudeschema: ok" | tee -a "$SUMMARY"; else echo "Gebäudeschema: Fehler, siehe $OUT/schema.txt" | tee -a "$SUMMARY"; fail=$((fail+1)); fi
if python3 tools/schema_doku.py --pruefen > "$OUT/schema_doku.txt" 2>&1; then echo "Gebäudedoku: ok" | tee -a "$SUMMARY"; else echo "Gebäudedoku: veraltet, siehe $OUT/schema_doku.txt" | tee -a "$SUMMARY"; fail=$((fail+1)); fi
[ "$fail" -eq 0 ]
