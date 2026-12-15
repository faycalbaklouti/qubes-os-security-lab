#!/bin/bash
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-mgmt-salt-dom0-virtual-machines salt
SALT="qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false"
echo "== 1. state IDs of qvm.sys-gui with pillar qvm:sys-gui:name set to gui.test"
$SALT state.show_sls qvm.sys-gui pillar='{"qvm": {"sys-gui": {"name": "gui.test"}}}' 2>/dev/null | grep -E '^    [A-Za-z/].*:$' | head -30
echo "== 2. same, and the admin-global states with the permission set under the new name"
$SALT state.show_sls qvm.sys-gui pillar='{"qvm": {"sys-gui": {"name": "gui.test"}, "gui.test": {"admin-global-permissions": "ro"}}}' 2>/dev/null | grep -E 'admin-global|admin-local|gui.test' | head -20
echo "== 3. regex_escape filter"
$SALT slsutil.renderer string='{{ "sys.gui-x_1"|regex_escape }}' default_renderer=jinja 2>/dev/null
echo "== 4. python re.escape"
python3 -c 'import re; print(re.escape("sys.gui-x_1")); print(re.escape("sys-gui"))'
echo "== 5. qube name rules"
python3 - <<'PY'
import inspect, qubes.vm
print(inspect.getsource(qubes.vm.validate_name)[:900])
PY
date -u +%FT%TZ
