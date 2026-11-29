#!/usr/bin/env bash
# Startet alle Messläufe der Reihe nach: Testlauf F01, Websuche, bm25 und hybrid mit Volltext,
# Export von runs als CSV; danach optional bm25 und hybrid auf Abstracts.
# Aufruf aus dem Projektordner:  bash messungen/messlauf_starten.sh
# Trockenlauf ohne API, arXiv und Kosten:  MESSLAUF_PROBE=1 bash messungen/messlauf_starten.sh
set -euo pipefail
cd "$(dirname "$0")/.."

PY=.venv/bin/python
[ -x "$PY" ] || PY=".venv/Scripts/python.exe"
PSQL=$(command -v psql || echo /opt/homebrew/opt/postgresql@18/bin/psql)
DB_URL=${DATABASE_URL:-postgresql:///algorithmusprojekt}
PROBE=""
if [ "${MESSLAUF_PROBE:-0}" = 1 ]; then PROBE="--probe"; fi

if [ -z "$PROBE" ]; then
  for key in ANTHROPIC_API_KEY VOYAGE_API_KEY; do
    if [ -z "${!key:-}" ]; then
      echo "$key fehlt. Erst setzen: export $key=\"...\"  (Anthropic: platform.claude.com, Voyage: dashboard.voyageai.com)"
      exit 1
    fi
  done
fi
unset ANTHROPIC_BASE_URL  # immer direkt an api.anthropic.com

echo "== Abhängigkeiten und Datenbank prüfen"
"$PY" -m pip install -q -r requirements.txt
"$PSQL" "$DB_URL" -q -c "SELECT 1" >/dev/null || { echo "PostgreSQL nicht erreichbar ($DB_URL). brew services start postgresql@18"; exit 1; }
"$PSQL" "$DB_URL" -q -f sql/schema.sql 2>/dev/null

run() { PYTHONPATH=src "$PY" -m evaluation.messlauf $PROBE "$@"; }

export_runs() {
  OUT="messungen/$(date +%F)_messlauf${PROBE:+_probe}"
  mkdir -p "$OUT"
  "$PSQL" "$DB_URL" -q -c "\\copy (SELECT * FROM runs ORDER BY id) TO '$OUT/runs.csv' WITH CSV HEADER"
  echo "runs exportiert nach $OUT/runs.csv"
}
ask() {  # im Trockenlauf immer ja
  [ -n "$PROBE" ] && return 0
  read -r -p "$1 [j/N] " answer
  [ "$answer" = j ]
}

echo "== 1/4 Testlauf F01: Websuche, dann bm25 und hybrid mit Volltext (je höchstens 3 Recherche-Aufrufe)"
run --fragen F01 --varianten agent_websearch
run --fragen F01 --varianten bm25,hybrid --volltext
ask "Sehen die drei Zeilen gut aus (Tokens > 0, kein Fehler)? Kosten in der Console geprüft? Weiter?" || { echo "Abgebrochen."; exit 0; }

REST=$(printf "F%02d," $(seq 2 25)); REST=${REST%,}
echo "== 2/4 Websuche: F02 bis F25"
run --fragen "$REST" --varianten agent_websearch

echo "== 3/4 Volltext: F02 bis F25 mit bm25 und hybrid (dauert wegen der Downloads am längsten)"
run --fragen "$REST" --varianten bm25,hybrid --volltext
export_runs

echo "== 4/4 optional: alle 25 Fragen mit bm25 und hybrid auf Abstracts (Vergleich Abstract gegen Volltext, L6)"
if ask "Guthaben reicht noch (ca. 15 bis 20 \$)? Abstract-Runde starten?"; then
  run --varianten bm25,hybrid
  export_runs
fi
echo "== Fertig. Jetzt committen und pushen:  git add messungen && git commit -m 'data(evaluation): measurement runs' && git push"
