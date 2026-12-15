#!/bin/bash
python3 - <<'PY'
import inspect, qubes.vm
print(inspect.getsource(qubes.vm.validate_name))
PY
pgrep -af "qubes-dom0-update" | cut -c1-120
date -u +%FT%TZ
