#!/usr/bin/env bash
set -euo pipefail

WORKDIR="<lanes>/QUBES-HARNESS-VAR25-28/work/var03"
python3 "$WORKDIR/run_var03.py" 2>&1 | tee "$WORKDIR/var03-r44.log"
