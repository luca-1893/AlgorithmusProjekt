#!/usr/bin/env bash
# Startet alle Messläufe der Reihe nach: Testlauf F01, alle Fragen mit Abstract,
# danach bm25 und hybrid mit Volltext; zum Schluss Export von runs als CSV.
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

echo "== 1/3 Testlauf: Frage F01 in allen drei Varianten"
run --fragen F01
if [ -z "$PROBE" ]; then
  read -r -p "Sehen die drei Zeilen gut aus (Tokens > 0, kein Fehler)? Weiter mit allen Fragen? [j/N] " answer
  [ "$answer" = j ] || { echo "Abgebrochen."; exit 0; }
fi

REST=$(printf "F%02d," $(seq 2 25)); REST=${REST%,}
echo "== 2/3 Abstract: F02 bis F25 in allen drei Varianten (dauert etwa 1 bis 2 Stunden)"
run --fragen "$REST"

echo "== 3/3 Volltext: alle 25 Fragen mit bm25 und hybrid (agent_websearch braucht keinen Volltext)"
run --volltext --varianten bm25,hybrid

OUT="messungen/$(date +%F)_messlauf${PROBE:+_probe}"
mkdir -p "$OUT"
"$PSQL" "$DB_URL" -q -c "\copy (SELECT * FROM runs ORDER BY id) TO '$OUT/runs.csv' WITH CSV HEADER"
echo "== Fertig. runs exportiert nach $OUT/runs.csv"
echo "Jetzt committen und pushen:  git add messungen && git commit -m 'data(evaluation): measurement runs' && git push"
