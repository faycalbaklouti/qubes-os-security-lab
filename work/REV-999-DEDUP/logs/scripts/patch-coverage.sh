#!/bin/bash
# Coverage of the lines this commit adds, from a run of the two touched test modules with the repository's ./run-tests.
# usage: patch-coverage.sh  (on the host; runs in the Fedora 41 container)
set -u
W=/srv/lanes/REV-999-DEDUP/tmp/work
C=rev999-fc41-b
podman exec -w /w/rev -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec $C \
  ./run-tests -q -p no:cacheprovider qubes/tests/firewall.py qubes/tests/vm/mix/net.py 2>&1 | grep -E 'passed|failed'
podman exec -w /w/rev $C python3 -m coverage json --rcfile=ci/coveragerc -o /tmp/cov.json --include='qubes/firewall.py,qubes/vm/mix/net.py' >/dev/null
podman exec -w /w/rev $C cat /tmp/cov.json > $W/logs/patch-coverage.json
python3 - <<'PY'
import json, subprocess
W = "/srv/lanes/REV-999-DEDUP/tmp/work"
cov = json.load(open(f"{W}/logs/patch-coverage.json"))["files"]
for f in ("qubes/firewall.py", "qubes/vm/mix/net.py"):
    diff = subprocess.run(["git", "-C", f"{W}/rev", "diff", "-U0", "HEAD~1", "HEAD", "--", f], capture_output=True, text=True).stdout
    added, n = [], 0
    for line in diff.splitlines():
        if line.startswith("@@"):
            n = int(line.split("+")[1].split(",")[0].split(" ")[0])
        elif line.startswith("+") and not line.startswith("+++"):
            added.append(n); n += 1
    c = cov[f]
    executed, missing = set(c["executed_lines"]), set(c["missing_lines"])
    stm = [l for l in added if l in executed or l in missing]
    miss = [l for l in added if l in missing]
    print(f"{f}: {len(added)} added lines, {len(stm)} of them statements, executed {len(stm) - len(miss)}, not executed {miss if miss else 'none'}")
PY
rm -f $W/rev/.coverage; rm -rf $W/rev/test-packages/qubes.egg-info
