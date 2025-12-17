#!/usr/bin/env bash
set -euo pipefail

DBPATH="/data/4.2"
PORT=27018
MONGO_BIN="/opt/mongo/mongodb-4.2/bin"
REPRO="./repro.sh"
FLG="${FLAMEGRAPH:-$HOME/FlameGraph}"
SAMPLES_SECONDS="${SAMPLES_SECONDS:-180}"

ts() { date +"%Y%m%d-%H%M%S"; }

echo "[profile-4.2.1] dbpath=$DBPATH port=$PORT"

if [[ ! -x "$FLG/stackcollapse-perf.pl" || ! -x "$FLG/flamegraph.pl" ]]; then
  echo "[profile] ERROR: FlameGraph tools missing"; exit 1;
fi

if ! pgrep -f "mongod.*--dbpath $DBPATH" >/dev/null; then
  echo "[profile] mongod not running — starting via repro.sh"
  "$REPRO" start
fi

"$MONGO_BIN/mongo" --quiet --port "$PORT" --eval 'db.runCommand({ping:1})' >/dev/null \
  || { echo "[profile] ERROR: ping failed"; exit 1; }

PID=$(pgrep -f "mongod.*--dbpath $DBPATH" | head -n1)
[[ -n "$PID" ]] || { echo "[profile] ERROR: mongod PID not found"; exit 1; }
echo "[profile] mongod PID=$PID"

RAW="out.4.2.1.$(ts).perf"
FOL="out.4.2.1.$(ts).folded"
SVG="flame.4.2.1.$(ts).svg"

echo "[profile] Starting perf for ${SAMPLES_SECONDS}s"
sudo perf record -F 99 -p "$PID" --call-graph dwarf -- sleep "$SAMPLES_SECONDS" &
PERF_PID=$!

echo "[profile] Running UPDATE workload"
"$REPRO" update

echo "[profile] Waiting for perf..."
wait "$PERF_PID" || true

echo "[profile] Generating flamegraph: $SVG"
sudo perf script > "$RAW"
"$FLG/stackcollapse-perf.pl" "$RAW" > "$FOL"
"$FLG/flamegraph.pl" "$FOL" > "$SVG"

echo "[profile] Done → $SVG"
echo "[profile] Look for __wt_row_leaf_key_work (expected hotspot in 4.2.x)"
