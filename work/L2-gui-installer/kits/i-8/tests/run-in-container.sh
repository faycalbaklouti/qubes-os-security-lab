#!/bin/bash
# usage: run-in-container.sh <qubes-manager tree> <pytest args...>
L=/srv/qubes-lab/runs/completion-20261212/L2-gui-installer
TREE=$1; shift
exec timeout 1500 podman run --rm -v "$TREE":/w:Z -v $L/src/qubes-core-admin-client:/cac:ro,Z -v $L/src/qubes-linux-utils:/lu:ro,Z -v $L/kits/i-8/tests:/kt:ro,Z -w /w localhost/l2-qmgr-test bash -c "cp -r /cac /tmp/cac && pip3 install -q --no-deps --root-user-action=ignore /tmp/cac >/dev/null 2>&1; make ui >/dev/null && make res >/dev/null && PYTHONPATH=/cac:/lu/imgconverter:. QT_QPA_PLATFORM=offscreen xvfb-run -a python3 -m pytest -p no:cacheprovider -q $*"
