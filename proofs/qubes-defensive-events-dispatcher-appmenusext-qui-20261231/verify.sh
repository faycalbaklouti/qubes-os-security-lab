#!/bin/bash
# Before/after verification of the patch bundle. "Before" means the new
# tests run against the base sources, "after" means the patched sources.
set -u
BUNDLE_DIR="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR to clean Qubes git checkouts}"
T=$(mktemp -d)
W=$T/work
S=$T/scratch
SHIMS=$BUNDLE_DIR/harnesses/shims
IMG=$REPOS_DIR/qubes-linux-utils/imgconverter
QREXEC=$REPOS_DIR/qubes-core-qrexec
A=$W/qubes-core-admin-client
L=$W/qubes-desktop-linux-common
M=$W/qubes-desktop-linux-manager
BASE_A=e25f8150ed96
BASE_L=992d022cd39b
BASE_M=29328b587ebc
mkdir -p "$W" "$S"
for r in qubes-core-admin-client qubes-desktop-linux-common qubes-desktop-linux-manager; do
  case $r in
    qubes-core-admin-client) base=$BASE_A;;
    qubes-desktop-linux-common) base=$BASE_L;;
    qubes-desktop-linux-manager) base=$BASE_M;;
  esac
  git clone -q "$REPOS_DIR/$r" "$W/$r"
  git -C "$W/$r" checkout -q "$base"
  git -C "$W/$r" -c user.name=verify -c user.email=verify@example.invalid am -q "$BUNDLE_DIR"/patches/$r/*.patch
done
summary() { grep -E '^(FAILED|ERROR|[0-9]+ (passed|failed)|Ran |OK|FAILED \()' ; }
worktree() { git -C "$1" worktree add -q --detach "$2" "$3"; }
echo "date: $(date -u +%Y-%m-%dT%H:%MZ)"
echo "python: $(python3 --version)  pytest: $(python3 -m pytest --version 2>&1 | head -1)"

echo; echo "##### qubes-core-admin-client: new tests against base sources (expect failures)"
worktree "$A" "$S/A-before" HEAD
git -C "$S/A-before" checkout -q $BASE_A -- qubesadmin/events qubesadmin/devices.py
( cd "$S/A-before" && PYTHONPATH=test-packages:. python3 -m pytest -q -p no:cacheprovider \
    qubesadmin/tests/events.py qubesadmin/tests/devices.py 2>&1 | summary )
echo; echo "##### qubes-core-admin-client: new tests against patched sources (expect pass)"
( cd "$A" && PYTHONPATH=test-packages:. python3 -m pytest -q -p no:cacheprovider \
    qubesadmin/tests/events.py qubesadmin/tests/devices.py 2>&1 | summary )
echo; echo "##### qubes-core-admin-client: unit suite, base vs patched (integration tests need a Qubes host)"
FULL="python3 -m pytest -q -p no:cacheprovider -o python_files=*.py --ignore=qubesadmin/tests/integ.py --ignore=qubesadmin/tests/integ_selftest.py qubesadmin/tests"
worktree "$A" "$S/A-base" $BASE_A
( cd "$S/A-base" && PYTHONPATH=test-packages:. $FULL > "$S/A-base.out" 2>&1 )
( cd "$A" && PYTHONPATH=test-packages:. $FULL > "$S/A-patched.out" 2>&1 )
echo "base:";    grep -E '^[0-9]+ (passed|failed)' "$S/A-base.out"
echo "patched:"; grep -E '^[0-9]+ (passed|failed)' "$S/A-patched.out"
grep -E '^FAILED' "$S/A-base.out" | sort > "$S/A-base.failed"
grep -E '^FAILED' "$S/A-patched.out" | sort > "$S/A-patched.failed"
echo "failing test ids, base vs patched:"
diff "$S/A-base.failed" "$S/A-patched.failed" && echo "same $(wc -l < "$S/A-base.failed") failing tests in both, no regression"

echo; echo "##### qubes-desktop-linux-common: new tests against base sources (expect failures)"
worktree "$L" "$S/L-before" HEAD
git -C "$S/L-before" checkout -q $BASE_L -- qubesappmenusext
( cd "$S/L-before" && PYTHONPATH=$A:$IMG python3 -m unittest qubesappmenus.tests 2>&1 | summary )
echo; echo "##### qubes-desktop-linux-common: new tests against patched sources (expect pass)"
( cd "$L" && PYTHONPATH=$A:$IMG python3 -m unittest qubesappmenus.tests 2>&1 | summary )

echo; echo "##### qubes-desktop-linux-manager: new tests against base sources (expect failures)"
worktree "$M" "$S/M-before" HEAD
git -C "$S/M-before" checkout -q $BASE_M -- qui/tray
( cd "$S/M-before" && PYTHONPATH=$A:$QREXEC:$SHIMS xvfb-run -a python3 -m pytest -q -p no:cacheprovider \
    qui/tests/test_domains.py qui/tests/test_updates.py 2>&1 | summary )
echo; echo "##### qubes-desktop-linux-manager: qui suite, base vs patched (qubes_config tests need ansible_runner, not installed)"
worktree "$M" "$S/M-base" $BASE_M
echo "base:";    ( cd "$S/M-base" && PYTHONPATH=$A:$QREXEC:$SHIMS xvfb-run -a python3 -m pytest -q -p no:cacheprovider qui 2>&1 | summary )
echo "patched:"; ( cd "$M" && PYTHONPATH=$A:$QREXEC:$SHIMS xvfb-run -a python3 -m pytest -q -p no:cacheprovider qui 2>&1 | summary )

echo; echo "##### pylint (messages on touched files, base vs patched)"
PYL="python3 -m pylint --extension-pkg-whitelist=rpm,lxml"
echo "admin-client base:";    ( cd "$S/A-base" && PYTHONPATH=test-packages $PYL qubesadmin/events qubesadmin/devices.py 2>&1 | grep -E '^(qubesadmin|Your code)' )
echo "admin-client patched:"; ( cd "$A" && PYTHONPATH=test-packages $PYL qubesadmin/events qubesadmin/devices.py qubesadmin/tests/events.py qubesadmin/tests/devices.py 2>&1 | grep -E '^(qubesadmin|Your code)' )
echo "desktop-linux-common patched:"; ( cd "$L" && PYTHONPATH=$A:$IMG $PYL qubesappmenus 2>&1 | grep -E '^(qubesappmenus|Your code)' )
echo "desktop-linux-manager base:";    ( cd "$S/M-base" && PYTHONPATH=$A:$QREXEC:$SHIMS $PYL --rcfile=.pylintrc qui/tray 2>&1 | grep -E '^(qui|Your code)' | grep -v no-member )
echo "desktop-linux-manager patched:"; ( cd "$M" && PYTHONPATH=$A:$QREXEC:$SHIMS $PYL --rcfile=.pylintrc qui/tray 2>&1 | grep -E '^(qui|Your code)' | grep -v no-member )

echo; echo "##### black -l88 --check (desktop-linux-manager enforces it in CI)"
( cd "$M" && black -l88 --check qui/tray/domains.py qui/tray/updates.py qui/tests/test_domains.py qui/tests/test_updates.py 2>&1 | tail -2 )
echo "admin-client is not black-formatted upstream, so only the touched hunks matter. black --check on the base and patched files:"
echo "base:";    ( cd "$S/A-base" && black --check qubesadmin/events qubesadmin/devices.py 2>&1 | tail -1 )
echo "patched:"; ( cd "$A" && black --check qubesadmin/events qubesadmin/devices.py 2>&1 | tail -1 )

echo; echo "##### mypy error counts on touched sources, base vs patched"
echo "admin-client base:";    ( cd "$S/A-base" && PYTHONPATH=. mypy --ignore-missing-imports qubesadmin/events qubesadmin/devices.py 2>&1 | tail -1 )
echo "admin-client patched:"; ( cd "$A" && PYTHONPATH=. mypy --ignore-missing-imports qubesadmin/events qubesadmin/devices.py 2>&1 | tail -1 )
echo "desktop-linux-manager (mypy.ini covers qubes_config only, untouched):"; ( cd "$M" && PYTHONPATH=$A mypy 2>&1 | tail -1 )

for w in A-before A-base L-before M-before M-base; do
  r=${w%%-*}; case $r in A) g=$A;; L) g=$L;; M) g=$M;; esac
  git -C "$g" worktree remove --force "$S/$w"
done
rm -rf "$T"
echo; echo "done"
