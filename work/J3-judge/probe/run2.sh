#!/bin/bash
# usage: run.sh <stock|fix>   (J3 judge probe; read-only mounts except a copy of the tree)
J=/srv/qubes-lab/runs/completion-20261212/J3-judge
L=/srv/qubes-lab/runs/completion-20261212/L2-gui-installer
T=$J/src/qm-$1
exec timeout 900 podman run --rm --name j3-probe2-$1 --cpus 2 --memory 3g \
  -v "$T":/src:ro,Z -v $L/src/qubes-core-admin-client:/cac:ro,Z -v $L/src/qubes-linux-utils:/lu:ro,Z -v $J/probe:/probe:ro,Z \
  localhost/l2-qmgr-test bash -c "cp -r /src /tmp/w && cp /probe/test_j3_probe2.py /tmp/w/qubesmanager/tests/ && cd /tmp/w && cp -r /cac /tmp/cac && pip3 install -q --no-deps --root-user-action=ignore /tmp/cac >/dev/null 2>&1; make ui >/dev/null && make res >/dev/null && git -C /tmp/w log --oneline -1 2>/dev/null; PYTHONPATH=/cac:/lu/imgconverter:. QT_QPA_PLATFORM=offscreen xvfb-run -a python3 -m pytest -p no:cacheprovider -q -s qubesmanager/tests/test_j3_probe2.py 2>&1 | grep -E 'J3PROBE|passed|failed|Error|error'"
