#!/usr/bin/env bash
# Checks the patches in this directory.
#
# For each fix, the new test runs against the original code (it must fail) and
# against the patched code (it must pass). Sources come from GitHub unless
# REPOS points to a directory with local clones named like the repositories.
#
# Needs: git, python3 with pytest, podman, network access for the first run.
# OCAML_BASE_IMAGE is an image with OCaml 5.x, opam and dune, for example the
# one built from the Dockerfile of qubes-mirage-firewall.
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
OCAML_BASE_IMAGE="${OCAML_BASE_IMAGE:-localhost/mv2-fw-builder:latest}"
export OCAML_IMAGE="${OCAML_IMAGE:-localhost/qubes-defensive-ocaml-test}"
export GIT_CONFIG_GLOBAL=/dev/null
failed=0

BASE_NAT=d73729355c327d4f43ddf75eed005344a4182c75
BASE_MIRAGE_FW=6188bf46460ba53c27d2571d3a302d14c73def83
BASE_ADMIN=8e45f31d198d5e70a991e77ab38395ea60424ada
BASE_AGENT=b7b82087aaf33042bae818978a7606c12079c11d
BASE_GUI=da90c4ff73e9db5f6a25971af29737cce039d149
BASE_QREXEC=e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770

log() { printf '%s\n' "$*"; }

# usage: tree NAME URL BASE_SHA LABEL [PATCH...]  -> $WORK/NAME-LABEL
tree() {
    local name=$1 url=$2 sha=$3 label=$4 src
    shift 4
    src="$url"
    if [ -n "${REPOS:-}" ] && [ -d "$REPOS/$name/.git" ]; then
        src="$REPOS/$name"
    fi
    if [ ! -d "$WORK/$name" ]; then
        git clone -q --no-checkout "$src" "$WORK/$name" || return 1
    fi
    git -C "$WORK/$name" worktree add -q --detach "$WORK/$name-$label" "$sha" || return 1
    if [ $# -gt 0 ]; then
        git -C "$WORK/$name-$label" -c user.name=verify -c user.email=verify@example.invalid \
            am -q "$@" || return 1
    fi
}

# usage: expect fail|pass DESCRIPTION COMMAND...
expect() {
    local want=$1 what=$2 rc
    shift 2
    log "\$ $what"
    "$@" 2>&1 | sed -e "s|$WORK|<work>|g" -e "s|$DIR|<dir>|g" | tail -n "${TAIL:-12}"
    rc=${PIPESTATUS[0]}
    if [ "$want" = fail ] && [ "$rc" -ne 0 ]; then
        log "-> failed as expected (exit $rc)"
    elif [ "$want" = pass ] && [ "$rc" -eq 0 ]; then
        log "-> passed"
    else
        log "-> UNEXPECTED: wanted $want, exit $rc"
        failed=1
    fi
    log
}

# usage: check_tree TREE_DIR KEY  (the tree after the patches is the one in trees.json)
check_tree() {
    local got want
    got="$(git -C "$1" rev-parse 'HEAD^{tree}')"
    want="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]]["commits"][-1]["tree"])' "$DIR/trees.json" "$2")"
    if [ "$got" = "$want" ]; then
        log "tree after the patches matches trees.json: $got"
    else
        log "UNEXPECTED: tree $got, trees.json has $want"
        failed=1
    fi
}

# ---------------------------------------------------------------- OCaml image
build_image() {
    if podman image exists "$OCAML_IMAGE"; then
        return 0
    fi
    local ctx
    ctx="$(mktemp -d)"
    cat > "$ctx/Containerfile" <<EOF
FROM $OCAML_BASE_IMAGE
RUN opam install -y mirage-nat.3.1.0 pf-qubes.0.1.2 mirage-crypto-rng-lwt arp ethernet lwt randomconv alcotest
EOF
    podman build -q -t "$OCAML_IMAGE" "$ctx" > /dev/null
    rm -rf "$ctx"
}

nat_tests() {
    podman run --rm -v "$1:/src:ro" "$OCAML_IMAGE" bash -lc '
        eval "$(opam env)" 2>/dev/null
        B=$(mktemp -d); cp -r /src/. "$B"; cd "$B"
        dune build 2>&1 || exit 1
        dune test > "$B/test.log" 2>&1
        rc=$?
        grep -E "FAIL|remove_connections|Test Successful|tests? run|failure" "$B/test.log"
        exit $rc'
}

py_stub() {
    mkdir -p "$WORK/stub"
    printf 'class QubesDB:\n    pass\n\n\nclass Error(Exception):\n    pass\n' > "$WORK/stub/qubesdb.py"
}

admin_tests() {
    (cd "$1" && PYTHONPATH="test-packages:$WORK/qubes-core-qrexec-src" python3 -c "
import sys, qubes.app, pytest
sys.exit(pytest.main(['-q', '-p', 'no:cacheprovider'] + sys.argv[1:]))" "${@:2}")
}

agent_tests() {
    (cd "$1" && PYTHONPATH="$WORK/stub" python3 -m unittest qubesagent.test_firewall 2>&1 \
        | grep -E '^(FAIL|ERROR):|^Ran |^OK|^FAILED|RuleParseError: ')
}

# ------------------------------------------------------------------ item 1a/1c
log "===== 1a mirage-nat: remove_connections also removes the reply entries ====="
build_image
tree mirage-nat https://github.com/mirage/mirage-nat.git $BASE_NAT nat-test "$DIR/01c-mirage-nat-remove-reply-entries-test.patch"
tree mirage-nat https://github.com/mirage/mirage-nat.git $BASE_NAT nat-fix "$DIR/01a-mirage-nat-remove-reply-entries.patch" "$DIR/01c-mirage-nat-remove-reply-entries-test.patch"
check_tree "$WORK/mirage-nat-nat-fix" 01
expect fail "new tests on the original code (mirage-nat $BASE_NAT)" nat_tests "$WORK/mirage-nat-nat-test"
expect pass "new tests on the patched code" nat_tests "$WORK/mirage-nat-nat-fix"

# ------------------------------------------------------------------------ 1b
log "===== 1b qubes-mirage-firewall: rule numbers with gaps ====="
tree qubes-mirage-firewall https://github.com/mirage/qubes-mirage-firewall.git $BASE_MIRAGE_FW mf-base
tree qubes-mirage-firewall https://github.com/mirage/qubes-mirage-firewall.git $BASE_MIRAGE_FW mf-fix "$DIR/01b-qubes-mirage-firewall-rule-gap.patch"
check_tree "$WORK/qubes-mirage-firewall-mf-fix" 01b
TAIL=14 expect fail "test_dao_rule_gap.ml on the original dao.ml" "$DIR/run_test_dao_rule_gap.sh" "$WORK/qubes-mirage-firewall-mf-base"
TAIL=14 expect pass "test_dao_rule_gap.ml on the patched dao.ml" "$DIR/run_test_dao_rule_gap.sh" "$WORK/qubes-mirage-firewall-mf-fix"

# --------------------------------------------------------------------------- 2
log "===== 2 qubes-core-admin: /connected-ips has the real address ====="
git clone -q https://github.com/QubesOS/qubes-core-qrexec.git "$WORK/qubes-core-qrexec-src" \
    && git -C "$WORK/qubes-core-qrexec-src" checkout -q $BASE_QREXEC
tree qubes-core-admin https://github.com/QubesOS/qubes-core-admin.git $BASE_ADMIN ca-test "$DIR/02b-qubes-core-admin-antispoof-real-ip-test.patch"
tree qubes-core-admin https://github.com/QubesOS/qubes-core-admin.git $BASE_ADMIN ca-fix "$DIR/02a-qubes-core-admin-antispoof-real-ip-fix.patch" "$DIR/02b-qubes-core-admin-antispoof-real-ip-test.patch"
for t in ca-test ca-fix; do
    (cd "$WORK/qubes-core-admin-$t" && PYTHONPATH="$WORK/qubes-core-qrexec-src" python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1)
done
check_tree "$WORK/qubes-core-admin-ca-fix" 02
expect fail "new test on the original code (qubes-core-admin $BASE_ADMIN)" admin_tests "$WORK/qubes-core-admin-ca-test" qubes/tests/vm/mix/net.py
expect pass "new test on the patched code" admin_tests "$WORK/qubes-core-admin-ca-fix" qubes/tests/vm/mix/net.py
expect pass "wider regression run on the patched code" admin_tests "$WORK/qubes-core-admin-ca-fix" qubes/tests/vm/qubesvm.py qubes/tests/firewall.py qubes/tests/vm/mix

# --------------------------------------------------------------------------- 3
log "===== 3 qubes-core-agent-linux: names with only A or only AAAA records ====="
py_stub
tree qubes-core-agent-linux https://github.com/QubesOS/qubes-core-agent-linux.git $BASE_AGENT ag-test "$DIR/03b-qubes-core-agent-linux-dualstack-dns-test.patch"
tree qubes-core-agent-linux https://github.com/QubesOS/qubes-core-agent-linux.git $BASE_AGENT ag-fix "$DIR/03a-qubes-core-agent-linux-dualstack-dns-fix.patch" "$DIR/03b-qubes-core-agent-linux-dualstack-dns-test.patch"
check_tree "$WORK/qubes-core-agent-linux-ag-fix" 03
expect fail "qubesagent.test_firewall with the new tests on the original code (qubes-core-agent-linux $BASE_AGENT)" agent_tests "$WORK/qubes-core-agent-linux-ag-test"
expect pass "qubesagent.test_firewall on the patched code" agent_tests "$WORK/qubes-core-agent-linux-ag-fix"

# --------------------------------------------------------------------------- 4
log "===== 4 qubes-gui-agent-linux: icon-sender ====="
tree qubes-gui-agent-linux https://github.com/QubesOS/qubes-gui-agent-linux.git $BASE_GUI gui-base
tree qubes-gui-agent-linux https://github.com/QubesOS/qubes-gui-agent-linux.git $BASE_GUI gui-fix \
    "$DIR/04a-qubes-gui-agent-linux-icon-sender-truncated-icon.patch" "$DIR/04b-qubes-gui-agent-linux-icon-sender-mask-stride.patch"
check_tree "$WORK/qubes-gui-agent-linux-gui-fix" 04
TAIL=30 expect fail "test_icon_sender.py on the original icon-sender (qubes-gui-agent-linux $BASE_GUI)" python3 "$DIR/test_icon_sender.py" "$WORK/qubes-gui-agent-linux-gui-base/window-icon-updater/icon-sender"
TAIL=30 expect pass "test_icon_sender.py on the patched icon-sender" python3 "$DIR/test_icon_sender.py" "$WORK/qubes-gui-agent-linux-gui-fix/window-icon-updater/icon-sender"

if [ "$failed" -eq 0 ]; then
    log "ALL CHECKS BEHAVED AS EXPECTED"
else
    log "SOME CHECKS DID NOT BEHAVE AS EXPECTED"
fi
exit "$failed"
