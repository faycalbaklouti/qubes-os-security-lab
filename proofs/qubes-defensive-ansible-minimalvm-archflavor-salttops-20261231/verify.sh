#!/bin/bash
# Verify the patch bundle against clean clones of the audited base commits.
#
# usage: QUBES_REPOS_DIR=<dir holding clones of the five repositories and of
#        qubes-core-admin-client> ./verify.sh
#
# For every repository the script clones the base commit, applies the
# patches, compares the resulting tree with trees.json, and runs the checks.
# Each check runs on the base tree (it must fail) and on the patched tree (it
# must pass). The script needs python3, git, make and pytest. It creates a
# virtual environment with ansible-core (pip, network access) when ansible
# is not installed. rpmbuild, black and shellcheck are used when present.
set -euo pipefail

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-ansible-min.XXXXXX)"
trap 'rm -rf "$RUN"' EXIT
export LC_ALL=C.UTF-8 PYTHONDONTWRITEBYTECODE=1

step() { printf '\n== %s\n' "$*"; }
fail() { printf 'FAIL: %s\n' "$*"; exit 1; }
expect_fail() { # description, command...
    local what="$1"; shift
    if "$@" >"$RUN/arm.log" 2>&1; then
        tail -n 5 "$RUN/arm.log"; fail "$what unexpectedly passed on the base tree"
    fi
    printf 'base tree fails as expected: %s\n' "$what"
}

REPOS="qubes-ansible qubes-builder-archlinux qubes-core-agent-linux qubes-mgmt-salt qubes-mgmt-salt-base-config"
mkdir -p "$RUN/base" "$RUN/patched"

step "clone base commits, apply patches, compare trees"
for repo in $REPOS; do
    info="$(python3 -c '
import json, sys
entry = json.load(open(sys.argv[1]))["repositories"][sys.argv[2]]
print(entry["base_commit"], entry["head_tree"])' "$OUT/trees.json" "$repo")"
    read -r base tree <<<"$info"
    for kind in base patched; do
        git clone -q --no-hardlinks "$REPOS_DIR/$repo" "$RUN/$kind/$repo"
        git -C "$RUN/$kind/$repo" checkout -q "$base"
    done
    patches=()
    for p in "$OUT/patches/$repo"/*.patch; do
        [ -e "$p" ] && patches+=("$p")
    done
    if [ "${#patches[@]}" -gt 0 ]; then
        git -C "$RUN/patched/$repo" -c user.name=verify \
            -c user.email=verify@example.invalid -c commit.gpgsign=false \
            am -q "${patches[@]}"
    fi
    got="$(git -C "$RUN/patched/$repo" rev-parse 'HEAD^{tree}')"
    [ "$got" = "$tree" ] || fail "$repo: tree $got differs from trees.json $tree"
    printf '%s: %d patches, tree %s matches trees.json\n' \
        "$repo" "${#patches[@]}" "$got"
done
[ "$(git -C "$RUN/patched/qubes-mgmt-salt-base-config" rev-parse HEAD)" = \
  "$(git -C "$RUN/base/qubes-mgmt-salt-base-config" rev-parse HEAD)" ] \
    || fail "qubes-mgmt-salt-base-config must stay unpatched"

step "python environment"
PY=python3
if ! python3 -c 'import ansible, pytest, yaml, jinja2' 2>/dev/null; then
    python3 -m venv --system-site-packages "$RUN/venv"
    "$RUN/venv/bin/pip" install -q ansible-core pytest pyyaml jinja2
    PY="$RUN/venv/bin/python"
fi
"$PY" -c 'import ansible; print("ansible-core", ansible.__version__)'
"$PY" -m pytest --version

step "qubes-ansible: unit tests (base tree + new tests must fail, patched must pass)"
TESTS=(
    tests/qubes/test_connection_units.py
    tests/qubes/test_default_strategy_units.py
    tests/qubes/test_helper_units.py
    tests/qubes/test_module_dom0_update_units.py
)
for t in "${TESTS[@]}"; do cp "$RUN/patched/qubes-ansible/$t" "$RUN/base/qubes-ansible/$t"; done
run_pytest() { # tree
    (cd "$1" && PYTHONPATH="$1:$REPOS_DIR/qubes-core-admin-client" \
        "$PY" -m pytest -q --no-header -p no:cacheprovider --tb=no "${TESTS[@]}")
}
expect_fail "qubes-ansible tests" run_pytest "$RUN/base/qubes-ansible"
grep -E '^[0-9]+ (passed|failed)|^FAILED' "$RUN/arm.log" | sed 's/ - .*//'
run_pytest "$RUN/patched/qubes-ansible" | tail -n 3
if command -v black >/dev/null; then
    (cd "$RUN/patched/qubes-ansible" && black -l80 -q --check \
        --extend-exclude artifacts/ . && echo "black -l80: clean")
fi

step "qubes-builder-archlinux: stage scripts against a stub chroot"
H="$OUT/harnesses"
expect_fail "stage script harness" python3 "$H/check_arch_builder_stages.py" "$RUN/base/qubes-builder-archlinux"
grep -E '^(flavor|FAIL)' "$RUN/arm.log"
python3 "$H/check_arch_builder_stages.py" "$RUN/patched/qubes-builder-archlinux"
if command -v shellcheck >/dev/null; then
    (cd "$RUN/patched/qubes-builder-archlinux" && shellcheck -S warning template_archlinux/02_install_groups.sh template_archlinux/04_install_qubes.sh && echo "shellcheck: clean")
fi

step "qubes-core-agent-linux: unit tests for the systemd files"
cp "$RUN/patched/qubes-core-agent-linux/qubesagent/test_vm_systemd.py" "$RUN/base/qubes-core-agent-linux/qubesagent/"
expect_fail "systemd file tests" bash -c "cd '$RUN/base/qubes-core-agent-linux' && python3 -m unittest qubesagent.test_vm_systemd"
grep -E '^(FAIL|ERROR):|^FAILED' "$RUN/arm.log" | sed 's/ (qubesagent[^)]*)//'
(cd "$RUN/patched/qubes-core-agent-linux" && python3 -m unittest -v qubesagent.test_vm_systemd 2>&1 | tail -n 12)
if command -v shellcheck >/dev/null; then
    (cd "$RUN/patched/qubes-core-agent-linux" && shellcheck -e SC1117 -S warning vm-systemd/setup-minimal-vm && echo "shellcheck: clean")
fi

step "qubes-mgmt-salt: yaml-dumper, reactor path, man page mode"
expect_fail "salt checks" python3 "$H/check_mgmt_salt.py" "$RUN/base/qubes-mgmt-salt" "$RUN/base/qubes-mgmt-salt-base-config"
grep -E '^(ok|FAIL)' "$RUN/arm.log"
python3 "$H/check_mgmt_salt.py" "$RUN/patched/qubes-mgmt-salt" "$RUN/patched/qubes-mgmt-salt-base-config"
echo "note: the man page mode is 0644 on both trees; the stray line had no effect"

step "claim not supported by the source (no change made): service value '0' is enabled"
CLIENT="$REPOS_DIR/qubes-core-admin-client/qubesadmin/features.py"
ADMIN="$REPOS_DIR/qubes-core-admin/qubes/ext/services.py"
grep -n "which is considered true" "$CLIENT" || echo "SKIP: qubesadmin features.py not found"
if [ -r "$ADMIN" ]; then
    grep -n 'str(int(bool(value)))' "$ADMIN" | head -n 2
else
    echo "SKIP: qubes-core-admin not found"
fi

printf '\nRESULT: all checks passed\n'
