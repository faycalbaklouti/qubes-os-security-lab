#!/usr/bin/env bash
# Rebuilds every patched tree from patches/ on the pinned base commits and
# checks it. Usage (stdout and stderr carry the whole report):
#   REPOS_DIR=<dir holding clones of the six repositories> bash verify.sh > verification.log 2>&1
# Network access is needed only when a dependency checkout or the Python
# virtual environment for the Salt harnesses is missing.
set -u -o pipefail

OUT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
FAILS=0

die() { echo "setup error: $*" >&2; exit 2; }
ok() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; FAILS=$((FAILS + 1)); }

[ -n "${REPOS_DIR:-}" ] || die "REPOS_DIR is not set"
[ -d "$REPOS_DIR" ] || die "REPOS_DIR is not a directory"
REPOS_DIR=$(cd "$REPOS_DIR" && pwd)
for tool in git python3 xvfb-run; do
    command -v "$tool" > /dev/null || die "missing tool: $tool"
done

SCR=$(mktemp -d) || die "mktemp failed"
trap 'rm -rf "$SCR"' EXIT

AUTHOR_NAME=faycalbaklouti
AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$AUTHOR_NAME GIT_COMMITTER_EMAIL=$AUTHOR_EMAIL

REPOS=(qubes-core-admin-client qubes-desktop-linux-common qubes-mgmt-salt
       qubes-mgmt-salt-dom0-update qubes-mgmt-salt-dom0-qvm
       qubes-mgmt-salt-dom0-virtual-machines)

tjson() { # repo field
    python3 - "$OUT/trees.json" "$1" "$2" <<'PY' || die "cannot read trees.json"
import json, sys
path, repo, field = sys.argv[1:4]
for entry in json.load(open(path))["repositories"]:
    if entry["repo"] == "QubesOS/" + repo:
        print(entry[field])
        break
else:
    sys.exit(1)
PY
}

# Pinned dependencies of the tests (not patched).
LINUX_UTILS_SHA=fc2391371f38e23cd996822fb6950a18a0a311db
SALT_BASE_SHA=1e7a3401260365e2943b072875a7d4ef9e3d8252

checkout_dep() { # name sha
    local src="$REPOS_DIR/$1"
    if [ ! -d "$src/.git" ]; then
        git clone -q --depth 1 "https://github.com/QubesOS/$1.git" "$src" \
            || die "cannot clone $1"
    fi
    git -C "$src" cat-file -e "$2^{commit}" 2> /dev/null \
        || git -C "$src" fetch -q --depth 1 origin "$2" \
        || die "cannot fetch $1 at $2"
    git clone -q --no-checkout --shared "$src" "$SCR/$1" || die "clone $1"
    git -C "$SCR/$1" checkout -q --detach "$2" || die "checkout $1"
}

# Python environment with Salt for the module harnesses.
VENV=${VENV:-$REPOS_DIR/.venv}
if [ ! -x "$VENV/bin/python" ]; then
    python3 -m venv "$VENV" || die "cannot create the virtual environment"
    "$VENV/bin/pip" install -q pytest "salt==3007.1" jinja2 pyyaml lxml \
        looseversion distro msgpack psutil packaging requests tornado \
        jmespath markupsafe || die "cannot install the Salt test environment"
fi

checkout_dep qubes-linux-utils "$LINUX_UTILS_SHA"
checkout_dep qubes-mgmt-salt-base "$SALT_BASE_SHA"

echo "git: $(git --version)"
echo "python: $(python3 --version)"
echo "salt: $("$VENV/bin/python" -c 'import salt.version; print(salt.version.__version__)')"
echo "qubes-linux-utils: $LINUX_UTILS_SHA"
echo "qubes-mgmt-salt-base: $SALT_BASE_SHA"

# 1. Rebuild each tree from its patch series and compare with trees.json.
for r in "${REPOS[@]}"; do
    base=$(tjson "$r" base)
    [ -d "$REPOS_DIR/$r/.git" ] || die "missing clone: $r"
    git -C "$REPOS_DIR/$r" cat-file -e "$base^{commit}" 2> /dev/null \
        || die "$r: base commit $base is not in the clone"
    git clone -q --no-checkout --shared "$REPOS_DIR/$r" "$SCR/$r" || die "clone $r"
    git -C "$SCR/$r" checkout -q --detach "$base" || die "checkout $r"
    if ! git -C "$SCR/$r" am -q --committer-date-is-author-date \
            "$OUT/$(tjson "$r" patch)" > "$SCR/am.out" 2>&1; then
        cat "$SCR/am.out"
        fail "$r: patch series does not apply to $base"
        continue
    fi
    head=$(git -C "$SCR/$r" rev-parse HEAD)
    tree=$(git -C "$SCR/$r" rev-parse 'HEAD^{tree}')
    if [ "$head" = "$(tjson "$r" head)" ] && [ "$tree" = "$(tjson "$r" tree)" ]; then
        ok "$r: rebuilt commit $head, tree $tree"
    else
        fail "$r: rebuilt $head / $tree differs from trees.json"
    fi
    want=$(tjson "$r" patch_sha256)
    have=$(sha256sum "$OUT/$(tjson "$r" patch)" | cut -d' ' -f1)
    if [ "$want" = "$have" ]; then
        ok "$r: patch file matches its recorded checksum"
    else
        fail "$r: patch file checksum differs from trees.json"
    fi
    if git -C "$SCR/$r" format-patch --stdout --no-numbered --no-signature \
            --zero-commit "$base..HEAD" | cmp -s - "$OUT/$(tjson "$r" patch)"; then
        ok "$r: patch file equals format-patch of the rebuilt commits"
    else
        fail "$r: patch file differs from format-patch of the rebuilt commits"
    fi
done

# 2. Commit hygiene: identity, equal dates, no trailers, clean whitespace.
for r in "${REPOS[@]}"; do
    base=$(tjson "$r" base)
    d=$SCR/$r
    bad=$(git -C "$d" log --format='%an|%ae|%cn|%ce|%ad|%cd' --date=raw "$base..HEAD" \
        | awk -F'|' -v n="$AUTHOR_NAME" -v e="$AUTHOR_EMAIL" \
            '!($1 == n && $2 == e && $3 == n && $4 == e && $5 == $6) { c++ } END { print c + 0 }')
    if [ "$bad" = 0 ]; then
        ok "$r: author and committer are $AUTHOR_NAME with equal dates on every commit"
    else
        fail "$r: $bad commits with a wrong identity or unequal dates"
    fi
    if git -C "$d" log --format=%B "$base..HEAD" | grep -qiE '^(Signed-off-by|Co-authored-by):'; then
        fail "$r: a commit message carries a Signed-off-by or Co-authored-by trailer"
    else
        ok "$r: no Signed-off-by or Co-authored-by trailers"
    fi
    git -C "$d" diff --check "$base" HEAD > /dev/null
    rc=$?
    if [ "$rc" -eq 0 ]; then ok "$r: git diff --check rc=0"; else fail "$r: git diff --check rc=$rc"; fi
done

ADMIN=$SCR/qubes-core-admin-client
DESKTOP_PP="$ADMIN:$SCR/qubes-linux-utils/imgconverter"
SALT_BASE=$SCR/qubes-mgmt-salt-base

run_test() { # repo dir test-id ; output goes to $SCR/run.out
    local repo=$1 dir=$2 id=$3
    case "$repo" in
    qubes-core-admin-client)
        (cd "$dir" && PYTHONPATH=test-packages xvfb-run -a python3 -m unittest "$id") ;;
    qubes-desktop-linux-common)
        (cd "$dir" && PYTHONPATH="$DESKTOP_PP" python3 -m unittest "$id") ;;
    *)
        (cd "$SCR" && TREE="$dir" ADMIN_CLIENT="$ADMIN" SALT_BASE="$SALT_BASE" \
            "$VENV/bin/python" -m pytest -q -p no:cacheprovider "$OUT/harnesses/$id") ;;
    esac > "$SCR/run.out" 2>&1
}

# 3. Three arms for every fix: red without it, green with it, red when reverted.
# repo|fix subject|test files copied onto the base for arm A|test id
CASES=(
"qubes-core-admin-client|Keep tilde in the sanitized backup restore log|qubesadmin/tests/backup/dispvm.py|qubesadmin.tests.backup.dispvm.TC_00_RestoreInDispVM.test_071_sanitize_log_printable_ascii"
"qubes-core-admin-client|Fix DeviceInfo.subdevices|qubesadmin/tests/devices.py|qubesadmin.tests.devices.TC_00_DeviceCollection.test_086_subdevices"
"qubes-desktop-linux-common|Do not emit an empty Categories entry|qubesappmenus/tests.py|qubesappmenus.tests.TC_00_Appmenus.test_101_sanitise_categories"
"qubes-desktop-linux-common|Accept digits, dots and hyphens in locale keys|qubesappmenus/tests.py|qubesappmenus.tests.TC_00_Appmenus.test_102_get_appmenus_localized_key"
"qubes-mgmt-salt|Pass non-ASCII script text through ssh-wrapper||test_ssh_wrapper.py::SshWrapperTest::test_non_ascii_heredoc"
"qubes-mgmt-salt-dom0-update|Strip every color sequence from qubes-dom0-update output||test_dom0_update.py::Dom0UpdateModuleTest::test_trailing_reset_sequence_is_removed"
"qubes-mgmt-salt-dom0-update|Format the latest_version() error message||test_dom0_update.py::Dom0UpdateModuleTest::test_failed_latest_version_raises_command_error"
"qubes-mgmt-salt-dom0-qvm|qvm.devices: create the assignment to detach with new()||test_dom0_qvm.py::QvmModuleTest::test_detach_unassigns_device"
"qubes-mgmt-salt-dom0-qvm|Drop duplicate names without skipping entries||test_dom0_qvm.py::QvmModuleTest::test_enable_duplicate_service_written_once"
"qubes-mgmt-salt-dom0-virtual-machines|Pass devices and firewall actions to qvm.vm||test_template_jinja.py::TemplateJinjaTest::test_devices_and_firewall_are_kept"
)

for c in "${CASES[@]}"; do
    IFS='|' read -r repo subject tfiles tid <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    fix=$(git -C "$d" log --format='%H%x09%s' "$base..HEAD" \
        | awk -F'\t' -v s="$subject" '$2 == s { print $1 }' | sed -n '1p')
    if [ -z "$fix" ]; then fail "$repo: no commit titled '$subject'"; continue; fi
    head=$(git -C "$d" rev-parse HEAD)

    if run_test "$repo" "$d" "$tid"; then
        ok "$repo: '$subject': test passes with the fix"
    else
        tail -n 20 "$SCR/run.out"; fail "$repo: '$subject': test fails with the fix"
    fi

    wt=$SCR/wt-a
    git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
    if [ -n "$tfiles" ]; then
        # shellcheck disable=SC2086
        git -C "$wt" checkout -q "$head" -- $tfiles || die "cannot copy tests for $repo"
    fi
    if run_test "$repo" "$wt" "$tid"; then
        fail "$repo: '$subject': test passes on the base"
    else
        ok "$repo: '$subject': test fails on the base"
    fi
    git -C "$d" worktree remove --force "$wt"

    wt=$SCR/wt-c
    git -C "$d" worktree add -q --detach "$wt" "$head" || die "worktree for $repo"
    if ! git -C "$wt" revert --no-commit "$fix" > /dev/null 2>&1; then
        fail "$repo: '$subject': cannot revert the fix"
    elif run_test "$repo" "$wt" "$tid"; then
        fail "$repo: '$subject': test passes with the fix reverted"
    else
        ok "$repo: '$subject': test fails with the fix reverted"
    fi
    git -C "$d" worktree remove --force "$wt"
done

# 4. Touched upstream suites: no regression and only the new tests added.
suite_result() { # dir, prints "<count> <OK|FAILED>"
    local count
    count=$(grep -E '^Ran [0-9]+ tests? ' "$SCR/suite.out" | sed -n '1p' | cut -d' ' -f2)
    if grep -q '^OK' "$SCR/suite.out"; then echo "${count:-0} OK"; else echo "${count:-0} FAILED"; fi
}

ADMIN_MODULES=(qubesadmin.tests.backup.dispvm qubesadmin.tests.devices
               qubesadmin.tests.tools.qvm_start_daemon)
run_admin_suite() {
    (cd "$1" && PYTHONPATH=test-packages xvfb-run -a python3 -m unittest "${ADMIN_MODULES[@]}") > "$SCR/suite.out" 2>&1
}
run_desktop_suite() {
    (cd "$1" && PYTHONPATH="$DESKTOP_PP" python3 -m unittest qubesappmenus.tests) > "$SCR/suite.out" 2>&1
}

for r in qubes-core-admin-client qubes-desktop-linux-common; do
    d=$SCR/$r
    base=$(tjson "$r" base)
    git -C "$d" worktree add -q --detach "$SCR/wt-s" "$base" || die "worktree for $r"
    if [ "$r" = qubes-core-admin-client ]; then
        run_admin_suite "$SCR/wt-s"; before=$(suite_result)
        run_admin_suite "$d"; after=$(suite_result)
    else
        run_desktop_suite "$SCR/wt-s"; before=$(suite_result)
        run_desktop_suite "$d"; after=$(suite_result)
    fi
    git -C "$d" worktree remove --force "$SCR/wt-s"
    echo "$r: base '$before', patched '$after'"
    if [ "${before#* }" = OK ] && [ "${after#* }" = OK ] \
            && [ $(( ${after% *} - ${before% *} )) -eq 2 ]; then
        ok "$r: touched upstream suite passes on the base and the patched tree, 2 tests added"
    else
        fail "$r: touched upstream suite regressed or gained an unexpected number of tests"
    fi
done

# 5. Lint as the repositories' CI runs it.
if (cd "$SCR/qubes-core-admin-client" && PYTHONPATH=test-packages python3 -m pylint \
        --extension-pkg-whitelist=rpm,lxml qubesadmin/backup/dispvm.py \
        qubesadmin/device_protocol.py qubesadmin/tools/qvm_start_daemon.py) > "$SCR/lint.out" 2>&1; then
    ok "qubes-core-admin-client: pylint on the changed modules exits 0"
else
    tail -n 20 "$SCR/lint.out"; fail "qubes-core-admin-client: pylint reports messages"
fi
if (cd "$SCR/qubes-desktop-linux-common" && PYTHONPATH="$DESKTOP_PP" python3 -m pylint \
        qubesappmenus) > "$SCR/lint.out" 2>&1; then
    ok "qubes-desktop-linux-common: pylint qubesappmenus exits 0"
else
    tail -n 20 "$SCR/lint.out"; fail "qubes-desktop-linux-common: pylint reports messages"
fi

if [ "$FAILS" -eq 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$FAILS checks failed"
    exit 1
fi
