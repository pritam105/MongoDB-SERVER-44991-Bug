#!/usr/bin/env bash
set -euo pipefail

REPRO="./repro.sh"

echo "[warmup-4.2.1] Starting warmup: start + insert"
"$REPRO" start
"$REPRO" insert
echo "[warmup-4.2.1] Warmup complete. Ready for profiling."
