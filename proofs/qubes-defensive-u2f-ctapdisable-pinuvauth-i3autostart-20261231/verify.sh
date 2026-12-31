#!/bin/bash
# Re-creates the proof for the patch series in patches/ from pristine clones.
#
#   QUBES_REPOS_DIR=/path/with/the/two/repos ./verify.sh
#
# For each repository it applies the series with git am and checks that the
# resulting tree is the one in trees.json. Then, for qubes-app-u2f, it runs
# the tests in three arms:
#   base      the unpatched repository (new tests are not there yet)
#   patched   the whole series
#   reverted  the series with only the fixes taken back out, so the new
#             tests must fail
# and once for every commit of the series, which must pass on its own. For
# qubes-desktop-linux-i3-settings-qubes it runs harnesses/i3_autostart_harness.py
# on the same three arms.
# Needs git, bash and python3, and a python with fido2, pytest-asyncio, pylint
# and mypy (VERIFY_PYTHON; when unset and python3 lacks them, a throwaway
# virtualenv is built with pip).
#
# The qubes-app-u2f tests are always checked for pytest errors and for a
# non-zero number of collected tests, so a broken environment cannot pass.
set -u -o pipefail

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-u2f-i3.XXXXXX)"
PY="${VERIFY_PYTHON:-python3}"
export GIT_AUTHOR_NAME=verify GIT_AUTHOR_EMAIL=verify@localhost
export GIT_COMMITTER_NAME=verify GIT_COMMITTER_EMAIL=verify@localhost
FAILED=0

say() { printf '\n=== %s\n' "$*"; }
# expect_pass LABEL CMD...   the command must succeed
expect_pass() {
    local label=$1; shift
    if "$@"; then echo "OK    $label"; else echo "FAIL  $label (expected to pass)"; FAILED=1; fi
}
# expect_fail LABEL CMD...   the command must fail
expect_fail() {
    local label=$1; shift
    if "$@"; then echo "FAIL  $label (expected to fail)"; FAILED=1; else echo "OK    $label (failed as expected)"; fi
}

# The u2f tests need fido2 and pytest-asyncio, the lint check pylint and mypy.
# Without VERIFY_PYTHON, build a virtualenv when python3 lacks them; with it,
# the interpreter must have them.
if ! "$PY" -c 'import fido2, pytest_asyncio, pylint, mypy' 2>/dev/null; then
    if [ -n "${VERIFY_PYTHON:-}" ]; then
        echo "FAIL  VERIFY_PYTHON=$VERIFY_PYTHON lacks fido2, pytest_asyncio, pylint or mypy"; exit 1
    fi
    python3 -m venv "$RUN/venv" \
        && "$RUN/venv/bin/pip" install -q fido2 pytest pytest-asyncio pylint mypy \
        || { echo "FAIL  cannot build a virtualenv with fido2, pytest-asyncio, pylint and mypy"; exit 1; }
    PY="$RUN/venv/bin/python"
fi

json() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$OUT/trees.json" "$1"; }

# prepare REPO: $RUN/REPO/{base,patched,reverted}
prepare() {
    local repo=$1 base head_tree tree
    base="$(json "d['$repo']['base']")"
    head_tree="$(json "d['$repo']['tree']")"
    mkdir -p "$RUN/$repo"
    git clone -q --no-hardlinks "$REPOS_DIR/$repo" "$RUN/$repo/base" || exit 1
    git -C "$RUN/$repo/base" checkout -q "$base" || exit 1
    cp -a "$RUN/$repo/base" "$RUN/$repo/patched"
    git -C "$RUN/$repo/patched" am -q "$OUT"/patches/"$repo"/*.patch || exit 1
    tree="$(git -C "$RUN/$repo/patched" rev-parse 'HEAD^{tree}')"
    if [ "$tree" = "$head_tree" ]; then
        echo "OK    $repo: series applies to $base, tree $tree matches trees.json"
    else
        echo "FAIL  $repo: tree $tree differs from trees.json $head_tree"; FAILED=1
    fi
    # reverted: patched tree with every non-test file taken back to the base
    cp -a "$RUN/$repo/patched" "$RUN/$repo/reverted"
    git -C "$RUN/$repo/reverted" diff --name-only "$base" HEAD \
        | grep -Ev '(^|/)tests?(\.|/|$)' \
        | xargs git -C "$RUN/$repo/reverted" checkout -q "$base" --
}

say "qubes-app-u2f"
R=qubes-app-u2f
prepare $R
# Runs pytest in directory $1, stops the script if it exits with anything but
# 0 or 1 (errors, usage, interruption), prints "error" in its summary, or
# collects no tests; then prints the failing tests.
failed_tests() {
    local out rc summary
    out="$(cd "$1" && timeout 200 "$PY" -m pytest -q -p no:cacheprovider qubesctap/tests 2>&1)"; rc=$?
    summary="$(grep -E '^=* ?[0-9]+ (passed|failed|error)' <<<"$out" | tail -n 1)"
    if [ "$rc" -gt 1 ] || ! grep -Eq '[0-9]+ (passed|failed)' <<<"$summary" \
            || grep -Eq '[0-9]+ errors?' <<<"$summary"; then
        echo "FAIL  pytest in $1 exited $rc or collected nothing" >&2
        printf '%s\n' "$out" | tail -n 20 >&2
        return 1
    fi
    grep '^FAILED' <<<"$out" | sed 's/ - .*//' | sort
    return 0
}
for arm in base patched reverted; do
    failed_tests "$RUN/$R/$arm" > "$RUN/$R/$arm.failed" || { echo "FAIL  $R $arm: pytest did not run"; FAILED=1; }
    echo "--- $arm: failing tests"; cat "$RUN/$R/$arm.failed"
done
# test_systemd_notify fails when the temporary path is long (see the README)
cat > "$RUN/$R/expected-new-failures" <<'EOF'
FAILED qubesctap/tests/test_hidemu.py::test_handle_ctaphid_cbor_answers_disabled_ctap2[protocols0]
FAILED qubesctap/tests/test_hidemu.py::test_handle_ctaphid_cbor_answers_disabled_ctap2[protocols1]
FAILED qubesctap/tests/test_hidemu.py::test_handle_ctaphid_cbor_answers_non_cbor_request[]
FAILED qubesctap/tests/test_hidemu.py::test_handle_ctaphid_cbor_answers_non_cbor_request[\x00\x01\x00]
FAILED qubesctap/tests/test_hidemu.py::test_handle_ctaphid_cbor_answers_refused_request
FAILED qubesctap/tests/test_mux.py::test_mux_answers_disabled_ctap1_with_apdu_status
FAILED qubesctap/tests/test_mux.py::test_mux_answers_disabled_ctap2_with_one_byte[protocols0]
FAILED qubesctap/tests/test_mux.py::test_mux_answers_disabled_ctap2_with_one_byte[protocols1]
FAILED qubesctap/tests/test_mux.py::test_mux_answers_unparsable_request_with_ctap_error
FAILED qubesctap/tests/test_protocol.py::test_from_bytes_disabled_ctap1_refuses_apdu
FAILED qubesctap/tests/test_protocol.py::test_from_bytes_disabled_ctap2_is_one_byte_error[protocols0]
FAILED qubesctap/tests/test_protocol.py::test_from_bytes_disabled_ctap2_is_one_byte_error[protocols1]
FAILED qubesctap/tests/test_protocol.py::test_from_bytes_empty_request_is_ctap_error
FAILED qubesctap/tests/test_protocol.py::test_from_bytes_refuses_ctap2_when_disabled[True]
FAILED qubesctap/tests/test_protocol.py::test_from_bytes_unparsable_apdu_is_wrong_data
FAILED qubesctap/tests/test_protocol.py::test_from_bytes_unparsable_cbor_is_ctap_error
FAILED qubesctap/tests/test_protocol.py::test_invalid_request_encodes_one_byte_code
FAILED qubesctap/tests/test_protocol.py::test_raise_error_fido2_is_one_byte_ctap_error[]
FAILED qubesctap/tests/test_protocol.py::test_raise_error_fido2_is_one_byte_ctap_error[\x00\x01\x00]
FAILED qubesctap/tests/test_qctap_proxy.py::test_modify_info_changes_the_bytes_sent_to_the_browser
FAILED qubesctap/tests/test_qctap_proxy.py::test_modify_info_keeps_error_answer
FAILED qubesctap/tests/test_qctap_proxy.py::test_modify_info_without_pin_protocols
EOF
sort -o "$RUN/$R/expected-new-failures" "$RUN/$R/expected-new-failures"
for arm in base patched reverted; do
    grep -v test_systemd_notify "$RUN/$R/$arm.failed" > "$RUN/$R/$arm.new"
done
expect_pass "$R base: no failures besides test_systemd_notify" test ! -s "$RUN/$R/base.new"
expect_pass "$R patched: no failures besides test_systemd_notify" test ! -s "$RUN/$R/patched.new"
expect_pass "$R patched: no new failure compared to base" diff "$RUN/$R/base.failed" "$RUN/$R/patched.failed"
expect_pass "$R reverted: exactly the new tests fail" diff "$RUN/$R/expected-new-failures" "$RUN/$R/reverted.new"

# every commit of the series passes on its own
base="$(json "d['$R']['base']")"
tip="$(git -C "$RUN/$R/patched" rev-parse HEAD)"
for sha in $(git -C "$RUN/$R/patched" rev-list --reverse "$base"..HEAD); do
    git -C "$RUN/$R/patched" checkout -q "$sha" || exit 1
    label="$R commit $(git -C "$RUN/$R/patched" log -1 --format='%h %s' "$sha")"
    if failed_tests "$RUN/$R/patched" > "$RUN/$R/commit.failed"; then
        grep -v test_systemd_notify "$RUN/$R/commit.failed" > "$RUN/$R/commit.new"
        expect_pass "$label: tests pass" test ! -s "$RUN/$R/commit.new"
    else
        echo "FAIL  $label: pytest did not run"; FAILED=1
    fi
done
git -C "$RUN/$R/patched" checkout -q "$tip" || exit 1

# lint: the series adds no pylint message and no mypy error
pylint_msgs() { (cd "$1" && "$PY" -m pylint --rcfile=.pylintrc qubesctap 2>&1 | grep -E '^qubesctap/' | sed -E 's/:[0-9]+:[0-9]+:/:/' | sort); }
pylint_msgs "$RUN/$R/base" > "$RUN/$R/pylint.base"
pylint_msgs "$RUN/$R/patched" > "$RUN/$R/pylint.patched"
expect_pass "$R patched: pylint messages are the base's" diff "$RUN/$R/pylint.base" "$RUN/$R/pylint.patched"
expect_pass "$R patched: mypy qubesctap" bash -c "cd '$RUN/$R/patched' && '$PY' -m mypy qubesctap >/dev/null 2>&1"

say "qubes-desktop-linux-i3-settings-qubes"
R=qubes-desktop-linux-i3-settings-qubes
prepare $R
for arm in base patched reverted; do
    d="$RUN/$R/$arm"
    expect_pass "$R $arm: bash -n qubes-i3-xdg-autostart" bash -n "$d/qubes-i3-xdg-autostart"
done
expect_fail "$R base: harness" python3 "$OUT/harnesses/i3_autostart_harness.py" "$RUN/$R/base"
expect_pass "$R patched: harness" python3 "$OUT/harnesses/i3_autostart_harness.py" "$RUN/$R/patched"
expect_fail "$R reverted: harness" python3 "$OUT/harnesses/i3_autostart_harness.py" "$RUN/$R/reverted"
echo "NOTE  $R: nothing was run inside an i3 session"

say "result"
rm -rf "$RUN"
if [ "$FAILED" -eq 0 ]; then echo "ALL CHECKS PASSED"; else echo "SOME CHECKS FAILED"; fi
exit "$FAILED"
