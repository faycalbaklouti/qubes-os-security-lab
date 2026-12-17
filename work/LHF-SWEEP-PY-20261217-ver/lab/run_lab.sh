#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/LHF-SWEEP-PY-20261217-ver
LAB=$V/lab
RAW=$V/raw
T=/srv/qubes-lab/tracker
mkdir -p "$RAW" "$V/src"

header() {
  echo "host: $(hostname)  boot_id: $(cat /proc/sys/kernel/random/boot_id)  date: $(date -u +%FT%TZ)"
  echo "KSM: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a) (not relevant: no timing or memory-sharing claim)"
}

if [ ! -x "$LAB/venv/bin/python" ]; then
  python3 -m venv "$LAB/venv"
  "$LAB/venv/bin/pip" install -q flask requests PyJWT python-dateutil PySocks
fi
PY=$LAB/venv/bin/python

rm -rf "$LAB/oq-post"
cp -r "$V/src/openqa-tests-qubesos" "$LAB/oq-post"
(cd "$LAB/oq-post" && git apply --check "$T/patches/verified/final-completion-20261212/03-openqa-tests-qubesos-comment-validation.diff" && git apply "$T/patches/verified/final-completion-20261212/03-openqa-tests-qubesos-comment-validation.diff")

{
  header
  echo "openqa-tests-qubesos: $(git -C "$V/src/openqa-tests-qubesos" log -1 --format='%H %cI')"
  "$PY" -c 'import flask, requests, sys; print("python", sys.version.split()[0], "flask", flask.__version__ if hasattr(flask, "__version__") else "?", "requests", requests.__version__)' 2>/dev/null
  echo
  echo "### 1. regex unit check (line 492 at upstream HEAD vs tracker patch 03)"
  "$PY" - <<'PY'
import re
head = r"[a-zA-Z0-9_,= -]*"
patch03 = r"[a-zA-Z0-9_.,= -]*"
for s in ['openQArun PR_LABEL=lab-test TEST_TEMPLATES=fedora-42',
          'openQArun VERSION=4.3',
          'openQArun PR_LABEL=lab-test WHONIX_REPO=a;b',
          'openQArun PR_LABEL=lab-test DEFAULT_TEMPLATE=x"y',
          '']:
    print(f'{s!r:55} HEAD re.match accepts: {re.match(head, s) is not None!s:5}  patch03 re.fullmatch accepts: {re.fullmatch(patch03, s) is not None}')
PY
  echo
  echo "### 2. webhook harness, upstream HEAD, USER_ALLOWLIST unset (default)"
  "$PY" "$LAB/check_comment_validation.py" "$V/src/openqa-tests-qubesos/api" 2>/dev/null
  echo
  echo "### 3. webhook harness, upstream HEAD + tracker patch 03, USER_ALLOWLIST unset"
  "$PY" "$LAB/check_comment_validation.py" "$LAB/oq-post/api" 2>/dev/null
  echo
  echo "### 4. webhook harness, upstream HEAD, USER_ALLOWLIST=lab-trusted-member"
  "$PY" "$LAB/check_comment_validation.py" "$V/src/openqa-tests-qubesos/api" lab-trusted-member 2>/dev/null
} > "$RAW/openqa-comment-validation.log" 2>&1

cp /srv/qubes-lab/repos/qubes-continuous-integration/scripts/start-openqa-repo "$LAB/start-openqa-repo"
{
  header
  echo "qubes-continuous-integration: $(git -C /srv/qubes-lab/repos/qubes-continuous-integration log -1 --format='%H %cI') (scripts/start-openqa-repo copied unchanged)"
  echo
  bash "$LAB/check_params_json.sh" "$LAB/start-openqa-repo"
} > "$RAW/start-openqa-repo-params-json.log" 2>&1

cp /srv/qubes-lab/repos/systemcheck/usr/libexec/systemcheck/canary-download "$LAB/canary-download"
{
  header
  echo "systemcheck: $(git -C /srv/qubes-lab/repos/systemcheck log -1 --format='%H %cI') (usr/libexec/systemcheck/canary-download copied unchanged)"
  "$PY" -c 'import requests, socks; print("requests", requests.__version__, "PySocks", socks.__version__)'
  echo
  "$PY" "$LAB/check_canary_size_limit.py" "$LAB/canary-download" 4000 50000000 200000000
} > "$RAW/systemcheck-canary-size-limit.log" 2>&1

{
  header
  echo "maqp/tfc: $(git -C /srv/qubes-lab/community-repos/maqp__tfc log -1 --format='%H %cI' 2>/dev/null)"
  for f in requirements.txt requirements-relay.txt; do
    echo "### pip-audit -r install/$f --no-deps --disable-pip"
    /srv/qubes-lab/tools/py-venv/bin/pip-audit -r "/srv/qubes-lab/community-repos/maqp__tfc/install/$f" --no-deps --disable-pip 2>&1 | grep -v '^\s*$' | head -40
  done
} > "$RAW/tfc-pip-audit.log" 2>&1

echo done
