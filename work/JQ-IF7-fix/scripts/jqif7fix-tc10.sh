#!/bin/bash
# JQ-IF7-fix: independent judge re-run of TC_10_ZFSPool for IF7-9855-pr-v2,
# with the environment core-admin's CI run-tests sets up
# (setup.py egg_info --egg-base test-packages, PYTHONPATH=test-packages:qrexec, QUBES_TEST=1).
set -u
W=/var/tmp/jqif7-zfs
R=$W/qubes-core-admin
LOG=$W/jqif7fix-logs
B=$W/qubes-core-admin-9855-v2.bundle
MAIN=d6f47cb426bfe65aff8cc444d37cde7e147d5c3d
V1=c6023498
exec 9>"$W/.tc10.lock"
flock -n 9 || { echo "ABORT: another TC_10 run holds $W/.tc10.lock"; exit 1; }
if sudo zpool list testpool > /dev/null 2>&1; then
  echo "ABORT: zpool testpool already exists (another run?)"; exit 1
fi
rm -rf "$LOG"; mkdir -p "$LOG"
cd "$R" || exit 1
SUM=$LOG/SUMMARY.txt
: > "$SUM"

hdr() {
  echo "## run: $1"
  echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%Y-%m-%dT%H:%M:%SZ) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
  echo "## os: $(. /etc/os-release; echo "$PRETTY_NAME") kernel=$(uname -r)"
  echo "## zfs: $(zfs version 2>&1 | tr '\n' ' ')"
  echo "## $(python3 --version 2>&1), $(python3 -m pytest --version 2>&1 | head -1)"
  echo "## qubes-core-qrexec: $(git -C ../qubes-core-qrexec log -1 --format='%h %s')"
  echo "## HEAD=$(git rev-parse HEAD) tree=$(git rev-parse 'HEAD^{tree}')"
  echo "## git status --short:"; git status --short
}

run_tc() {  # $1 = log name, $2 = 1 to select TC_10_ZFSPool only, 0 for the whole file
  local name=$1 sel=$2 rc
  python3 setup.py -q egg_info --egg-base test-packages > "$LOG/$name.egg-info.log" 2>&1
  {
    hdr "$name"
    echo "## egg_info exit=$? entry_points: $(grep -c . test-packages/qubes.egg-info/entry_points.txt 2>&1) lines"
    echo "## zpool list before:"; sudo zpool list 2>&1
    if [ "$sel" = 1 ]; then
      echo '$ PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -v -p no:cacheprovider qubes/tests/storage_zfs.py -k TC_10_ZFSPool'
      PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -v -p no:cacheprovider qubes/tests/storage_zfs.py -k TC_10_ZFSPool
    else
      echo '$ PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -v -p no:cacheprovider qubes/tests/storage_zfs.py'
      PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -v -p no:cacheprovider qubes/tests/storage_zfs.py
    fi
    rc=$?
    echo "## pytest exit=$rc"
    echo "## zpool list after:"; sudo zpool list 2>&1; ls -la /var/tmp/testpool.img 2>&1
  } > "$LOG/$name.log" 2>&1
  echo "RUN $name: $(grep -E '^=+ .*(passed|failed|error).* in [0-9.]+s' "$LOG/$name.log" | tail -1) | $(grep -E '^(FAILED|ERROR) ' "$LOG/$name.log" | sed 's/^FAILED qubes.tests.storage_zfs.py:://' | tr '\n' ' ')" | tee -a "$SUM"
}

{
  echo "## bundle: $(sha256sum "$B")"
  git bundle verify "$B" 2>&1
  git fetch -q "$B" "+HEAD:refs/heads/jqif7fix-v2" 2>&1
  echo "## jqif7fix-v2 = $(git rev-parse jqif7fix-v2) tree $(git rev-parse 'jqif7fix-v2^{tree}') parent $(git rev-parse 'jqif7fix-v2^')"
  git log -1 --format='## author: %an <%ae> %ad%n## committer: %cn <%ce> %cd%n## sig: %G?' jqif7fix-v2
  echo "## message:"; git log -1 --format=%B jqif7fix-v2
  git diff --stat "$MAIN" jqif7fix-v2
  echo "## zfs.py diff v1 $V1 vs v2 (no output = identical):"
  git diff "$V1" jqif7fix-v2 -- qubes/storage/zfs.py | head -5
  git fetch -q origin main release4.3 2>&1
  echo "## origin/main=$(git rev-parse origin/main) origin/release4.3=$(git rev-parse origin/release4.3)"
  echo "## release4.3 vs main, zfs files (no output = identical):"
  git diff --stat origin/release4.3 "$MAIN" -- qubes/storage/zfs.py qubes/tests/storage_zfs.py
  echo "## recent upstream commits touching zfs files:"
  git log --oneline -8 origin/main -- qubes/storage/zfs.py qubes/tests/storage_zfs.py
} > "$LOG/commit-check.log" 2>&1
echo "RUN commit-check: $(grep -E '^## (jqif7fix-v2|origin/main|author|committer)' "$LOG/commit-check.log" | tr '\n' ' ')" | tee -a "$SUM"

# A: unmodified main
git checkout -q -f --detach "$MAIN" && run_tc tc10-main 1
# B: before = main's zfs.py + the v2 tests
git checkout -q -f --detach jqif7fix-v2 && git checkout -q "$MAIN" -- qubes/storage/zfs.py && run_tc tc10-before 1
# C: after = v2
git checkout -q -f --detach jqif7fix-v2 && run_tc tc10-after 1
# D: the whole storage_zfs.py at v2
run_tc storage-zfs-all-after 0
# E: mutant = v2 without the clone cache ack (clone_snapshot_to_volume_async only)
git checkout -q -f --detach jqif7fix-v2
cnt=$(grep -c 'cmd += \[source, dest\]' qubes/storage/zfs.py)
n=$(grep -n 'cmd += \[source, dest\]' qubes/storage/zfs.py | cut -d: -f1)
t=$((n + 3))
if [ "$cnt" = 1 ] && sed -n "${t}p" qubes/storage/zfs.py | grep -q 'self._ack_exists_nl(dest)'; then
  sed -i "${t}d" qubes/storage/zfs.py
  git diff > "$LOG/mutant-noack.diff"
  run_tc tc10-mutant-noack 1
else
  echo "RUN tc10-mutant-noack: MUTANT TARGET NOT FOUND (cnt=$cnt line=$t)" | tee -a "$SUM"
fi
git checkout -q -f --detach jqif7fix-v2
# F: release4.3 + clean cherry-pick of v2 (local scratch commit, never pushed)
if git checkout -q -f -B jqif7fix-r43 origin/release4.3 \
   && git -c user.name=judge-scratch -c user.email=judge-scratch@localhost cherry-pick jqif7fix-v2 > "$LOG/r43-cherry-pick.log" 2>&1; then
  run_tc tc10-release4.3 1
else
  echo "RUN tc10-release4.3: CHERRY-PICK FAILED" | tee -a "$SUM"; git cherry-pick --abort 2>/dev/null
fi
git checkout -q -f --detach jqif7fix-v2
git branch -D jqif7fix-r43 > /dev/null 2>&1
# G: lint on v2 (pylint as CI's checks:pylint, black as the repo's lint job)
{
  echo "## HEAD=$(git rev-parse HEAD)"
  echo '$ pylint --rcfile=.pylintrc qubes/storage/zfs.py qubes/tests/storage_zfs.py'
  "$W/venv/bin/python" -m pylint --version
  PYTHONPATH=test-packages:../qubes-core-qrexec "$W/venv/bin/python" -m pylint --rcfile=.pylintrc qubes/storage/zfs.py qubes/tests/storage_zfs.py
  echo "## pylint exit=$?"
  if [ ! -x "$W/venv-black/bin/black" ]; then
    python3 -m venv "$W/venv-black" && "$W/venv-black/bin/pip" -q install black > /dev/null 2>&1
  fi
  "$W/venv-black/bin/black" --version
  echo '$ black -l80 --check --diff qubes/storage/zfs.py qubes/tests/storage_zfs.py'
  "$W/venv-black/bin/black" -l80 --check --diff qubes/storage/zfs.py qubes/tests/storage_zfs.py
  echo "## black exit=$?"
} > "$LOG/lint.log" 2>&1
echo "RUN lint: $(grep -E 'rated at|## (pylint|black) exit|^black, ' "$LOG/lint.log" | tr '\n' ' ')" | tee -a "$SUM"
echo "RUN cleanup: zpool=$(sudo zpool list 2>&1 | head -1) img=$(ls /var/tmp/testpool.img 2>&1)" | tee -a "$SUM"
echo "DONE" | tee -a "$SUM"
