#!/bin/bash
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
# Re-runs pre-fix reproduction, applies patch, and runs post-fix + regression verification
python3 "$DIR/../../scripts/run_f05_f06_f07.py"
