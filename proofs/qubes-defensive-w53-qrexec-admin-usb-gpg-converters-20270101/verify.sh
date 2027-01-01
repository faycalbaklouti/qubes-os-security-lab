#!/usr/bin/env bash
# Rebuilds every patched tree from patches/ on the pinned base commits and
# checks it. Usage (stdout and stderr carry the whole report):
#   REPOS_DIR=<dir holding the clones> bash verify.sh > verification.log 2>&1
# REPOS_DIR needs clones of the seven patched repositories. The update tests
# import qubesadmin unpatched: they use the clone of qubes-core-admin-client
# in REPOS_DIR if there is one, and otherwise small stand-in modules that
# this script writes to its scratch directory. The qubes-core-admin and
# qubes-core-qrexec clones are patched here and are also the dependencies of
# the USB proxy tests.
# Other settings: PYTHON (interpreter with pytest, jinja2, lxml, libvirt, black,
# mypy and pylint; default python3). The tools git, gpg and gpgconf must
# be installed. FFmpeg is optional; the test that decodes a rotated video
# with it is skipped without it.
# The tests replace udevadm, systemctl, qrexec and the update
# qube with stand-ins, and gpg runs in a private home directory, so nothing
# is attached, shut down, sent or installed. Exit status 2 means a setup error;
# such a run says nothing about the patches.
set -u -o pipefail

OUT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
FAILS=0

die() { echo "setup error: $*" >&2; exit 2; }
ok() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; FAILS=$((FAILS + 1)); }

REPOS_DIR="${REPOS_DIR:-}"
[ -n "$REPOS_DIR" ] && [ -d "$REPOS_DIR" ] || die "REPOS_DIR must name a directory holding the clones"
REPOS_DIR=$(cd "$REPOS_DIR" && pwd)
PYTHON="${PYTHON:-python3}"
command -v "$PYTHON" > /dev/null || die "missing tool: $PYTHON"
PYTHON=$(command -v "$PYTHON")
for tool in git gpg gpgconf; do
    command -v "$tool" > /dev/null || die "missing tool: $tool"
done
for module in pytest jinja2 lxml libvirt black mypy pylint; do
    "$PYTHON" -c "import $module" 2> /dev/null || die "$PYTHON cannot import $module"
done

SCR=$(mktemp -d) || die "mktemp failed"
trap 'rm -rf "$SCR"' EXIT
export HOME="$SCR/home" TMPDIR="$SCR/tmp"
mkdir -p "$HOME" "$TMPDIR"
export PYTHONDONTWRITEBYTECODE=1 LC_ALL=C.UTF-8

AUTHOR_NAME=faycalbaklouti
AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$AUTHOR_NAME GIT_COMMITTER_EMAIL=$AUTHOR_EMAIL
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null

REPOS=(qubes-app-linux-input-proxy qubes-app-linux-usb-proxy qubes-core-qrexec
       qubes-core-admin qubes-core-admin-linux qubes-app-linux-pdf-converter
       qubes-app-linux-split-gpg2)

tjson() { # repo field
    "$PYTHON" - "$OUT/trees.json" "$1" "$2" <<'PY' || die "cannot read trees.json"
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

echo "git: $(git --version)"
echo "python: $("$PYTHON" --version 2>&1)"
echo "pytest: $("$PYTHON" -m pytest --version 2>&1 | head -n 1)"
echo "gpg: $(gpg --version | head -n 1)"
echo "ffmpeg: $(command -v ffmpeg > /dev/null && ffmpeg -version | head -n 1 || echo not installed)"

# 1. Rebuild each tree from its patch series and compare with trees.json.
for r in "${REPOS[@]}"; do
    base=$(tjson "$r" base)
    [ -d "$REPOS_DIR/$r/.git" ] || die "missing clone: $r"
    git -C "$REPOS_DIR/$r" cat-file -e "$base^{commit}" 2> /dev/null \
        || die "$r: base commit $base is not in the clone"
    git clone -q --no-checkout --shared "$REPOS_DIR/$r" "$SCR/$r" || die "clone $r"
    git -C "$SCR/$r" checkout -q --detach "$base" || die "checkout $r"
    if ! git -C "$SCR/$r" am -q --committer-date-is-author-date \
            "$OUT/patches/$r"/*.patch > "$SCR/am.out" 2>&1; then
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
    want=$(tjson "$r" patches_sha256)
    have=$(cd "$OUT/patches/$r" && sha256sum -- *.patch | sha256sum | cut -d' ' -f1)
    if [ "$want" = "$have" ]; then
        ok "$r: patch files match their recorded checksum"
    else
        fail "$r: patch files differ from the checksum in trees.json"
    fi
    rm -rf "$SCR/fp"
    git -C "$SCR/$r" format-patch -q --no-signature --zero-commit -o "$SCR/fp" "$base..HEAD"
    if diff -r "$SCR/fp" "$OUT/patches/$r" > /dev/null; then
        ok "$r: patch files equal format-patch of the rebuilt commits"
    else
        fail "$r: patch files differ from format-patch of the rebuilt commits"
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

# Dependencies of the tests: the patched admin daemon and qrexec, and the
# unpatched admin client. The entry points of qubesd are read from an
# egg-info directory outside the clones.
CORE_ADMIN=$SCR/qubes-core-admin
QREXEC=$SCR/qubes-core-qrexec
CAC=$REPOS_DIR/qubes-core-admin-client
if [ -d "$CAC/.git" ]; then
    echo "qubesadmin: clone of qubes-core-admin-client at $(git -C "$CAC" rev-parse HEAD)"
else
    CAC=$SCR/qubesadmin-shim
    mkdir -p "$CAC/qubesadmin/events"
    cat > "$CAC/qubesadmin/__init__.py" <<'PY'
class Qubes:
    pass


from qubesadmin import app, events, exc, utils, vm  # noqa: E402,F401
PY
    cat > "$CAC/qubesadmin/exc.py" <<'PY'
class QubesException(Exception):
    pass


class QubesVMError(QubesException):
    pass


class QubesDaemonCommunicationError(QubesException):
    pass


class QubesDaemonAccessError(QubesDaemonCommunicationError):
    pass
PY
    cat > "$CAC/qubesadmin/app.py" <<'PY'
class QubesBase:
    pass
PY
    cat > "$CAC/qubesadmin/vm.py" <<'PY'
class QubesVM:
    pass
PY
    cat > "$CAC/qubesadmin/utils.py" <<'PY'
import re

from qubesadmin import exc


def encode_for_vmexec(args):
    def encode(part):
        if part.group(0) == b"-":
            return b"--"
        return "-{:02X}".format(ord(part.group(0))).encode("ascii")

    parts = [re.sub(rb"[^a-zA-Z0-9_.]", encode, a.encode("utf-8")) for a in args]
    return b"+".join(parts).decode("ascii")


async def generic_action(domains, action, **kwargs):
    failed = []
    for qube in domains:
        try:
            getattr(qube, action)(**kwargs)
        except exc.QubesException:
            failed.append(qube)
    return failed


async def shutdown(domains, **kwargs):
    return await generic_action(domains, "shutdown", **kwargs)


async def start(domains, **kwargs):
    return await generic_action(domains, "start", **kwargs)
PY
    cat > "$CAC/qubesadmin/events/__init__.py" <<'PY'
PY
    cat > "$CAC/qubesadmin/events/utils.py" <<'PY'
async def wait_for_domain_shutdown(vms):
    return None
PY
    echo "qubesadmin: qubes-core-admin-client is not in REPOS_DIR, using stand-in modules"
fi
EP=$SCR/entry-points
mkdir -p "$EP"
(cd "$CORE_ADMIN" && "$PYTHON" setup.py -q egg_info --egg-base "$EP" > "$SCR/egg.out" 2>&1) \
    || { cat "$SCR/egg.out"; die "cannot read the entry points of qubes-core-admin"; }

# run_test repo dir spec ; output goes to $SCR/run.out. The exit status is the
# test runner's: 0 pass, 1 test failure, anything else a setup problem. A
# unittest run that selects no test is a setup problem as well.
run_test() {
    local repo=$1 dir=$2 spec=$3 rc
    case "$repo" in
    qubes-app-linux-input-proxy | qubes-app-linux-pdf-converter | qubes-app-linux-split-gpg2)
        # shellcheck disable=SC2086
        (cd "$dir" && "$PYTHON" -m unittest $spec) ;;
    qubes-app-linux-usb-proxy)
        # shellcheck disable=SC2086
        (cd "$dir" && PYTHONPATH=$CORE_ADMIN:$QREXEC:$EP "$PYTHON" -m unittest $spec) ;;
    qubes-core-admin)
        # shellcheck disable=SC2086
        (cd "$dir" && PYTHONPATH=$dir:$QREXEC:$EP "$PYTHON" -m unittest $spec) ;;
    qubes-core-qrexec)
        # shellcheck disable=SC2086
        (cd "$dir" && PYTHONPATH=$dir "$PYTHON" -m pytest -q -rfE -p no:cacheprovider $spec) ;;
    qubes-core-admin-linux)
        # shellcheck disable=SC2086
        (cd "$dir" && PYTHONPATH=$dir:$CAC "$PYTHON" -m pytest -q -rfE -p no:cacheprovider $spec) ;;
    esac > "$SCR/run.out" 2>&1
    rc=$?
    if [ "$rc" -eq 0 ] && grep -q '^Ran 0 tests' "$SCR/run.out"; then
        return 2
    fi
    return "$rc"
}

# 3. Three arms for every fix: red without it, green with it, red when reverted.
# repo|fix subject|test files copied onto the base for the red arm|test selection|text the red output must contain
CASES=(
"qubes-app-linux-input-proxy|Skip LIBINPUT_IGNORE_DEVICE devices in qubes-input-trigger|qubesinputproxy/test_trigger.py|qubesinputproxy.test_trigger|AssertionError"
"qubes-app-linux-usb-proxy|core3ext: reject colons in the USB vendor and product ID|qubesusbproxy/tests.py|-k test_103_device_id_escaped_colon qubesusbproxy.tests|1a:0a:badd"
"qubes-core-qrexec|policy: split replaced files into lines like the disk parser|qrexec/tests/policy/admin.py|qrexec/tests/policy/admin.py::test_api_replace_validate_bare_carriage_return|DID NOT RAISE"
"qubes-core-admin|ext/admin: apply the caller checks to a RemoteVM|qubes/tests/api_admin.py|-k test_305_remotevm_caller_is_restricted qubes.tests.api_admin|PermissionDenied not raised"
"qubes-core-admin-linux|vmupdate: report a failed copy of the agent archive|vmupdate/tests/test_qube_connection.py|vmupdate/tests/test_qube_connection.py::test_copy_file_from_dom0_reports_a_failing_write|CalledProcessError"
"qubes-app-linux-pdf-converter|server: use the turned size of a rotated video|qubespdfconverter/tests/test_password.py|-k swaps_size_of_rotated_video -k decodes_rotated_video qubespdfconverter.tests.test_password|Tuples differ"
"qubes-app-linux-pdf-converter|server: use the real frame rate when the average has no step|qubespdfconverter/tests/test_password.py|-k bad_average_frame_rate qubespdfconverter.tests.test_password|invalid video metadata"
"qubes-app-linux-split-gpg2|Refuse to sign with an expired or revoked key|splitgpg2/test_server.py|-k test_016_sign_with_expired_key -k test_017_sign_with_expired_subkey -k test_018_validity_from_key_listing splitgpg2.test_server|sig-val"
)

for c in "${CASES[@]}"; do
    IFS='|' read -r repo subject tfiles tspec texpect <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    fix=$(git -C "$d" log --format='%H%x09%s' "$base..HEAD" \
        | awk -F'\t' -v s="$subject" '$2 == s { print $1 }' | sed -n '1p')
    if [ -z "$fix" ]; then fail "$repo: no commit titled '$subject'"; continue; fi
    head=$(git -C "$d" rev-parse HEAD)

    run_test "$repo" "$d" "$tspec"
    rc=$?
    if [ "$rc" -eq 0 ]; then
        ok "$repo: '$subject': test passes with the fix"
    elif [ "$rc" -eq 1 ]; then
        tail -n 20 "$SCR/run.out"; fail "$repo: '$subject': test fails with the fix"
    else
        tail -n 20 "$SCR/run.out"; die "$repo: '$subject': test runner exit code $rc with the fix"
    fi

    wt=$SCR/wt-a
    git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
    # shellcheck disable=SC2086
    git -C "$wt" checkout -q "$head" -- $tfiles || die "cannot copy tests for $repo"
    run_test "$repo" "$wt" "$tspec"
    rc=$?
    if [ "$rc" -eq 0 ]; then
        fail "$repo: '$subject': test passes on the base"
    elif [ "$rc" -eq 1 ]; then
        if grep -qF -- "$texpect" "$SCR/run.out"; then
            ok "$repo: '$subject': test fails on the base ($texpect)"
        else
            tail -n 20 "$SCR/run.out"; fail "$repo: '$subject': test fails on the base for another reason"
        fi
    else
        tail -n 20 "$SCR/run.out"; die "$repo: '$subject': test runner exit code $rc on the base"
    fi
    git -C "$d" worktree remove --force "$wt"

    wt=$SCR/wt-c
    git -C "$d" worktree add -q --detach "$wt" "$head" || die "worktree for $repo"
    if ! git -C "$wt" revert --no-commit "$fix" > /dev/null 2>&1; then
        fail "$repo: '$subject': cannot revert the fix"
    else
        run_test "$repo" "$wt" "$tspec"
        rc=$?
        if [ "$rc" -eq 0 ]; then
            fail "$repo: '$subject': test passes with the fix reverted"
        elif [ "$rc" -eq 1 ]; then
            if grep -qF -- "$texpect" "$SCR/run.out"; then
                ok "$repo: '$subject': test fails with the fix reverted ($texpect)"
            else
                tail -n 20 "$SCR/run.out"
                fail "$repo: '$subject': test fails with the fix reverted for another reason"
            fi
        else
            tail -n 20 "$SCR/run.out"
            die "$repo: '$subject': test runner exit code $rc with the fix reverted"
        fi
    fi
    git -C "$d" worktree remove --force "$wt"
done

# The split-gpg2 fix must also forget the selected key on RESET: without the
# one line that does it, the test for it fails.
d=$SCR/qubes-app-linux-split-gpg2
wt=$SCR/wt-r
git -C "$d" worktree add -q --detach "$wt" HEAD || die "worktree for split-gpg2"
sed -i '/^        self.selected_key = None$/{N;/RESET/s/^[^\n]*\n//}' "$wt/splitgpg2/__init__.py"
if [ "$(git -C "$wt" diff --numstat | awk '{ print $1 "/" $2 }')" != "0/1" ]; then
    die "cannot remove the selected_key reset from command_RESET"
fi
run_test qubes-app-linux-split-gpg2 "$wt" "-k test_019_reset_forgets_expired_key splitgpg2.test_server"
rc=$?
if [ "$rc" -eq 1 ] && grep -qF -- "ERR 67109888" "$SCR/run.out"; then
    ok "qubes-app-linux-split-gpg2: RESET test fails when RESET keeps the selected key (ERR 67109888)"
else
    tail -n 20 "$SCR/run.out"; fail "qubes-app-linux-split-gpg2: RESET test rc=$rc when RESET keeps the selected key"
fi
git -C "$d" worktree remove --force "$wt"

# 4. Normal use: these tests pass on the base and on the patched tree.
# repo|test files copied onto the base|test selection
KEEP=(
"qubes-app-linux-input-proxy|qubesinputproxy/test_trigger.py|-k test_000_mouse_is_proxied -k test_012_libinput_not_ignored_is_proxied qubesinputproxy.test_trigger"
"qubes-app-linux-usb-proxy|qubesusbproxy/tests.py|-k test_104_device_id_serial_keeps_colon -k test_101_device_id_plus_everywhere qubesusbproxy.tests"
"qubes-core-qrexec|qrexec/tests/policy/admin.py|qrexec/tests/policy/admin.py::test_api_replace_bare_carriage_return_in_comment qrexec/tests/policy/admin.py::test_api_replace_validate"
"qubes-core-admin|qubes/tests/api_admin.py|-k test_303_feature_prohibited -k test_304_property_prohibited qubes.tests.api_admin"
"qubes-core-admin-linux|vmupdate/tests/test_qube_connection.py|vmupdate/tests/test_qube_connection.py::test_wait_for_shutdown_when_vm_started_by_update"
"qubes-app-linux-pdf-converter|qubespdfconverter/tests/test_password.py|-k test_video_renderer_prefers_average_frame_rate -k test_video_renderer_converts_with_ffmpeg qubespdfconverter.tests.test_password"
"qubes-app-linux-split-gpg2|splitgpg2/test_server.py|-k test_015_sign_with_valid_key -k test_004_sign -k test_005_decrypt splitgpg2.test_server"
)

for c in "${KEEP[@]}"; do
    IFS='|' read -r repo tfiles tspec <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    head=$(git -C "$d" rev-parse HEAD)
    for arm in base patched; do
        if [ "$arm" = base ]; then
            wt=$SCR/wt-k
            git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
            # shellcheck disable=SC2086
            git -C "$wt" checkout -q "$head" -- $tfiles || die "cannot copy tests for $repo"
        else
            wt=$d
        fi
        run_test "$repo" "$wt" "$tspec"
        rc=$?
        if [ "$rc" -eq 0 ]; then
            ok "$repo: normal use passes on the $arm tree ($(grep -Eo '(Ran [0-9]+ tests?|[0-9]+ passed)' "$SCR/run.out" | tail -n 1))"
        elif [ "$rc" -eq 1 ]; then
            tail -n 20 "$SCR/run.out"; fail "$repo: normal use fails on the $arm tree"
        else
            tail -n 20 "$SCR/run.out"; die "$repo: test runner exit code $rc on the $arm tree"
        fi
        [ "$arm" = base ] && git -C "$d" worktree remove --force "$wt"
    done
done

# 5. The touched suites: no test fails on the patched tree that passes on the
# base. Some suites have failures that depend on this machine, for example
# the Qube Manager API tests without libqubes-pure, so the base is the
# reference. The split-gpg2 run leaves out the tests that generate keys, which
# take several seconds each and can time out on a loaded machine.
# repo|test selection
SUITES=(
"qubes-app-linux-usb-proxy|qubesusbproxy.tests.TC_30_USBProxy_core3"
"qubes-core-qrexec|qrexec/tests/policy/admin.py qrexec/tests/policy/parser.py"
"qubes-core-admin|qubes.tests.api_admin qubes.tests.ext_admin"
"qubes-core-admin-linux|vmupdate/tests"
"qubes-app-linux-pdf-converter|qubespdfconverter.tests.test_password qubespdfconverter.tests.test_file_client qubespdfconverter.tests.test_client"
"qubes-app-linux-split-gpg2|-k test_000 -k test_002 -k test_004 -k test_005 -k test_006 -k test_007 -k test_008 -k test_014 -k test_015 -k test_016 -k test_017 -k test_018 -k test_019 splitgpg2.test_server"
)
failing_tests() { grep -E '^(FAIL|ERROR|FAILED)[: ]' "$SCR/run.out" | sed -E 's/ - .*//' | sort -u; }
for c in "${SUITES[@]}"; do
    IFS='|' read -r repo tspec <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    run_test "$repo" "$d" "$tspec"
    rc=$?
    [ "$rc" -le 1 ] || { tail -n 20 "$SCR/run.out"; die "$repo: test runner exit code $rc on the patched tree"; }
    failing_tests > "$SCR/fail-patched.txt"
    summary=$(grep -Eo '(Ran [0-9]+ tests?|[0-9]+ passed)' "$SCR/run.out" | tail -n 1)
    wt=$SCR/wt-s
    git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
    run_test "$repo" "$wt" "$tspec"
    rc=$?
    [ "$rc" -le 1 ] || { tail -n 20 "$SCR/run.out"; die "$repo: test runner exit code $rc on the base tree"; }
    failing_tests > "$SCR/fail-base.txt"
    git -C "$d" worktree remove --force "$wt"
    new=$(comm -13 "$SCR/fail-base.txt" "$SCR/fail-patched.txt")
    if [ -z "$new" ]; then
        ok "$repo: no new failing test on the patched tree ($summary, $(wc -l < "$SCR/fail-base.txt") failures on the base as well)"
    else
        echo "$new"; fail "$repo: tests fail on the patched tree that pass on the base"
    fi
done

# 6. Lint and syntax of the changed files.
for r in qubes-core-qrexec qubes-core-admin qubes-core-admin-linux; do
    d=$SCR/$r
    base=$(tjson "$r" base)
    files=$(git -C "$d" diff --name-only --diff-filter=AM "$base" HEAD | grep '\.py$')
    # shellcheck disable=SC2086
    (cd "$d" && "$PYTHON" -m black -l80 --check $files) > "$SCR/run.out" 2>&1
    rc=$?
    if [ "$rc" -eq 0 ]; then ok "$r: black -l80 leaves the changed files as they are"; else cat "$SCR/run.out"; fail "$r: black -l80 rc=$rc"; fi
done
d=$SCR/qubes-app-linux-split-gpg2
(cd "$d" && "$PYTHON" -m mypy --strict splitgpg2) > "$SCR/run.out" 2>&1
rc=$?
if [ "$rc" -eq 0 ]; then ok "qubes-app-linux-split-gpg2: mypy --strict rc=0"; else cat "$SCR/run.out"; fail "qubes-app-linux-split-gpg2: mypy --strict rc=$rc"; fi
(cd "$d" && "$PYTHON" -m pylint splitgpg2) > "$SCR/run.out" 2>&1
rc=$?
if [ "$rc" -eq 0 ]; then ok "qubes-app-linux-split-gpg2: pylint rc=0"; else cat "$SCR/run.out"; fail "qubes-app-linux-split-gpg2: pylint rc=$rc"; fi
for pair in qubes-app-linux-input-proxy:qubes-rpc/qubes-input-trigger; do
    "$PYTHON" -c 'import sys; compile(open(sys.argv[1]).read(), sys.argv[1], "exec")' \
        "$SCR/${pair%%:*}/${pair#*:}"
    rc=$?
    if [ "$rc" -eq 0 ]; then ok "${pair%%:*}: ${pair#*:} compiles"; else fail "${pair%%:*}: ${pair#*:} does not compile"; fi
done
"$PYTHON" -m py_compile "$SCR/qubes-app-linux-pdf-converter/qubespdfconverter/server.py" \
    "$SCR/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py"
rc=$?
if [ "$rc" -eq 0 ]; then ok "changed Python files compile"; else fail "changed Python files do not compile"; fi

if [ "$FAILS" -ne 0 ]; then
    echo "$FAILS CHECKS FAILED"
    exit 1
fi
echo "ALL CHECKS PASSED"
