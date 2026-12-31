#!/bin/bash
# Checks every claim of this bundle against the base commits.
#
# For the four repositories with patches (qubes-app-linux-split-gpg2,
# qubes-app-linux-split-gpg, qubes-fwupd, qubes-app-split-browser) the script
#   1. applies the patches with "git am" to a clone of the base commit and
#      compares every resulting tree with trees.json,
#   2. checks the author of every patch and that none has a Co-authored-by
#      trailer,
#   3. for every fix, runs its tests or harness on the tree before the fix
#      (exactly the expected cases must fail) and after it (all must pass),
#   4. runs the linters that exist for the changed files.
# It then checks the base commits of the three repositories without a patch
# and runs the scripts in harnesses/evidence/ that need no network, which show
# what the findings without a patch depend on.
#
# The checkouts under QUBES_REPOS_DIR and the fwupd tarball are only read. The
# script works in a temporary directory that it removes when it ends.
#
# QUBES_REPOS_DIR  directory with checkouts of the repositories at or after
#                  their base commits (default: the work/ directory next to
#                  this one)
# FWUPD_TARBALL    fwupd-2.0.16.tar.xz (default: the copy next to this
#                  directory in work/dl, else downloaded from github.com)
#
# Needs: git, python3, patch, tar, sha256sum, bash. Optional (a check is
# skipped, and says so, without them): shellcheck, pylint, mypy, gpg, keyboxd,
# ffmpeg.
#
# Exit status: 0 if every check gives the expected result, and then the last
# line of the output is "ALL CHECKS PASSED".

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:-$OUT/../work}"
RUN="$(mktemp -d /tmp/verify-bundle.XXXXXX)" || exit 1
mkdir "$RUN/tmp" "$RUN/home"
# gpg homes of the tests and everything git writes stay inside $RUN
export TMPDIR="$RUN/tmp" HOME="$RUN/home" LC_ALL=C PYTHONDONTWRITEBYTECODE=1

cleanup() {
    local pid
    # gpg-agent and keyboxd processes that the tests started with a home inside $RUN
    for pid in $(ps -eo pid=,args= | awk -v run="$RUN" 'index($0, "--homedir " run) && ($2 ~ /gpg-agent$/ || $2 ~ /keyboxd$/) { print $1 }'); do
        kill "$pid" 2> /dev/null
    done
    rm -rf "$RUN"
}
trap cleanup EXIT

AUTHOR='faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>'
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
FWUPD_VERSION=2.0.16
FWUPD_SHA256=79cce6b61d9ea531de0ef3b13e7f2682c699901b11f410b2ed91192618e1620e
FAILURES=0

section() { printf '\n######## %s\n' "$*"; }
ok() { echo "ok: $*"; }
fail() { echo "FAIL: $*"; FAILURES=$((FAILURES + 1)); }
skip() { echo "SKIP: $*"; }
json() { python3 -c "import json; d=json.load(open('$OUT/trees.json')); $1"; }

for tool in git python3 patch tar sha256sum bash; do
    command -v "$tool" > /dev/null || { echo "missing tool: $tool"; exit 2; }
done

# clone_at NAME DIR N: clone of the base commit of NAME with its first N patches applied
clone_at() {
    local name="$1" dir="$2" count="$3" base patch i=0
    base="$(json "print(d['$name']['base_commit'])")"
    git clone -q --shared --no-checkout "$REPOS_DIR/$name" "$RUN/$dir" || { fail "cannot clone $name"; return 1; }
    git -C "$RUN/$dir" checkout -q --detach "$base" || { fail "$name has no commit $base"; return 1; }
    for patch in $(json "
for c in d['$name']['commits']: print(c['patch'])"); do
        [[ "$i" -lt "$count" ]] || break
        git -C "$RUN/$dir" "${GIT_ID[@]}" am -q --whitespace=nowarn "$OUT/$patch" ||
            { fail "cannot apply $patch"; return 1; }
        i=$((i + 1))
    done
}

# check_trees NAME DIR: every tree after a patch is the one in trees.json
check_trees() {
    local name="$1" dir="$2" want got n count
    count="$(json "print(len(d['$name']['commits']))")"
    for ((n = 1; n <= count; n++)); do
        want="$(json "print(d['$name']['commits'][$n - 1]['tree'])")"
        got="$(git -C "$RUN/$dir" rev-parse "HEAD~$((count - n))^{tree}")"
        if [[ "$want" == "$got" ]]; then
            ok "$name: tree after patch $n is $got"
        else
            fail "$name: tree after patch $n is $got, trees.json has $want"
        fi
    done
    want="$(json "print(d['$name']['head_tree'])")"
    got="$(git -C "$RUN/$dir" rev-parse 'HEAD^{tree}')"
    if [[ "$want" == "$got" ]]; then ok "$name: head tree $got"; else fail "$name: head tree $got, trees.json has $want"; fi
}

# check_authors NAME: author of every patch, and no Co-authored-by anywhere
check_authors() {
    local name="$1" patch bad=0
    for patch in $(json "
for c in d['$name']['commits']: print(c['patch'])"); do
        [[ "$(sed -n 's/^From: //p' "$OUT/$patch" | head -n 1)" == "$AUTHOR" ]] || { fail "author of $patch"; bad=1; }
        if grep -qi 'co-authored-by:' "$OUT/$patch"; then fail "Co-authored-by in $patch"; bad=1; fi
    done
    [[ "$bad" -eq 0 ]] && ok "$name: every patch is by $AUTHOR and has no Co-authored-by trailer"
}

# failing_tests FILE: sorted names of the unittest tests that failed
failing_tests() { sed -n -E 's/^(ERROR|FAIL): ([A-Za-z0-9_]+) .*/\2/p' "$1" | sort -u | tr '\n' ' '; }

# expect_unittest LABEL fail|pass DIR EXPECTED_NAMES CMD...: run, compare the failing tests
expect_unittest() {
    local label="$1" want="$2" dir="$3" names="$4" log status got
    shift 4
    log="$RUN/log-$RANDOM"
    (cd "$RUN/$dir" && "$@") > "$log" 2>&1
    status=$?
    got="$(failing_tests "$log")"
    grep -E '^(Ran |OK|FAILED)' "$log" | sed 's/ in [0-9.]*s$//; s/^/    /'
    if [[ "$want" == pass ]]; then
        if [[ "$status" -eq 0 && -z "$got" ]]; then ok "$label: passes"; else fail "$label: expected to pass"; tail -n 20 "$log"; fi
    else
        if [[ "$status" -ne 0 && "$got" == "$names " ]]; then
            ok "$label: fails in $got"
        else
            fail "$label: failing tests are '$got', expected '$names '"
            tail -n 20 "$log"
        fi
    fi
}

# harness_fails CMD...: names of the failing cases of a harness, sorted
harness_fails() { "$@" 2> /dev/null | sed -n '/^FAIL /{s/^FAIL //;s/: got .*//;p}' | sort | tr '\n' ';'; }

# expect_cases LABEL EXPECTED CMD...: the failing cases of a harness are the expected ones
expect_cases() {
    local label="$1" want="$2" got
    shift 2
    got="$(harness_fails "$@")"
    if [[ "$got" == "$want" ]]; then
        ok "$label: ${want:+fails in }${want:-passes}"
    else
        fail "$label: failing cases '$got', expected '$want'"
    fi
}

section "qubes-app-linux-split-gpg2"
G2=qubes-app-linux-split-gpg2
if clone_at $G2 g2-0 0 && clone_at $G2 g2-2 2 && clone_at $G2 g2-4 4; then
    check_trees $G2 g2-4
    check_authors $G2
    # the two fixes: states 0 -> 1 -> 2 (fix, tests) and 2 -> 3 -> 4
    for pair in "0 2 test_005_empty_gnupghome" "2 4 test_006_rebuild_after_key_change"; do
        read -r prev tests name <<< "$pair"
        git -C "$RUN/g2-$tests" show HEAD:splitgpg2/test_server.py > "$RUN/g2-$prev/splitgpg2/test_server.py"
        expect_unittest "split-gpg2 before the fix, with the new test" fail "g2-$prev" "$name" \
            python3 -m unittest splitgpg2.test_server.TC_Config
        expect_unittest "split-gpg2 after the fix" pass "g2-$tests" "" \
            python3 -m unittest splitgpg2.test_server.TC_Config
    done
    keyboxd_cases="keyboxd: a deleted secret subkey is gone after the next load;keyboxd: a new secret subkey is there after the next load;"
    if command -v gpg > /dev/null && gpgconf --list-components | grep -q '^keyboxd:'; then
        expect_cases "split-gpg2 keyring harness before the second fix" "$keyboxd_cases" \
            python3 "$OUT/harnesses/qubes-app-linux-split-gpg2/keyboxd-subkeys.py" "$RUN/g2-2"
        expect_cases "split-gpg2 keyring harness after the second fix" "" \
            python3 "$OUT/harnesses/qubes-app-linux-split-gpg2/keyboxd-subkeys.py" "$RUN/g2-4"
    else
        skip "gpg with keyboxd is not installed"
    fi
    if command -v pylint > /dev/null; then
        rating="$(cd "$RUN/g2-4" && python3 -m pylint splitgpg2 2>&1 | sed -n 's/^Your code has been rated at \([0-9.]*\)\/10.*/\1/p')"
        if [[ "$rating" == 10.00 ]]; then ok "split-gpg2: pylint rates the package 10.00/10"; else fail "split-gpg2: pylint rating '$rating'"; fi
    else
        skip "pylint is not installed"
    fi
    if command -v mypy > /dev/null || python3 -c 'import mypy' 2> /dev/null; then
        if (cd "$RUN/g2-4" && python3 -m mypy --strict splitgpg2 > "$RUN/mypy.log" 2>&1); then
            ok "split-gpg2: mypy --strict: $(tail -n 1 "$RUN/mypy.log")"
        else
            fail "split-gpg2: mypy --strict"; cat "$RUN/mypy.log"
        fi
    else
        skip "mypy is not installed"
    fi
fi

section "qubes-app-linux-split-gpg"
SG=qubes-app-linux-split-gpg
SG_HARNESS="$OUT/harnesses/$SG/wrapper-output-fd.sh"
if clone_at $SG sg-0 0 && clone_at $SG sg-1 1 && clone_at $SG sg-2 2; then
    check_trees $SG sg-2
    check_authors $SG
    exec_failure="-o in a missing directory fails;-o in a missing directory prints no output;"
    special_output="--output=-&5 creates no file;--output=-&5 writes to descriptor 5;-o -&5 creates no file;-o -&5 writes to descriptor 5;-o -&9 on a closed descriptor creates no file;-o -&9 on a closed descriptor fails;"
    expect_cases "base, group unchanged" "" bash "$SG_HARNESS" "$RUN/sg-0" unchanged
    expect_cases "base, group exec-failure" "$exec_failure" bash "$SG_HARNESS" "$RUN/sg-0" exec-failure
    expect_cases "base, group special-output" "$special_output" bash "$SG_HARNESS" "$RUN/sg-0" special-output
    expect_cases "after patch 1 (stop when the output cannot be opened), group unchanged" "" bash "$SG_HARNESS" "$RUN/sg-1" unchanged
    expect_cases "after patch 1, group exec-failure" "" bash "$SG_HARNESS" "$RUN/sg-1" exec-failure
    expect_cases "after patch 1, group special-output" "$special_output" bash "$SG_HARNESS" "$RUN/sg-1" special-output
    expect_cases "after patch 2 (write -o -&N to descriptor N), group all" "" bash "$SG_HARNESS" "$RUN/sg-2" all
    if (cd "$RUN/sg-2" && bash -n gpg-client-wrapper); then ok "gpg-client-wrapper: bash -n"; else fail "gpg-client-wrapper: bash -n"; fi
    if command -v shellcheck > /dev/null; then
        codes() { (cd "$RUN/$1" && shellcheck -f gcc gpg-client-wrapper | sed -E 's/^[^ ]* //' | sort | tr '\n' ';'); }
        if [[ "$(codes sg-0)" == "$(codes sg-2)" ]]; then
            ok "gpg-client-wrapper: shellcheck reports the same findings before and after"
        else
            fail "gpg-client-wrapper: shellcheck findings changed"
        fi
        if shellcheck "$OUT"/harnesses/*/*.sh; then ok "harness scripts: shellcheck is clean"; else fail "harness scripts: shellcheck"; fi
    else
        skip "shellcheck is not installed"
    fi
fi

section "qubes-app-split-browser"
SB=qubes-app-split-browser
if clone_at $SB sb-0 0 && clone_at $SB sb-1 1; then
    check_trees $SB sb-1
    check_authors $SB
    not_copied="end-of-options: -- is not copied;ignore-symlinks: --ignore-symlinks is not copied;ignore-symlinks: link is not copied;"
    expect_cases "split-browser before the fix" "$not_copied" bash "$OUT/harnesses/$SB/move-downloads.sh" "$RUN/sb-0"
    expect_cases "split-browser after the fix" "" bash "$OUT/harnesses/$SB/move-downloads.sh" "$RUN/sb-1"
    if command -v node > /dev/null; then
        if node --check "$RUN/sb-1/vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js"; then
            ok "sb.js: node --check"
        else
            fail "sb.js: node --check"
        fi
    else
        skip "node is not installed"
    fi
fi

section "qubes-fwupd: fwupd-$FWUPD_VERSION.tar.xz"
TARBALL="${FWUPD_TARBALL:-}"
[[ -z "$TARBALL" && -f "$OUT/../work/dl/fwupd-$FWUPD_VERSION.tar.xz" ]] && TARBALL="$OUT/../work/dl/fwupd-$FWUPD_VERSION.tar.xz"
if [[ -z "$TARBALL" ]]; then
    TARBALL="$RUN/fwupd.tar.xz"
    curl -sSL -o "$TARBALL" "https://github.com/fwupd/fwupd/releases/download/$FWUPD_VERSION/fwupd-$FWUPD_VERSION.tar.xz" ||
        fail "cannot download the fwupd tarball"
fi
if [[ "$(sha256sum "$TARBALL" | cut -d' ' -f1)" == "$FWUPD_SHA256" ]]; then ok "checksum of the tarball"; else fail "checksum of the tarball"; fi

# fwupd_tree OUTER_DIR DIR: contrib/qubes of the release with the patches of fwupd.spec.in
fwupd_tree() {
    local outer="$1" dir="$2" p
    [[ -d "$RUN/$dir" ]] && return 0
    mkdir "$RUN/$dir"
    tar xf "$TARBALL" -C "$RUN/$dir" --strip-components=1 --wildcards "fwupd-$FWUPD_VERSION/contrib/qubes/*" ||
        { fail "cannot extract the tarball"; return 1; }
    sed -n 's/^Patch[0-9]*: *//p' "$RUN/$outer/fwupd.spec.in" > "$RUN/patches-$dir"
    while read -r p; do
        patch -s -p1 --no-backup-if-mismatch -d "$RUN/$dir" -i "$RUN/$outer/$p" || { fail "cannot apply $p"; return 1; }
    done < "$RUN/patches-$dir"
}

FW=qubes-fwupd
n=0
while [[ "$n" -le 6 ]]; do clone_at $FW fw-$n $n || break; n=$((n + 1)); done
if [[ -d "$RUN/fw-6" ]]; then
    section "qubes-fwupd: patches"
    check_trees $FW fw-6
    check_authors $FW
    for n in 13 14 15 16 17 18; do
        f="$(ls "$RUN"/fw-6/00$n-*.patch)"
        if grep -q "^Patch$n: ${f##*/}\$" "$RUN/fw-6/fwupd.spec.in"; then ok "Patch$n is in fwupd.spec.in"; else fail "Patch$n is not in fwupd.spec.in"; fi
    done
    section "qubes-fwupd: unit tests of contrib/qubes"
    fwupd_tree fw-6 fwupd-6 || true
    # the three fixes: outer states 0 -> 1 -> 2 (fix, tests), 2 -> 3 -> 4, 4 -> 5 -> 6
    pair() { # LABEL PREVIOUS TESTS EXPECTED_FAILING_TESTS
        local label="$1" prev="$2" tests="$3" names="$4"
        fwupd_tree "fw-$prev" "fwupd-$prev" && fwupd_tree "fw-$tests" "fwupd-$tests" || return
        cp "$RUN/fwupd-$tests/contrib/qubes/test/test_qubes_fwupdmgr.py" "$RUN/fwupd-$prev/contrib/qubes/test/"
        expect_unittest "$label: before the fix, with the new tests" fail "fwupd-$prev/contrib/qubes" "$names" \
            python3 -m unittest test.test_qubes_fwupdmgr
        expect_unittest "$label: after the fix" pass "fwupd-$tests/contrib/qubes" "" \
            python3 -m unittest test.test_qubes_fwupdmgr
    }
    pair "versions that are not PEP 440" 0 2 "test_parse_downgrades_non_pep440_version test_parse_parameters_non_pep440_version"
    pair "device model of a ThinkPad" 2 4 "test_get_hwid_device test_heads_update_detected_device"
    pair "release without a description" 4 6 "test_parse_downgrades_no_description test_parse_updates_info_no_description"
    log="$RUN/fw-final.log"
    (cd "$RUN/fwupd-6/contrib/qubes" && python3 -m unittest -v test.test_qubes_fwupdmgr) > "$log" 2>&1
    grep -E '^(Ran |OK|FAILED)' "$log" | sed 's/ in [0-9.]*s$//; s/^/    /'
    if grep -q '^OK' "$log"; then ok "all patches: the whole test module passes"; else fail "all patches: test module"; fi
    if (cd "$RUN/fwupd-6/contrib/qubes" && python3 -m py_compile src/qubes_fwupdmgr.py src/qubes_fwupd_common.py src/qubes_fwupd_heads.py test/test_qubes_fwupdmgr.py); then
        ok "all patches: the changed Python files compile"
    else
        fail "all patches: py_compile"
    fi
fi

section "repositories without a patch"
for name in $(json "print(' '.join(n for n, t in d.items() if not t['commits']))"); do
    base="$(json "print(d['$name']['base_commit'])")"
    want="$(json "print(d['$name']['base_tree'])")"
    if [[ -e "$REPOS_DIR/$name/.git" ]]; then
        got="$(git -C "$REPOS_DIR/$name" rev-parse "$base^{tree}" 2> /dev/null)"
        if [[ "$got" == "$want" ]]; then ok "$name: tree of $base is $got"; else fail "$name: tree of $base is '$got', trees.json has $want"; fi
    else
        skip "$name: no checkout under $REPOS_DIR"
    fi
done

section "evidence for the findings without a patch"
run_evidence() { # LABEL CMD...
    local label="$1"
    shift
    if "$@"; then ok "$label"; else fail "$label"; fi
}
run_evidence "gpg: -&N needs -- as input, -o -&N writes to a descriptor" bash "$OUT/harnesses/evidence/gpg-special-filenames.sh"
run_evidence "ffmpeg: the encoder accepts any width, the decoder rejects widths below 18" bash "$OUT/harnesses/evidence/ffmpeg-theora-width.sh"
skip "harnesses/evidence/lvfs-metadata.py needs the network and is not run here"

section "result"
if [[ "$FAILURES" -eq 0 ]]; then
    echo "ALL CHECKS PASSED"
else
    echo "$FAILURES CHECKS FAILED"
fi
[[ "$FAILURES" -eq 0 ]]
