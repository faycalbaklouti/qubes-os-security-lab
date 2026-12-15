#!/bin/bash
# JQ-IF8 independent recheck of IF8 patches (judge rerun). Writes only under /var/tmp/jqif8.
set -u
B=/var/tmp/jqif8; mkdir -p $B; cd $B
exec > $B/run.log 2>&1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ) python=$(python3 --version 2>&1) git=$(git --version)"
[ -d venv ] || python3 -m venv --system-site-packages venv
. venv/bin/activate
pip install -q 'pylint==4.2.0' >/dev/null 2>&1; echo "pylint: $(pylint --version 2>/dev/null | head -1)"
[ -d src ] || git clone -q https://github.com/QubesOS/qubes-core-admin-client.git src
cd src
git fetch -q origin; git checkout -q -f 9bd168a0688eb48ff711a45994b393adcb1d9945; git clean -fdxq
echo "upstream main now: $(git rev-parse origin/main)  release4.3: $(git rev-parse origin/release4.3)"
curl -fsSL -o ../fix1.patch https://github.com/faycalbaklouti/qubes-os-security-lab/raw/2603088cf99a0d1383c62a27f445f9664bba2c83/proofs/QubesOS__qubes-core-admin-client__10960-lightdm-audio/fix1-10960-main.patch
curl -fsSL -o ../fix2.patch https://github.com/faycalbaklouti/qubes-os-security-lab/raw/90b68bd5c86dedac4dfcf33c63449cb1cb57d9d2/proofs/QubesOS__qubes-core-admin-client__10313-events-runtime-cache/fix2-10313-main.patch
echo "== published patch hashes"; sha256sum ../fix1.patch ../fix2.patch
export GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
git branch -f base 9bd168a0688eb48ff711a45994b393adcb1d9945
git checkout -q -B fix1 base && git am -q ../fix1.patch && echo "fix1 commit $(git rev-parse HEAD) tree $(git rev-parse HEAD^{tree})"
git checkout -q -B fix2 base && git am -q ../fix2.patch && echo "fix2 commit $(git rev-parse HEAD) tree $(git rev-parse HEAD^{tree})"
git checkout -q -B both fix1 && git am -q ../fix2.patch && echo "both commit $(git rev-parse HEAD)"
git log -2 --format='%h author=%an <%ae> committer=%cn <%ce> %s' fix1 | head -1
git log -1 --format='%h author=%an <%ae> committer=%cn <%ce> %s' fix2
[ -e version ] || true
pip install -q --no-deps -e . >/dev/null 2>&1
for br in base fix1 fix2 both; do
  git checkout -q -f $br
  PYTHONPATH=test-packages timeout 1200 xvfb-run -a python3 -m unittest discover -s qubesadmin/tests -p '*.py' > ../suite-$br.log 2>&1
  echo "== suite $br: $(grep -E '^(Ran|OK|FAILED)' ../suite-$br.log | tr '\n' ' ')"
done
echo "== fail-before: fix1 tests on main code"
git checkout -q -f base; git checkout fix1 -- qubesadmin/tests/tools/qvm_start_daemon.py
PYTHONPATH=test-packages xvfb-run -a python3 -m unittest -v qubesadmin.tests.tools.qvm_start_daemon 2>&1 | grep -E 'test_09|^Ran|^OK|^FAILED'
git checkout -q -f base
echo "== fail-before: fix2 tests on main code"
git checkout fix2 -- qubesadmin/tests/events.py
PYTHONPATH=test-packages python3 -m unittest -v qubesadmin.tests.events 2>&1 | grep -E 'runtime_properties|^Ran|^OK|^FAILED|FAIL:' | sort | uniq -c
git checkout -q -f base
echo "== pass-after targeted"
git checkout -q -f fix1; PYTHONPATH=test-packages xvfb-run -a python3 -m unittest qubesadmin.tests.tools.qvm_start_daemon 2>&1 | tail -1
git checkout -q -f fix2; PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.events qubesadmin.tests.app 2>&1 | tail -1
echo "== pylint (CI command, whole package) per branch"
for br in base fix1 fix2; do
  git checkout -q -f $br
  PYTHONPATH=test-packages timeout 900 pylint --extension-pkg-whitelist=rpm,lxml qubesadmin > ../pylint-$br.log 2>&1
  echo "$br: $(grep -E 'rated at' ../pylint-$br.log) msgs=$(grep -cE '^[a-z].*: [CRWEF][0-9]{4}' ../pylint-$br.log)"
done
diff <(grep -E ': [CRWEF][0-9]{4}' ../pylint-base.log | sed -E 's/:[0-9]+:[0-9]+:/:/' | sort) <(grep -E ': [CRWEF][0-9]{4}' ../pylint-fix1.log | sed -E 's/:[0-9]+:[0-9]+:/:/' | sort) && echo "pylint fix1: no new messages vs main"
diff <(grep -E ': [CRWEF][0-9]{4}' ../pylint-base.log | sed -E 's/:[0-9]+:[0-9]+:/:/' | sort) <(grep -E ': [CRWEF][0-9]{4}' ../pylint-fix2.log | sed -E 's/:[0-9]+:[0-9]+:/:/' | sort) && echo "pylint fix2: no new messages vs main"
echo "== merge-tree vs overlapping open PRs (new conflicts only)"
for n in 541 544 533 405 388 333 538 523 491 445 428 427 320 36; do
  git fetch -q origin pull/$n/head:pr$n 2>/dev/null || { echo "pr$n fetch failed"; continue; }
  b=$(git merge-tree --write-tree --name-only --no-messages base pr$n 2>/dev/null | tail -n +2 | sort | tr '\n' ' ')
  for f in fix1 fix2; do
    c=$(git merge-tree --write-tree --name-only --no-messages $f pr$n 2>/dev/null | tail -n +2 | sort | tr '\n' ' ')
    if [ "$c" != "$b" ]; then echo "pr$n x $f: NEW conflicts: [$c] (base: [$b])"; else echo "pr$n x $f: same as main [${c:-none}]"; fi
  done
done
echo "== cherry-pick onto release4.3"
for f in fix1 fix2; do
  git checkout -q -f -B r43-$f origin/release4.3
  if git cherry-pick -x $f >/dev/null 2>&1; then echo "$f -> release4.3: clean"; else echo "$f -> release4.3: CONFLICT in $(git diff --name-only --diff-filter=U | tr '\n' ' ')"; git cherry-pick --abort; fi
done
git checkout -q -f base
echo "ALLDONE end=$(date -u +%FT%TZ)"
