#!/bin/bash
# Checks every claim of this bundle against the base commits.
#
# For the five repositories with patches the script
#   1. applies the patches with "git am" to a clone of the base commit, one at
#      a time, and compares every commit and tree with trees.json,
#   2. checks the author of every patch, and that none has a Co-authored-by or
#      Signed-off-by trailer,
#   3. runs the check of the repository (harnesses/<repo>/check.sh) on the base
#      commit and after each patch. A case that a patch is meant to fix must
#      fail before it and pass from it on, and every other case must pass in
#      every state,
#   4. checks that the three repositories without patches are unchanged,
#   5. runs the check of the QubesDB entries that torbrowser could use to find a
#      disposable template.
#
# The checkouts under QUBES_REPOS_DIR are only read. The script works in a
# temporary directory that it removes when it ends. Nothing on the host changes:
# the checks run in private mount and network namespaces.
#
# QUBES_REPOS_DIR  directory with checkouts of the eight repositories at or
#                  after their base commits (default: the work/ directory next
#                  to this one)
# QUBES_DEPS_DIR   directory with native (Privoxy, ipset and the libraries they
#                  need, unpacked from the Ubuntu packages) and helper-scripts
#                  (default: _deps in QUBES_REPOS_DIR)
# QUBES_CORE_ADMIN checkout of qubes-core-admin for the QubesDB evidence
#                  (optional; without it the check reads the copy of the
#                  function in harnesses/evidence)
#
# Needs: git, python3, bash, dash, tor, shellcheck, unshare, setpriv, root.
#
# Exit status: 0 if every check gives the expected result, and then the last
# line of the output is "ALL CHECKS PASSED".

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="$(cd "${QUBES_REPOS_DIR:-$OUT/../work}" && pwd)"
DEPS_DIR="$(cd "${QUBES_DEPS_DIR:-$REPOS_DIR/_deps}" && pwd)"
CORE_ADMIN="${QUBES_CORE_ADMIN:-}"
RUN="$(mktemp -d /tmp/verify-bundle.XXXXXX)" || exit 1
chmod 755 "$RUN"
mkdir "$RUN/tmp" "$RUN/home"
export TMPDIR="$RUN/tmp" HOME="$RUN/home" LC_ALL=C PYTHONDONTWRITEBYTECODE=1
trap 'rm -rf "$RUN"' EXIT

AUTHOR='faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>'
export GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_DATE='2026-12-31T19:00:00+0000'
GIT_ID=(-c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com -c commit.gpgsign=false)
FAILURES=0

section() { printf '\n######## %s\n' "$*"; }
ok() { echo "ok: $*"; }
fail() { echo "FAIL: $*"; FAILURES=$((FAILURES + 1)); }
skip() { echo "SKIP: $*"; }
json() { python3 -c "import json; d=json.load(open('$OUT/trees.json')); $1"; }

for tool in git python3 bash dash tor shellcheck unshare setpriv; do
    command -v "$tool" > /dev/null || { echo "missing tool: $tool"; exit 2; }
done
[[ "$(id -u)" == 0 ]] || { echo "this script needs root for the namespaces"; exit 2; }
[[ -x "$DEPS_DIR/native/usr/sbin/privoxy" && -x "$DEPS_DIR/native/usr/sbin/ipset" ]] || { echo "missing $DEPS_DIR/native"; exit 2; }

PATCHED=(tb-starter anon-apps-config corridor anon-gw-base-files anon-ws-base-files)
UNCHANGED=(whonix-gw-network-conf whonix-ws-network-conf whonix-base-files)

# harness_of NAME: the check of the repository
harness_of() {
    case "$1" in
        anon-gw-base-files | anon-ws-base-files) echo "$OUT/harnesses/anon-base-files/check.sh" ;;
        *) echo "$OUT/harnesses/$1/check.sh" ;;
    esac
}

# fixed_by NAME: lines "N REGEX" - the cases that match REGEX fail before patch N and pass from it on
fixed_by() {
    case "$1" in
        tb-starter) cat << 'EOF'
1 ^exit-dialog-(has-no-markup-from-the-url|shows-the-url-as-text|escapes-ampersand)$
2 ^(option-.*-is-not-passed-on|refused-option-is-named-in-the-dialog)$
3 ^home-with-a-space-starts-the-browser$
4 ^(desktop-file-icon-has-the-folder-as-it-is|desktop-file-exec-has-the-folder-as-it-is|control-password-with-a-space-is-kept)$
5 ^i2p-profile-network\.proxy\.(ssl|ssl_port|socks|socks_port|no_proxies_on)-is-set$
6 ^start-page-links-the-router-console-on-its-address$
7 ^user-js-in-usr-local-wins$
8 ^(firejail-keeps-resolv\.conf\.whonix|firejail-keeps-a-plain-resolv\.conf)$
9 ^(mullvadbrowser-starts-.*|(i2pbrowser|mullvadbrowser)-exports-.*)$
10 ^skipped-function-(with-spaces|in-a-list)-does-not-run-with-an-url$
EOF
            ;;
        anon-apps-config) cat << 'EOF'
1 ^(accept-intercepted-requests-is-set-once|eepsite-request-goes-to-the-i2p-proxy)$
2 ^other-(http|connect)-request-goes-to-the-i2p-proxy-and-not-out$
3 ^https-outproxy-is-in-hosts\.txt$
4 ^(hexchat|xchat)-reset-keeps-(the-gateway-ip|an-ipv6-gateway)$
EOF
            ;;
        corridor) cat << 'EOF'
1 ^(all-directory-authorities-and-fallback-directories-are-loaded|fallback-directories-are-loaded)$
2 ^(invalid-addresses-and-ports-are-dropped|a-bridge-with-an-invalid-port-does-not-stop-the-others)$
3 ^package-depends-on-iptables$
EOF
            ;;
        anon-gw-base-files) echo '1 ^postinst-prints-no-error-without-the-shared-theme-folder$' ;;
        anon-ws-base-files) cat << 'EOF'
1 ^postinst-prints-no-error-without-the-shared-theme-folder$
2 ^comment-names-the-folder-of-the-file$
EOF
            ;;
    esac
}

# clone_state NAME DIR N: clone of the base commit of NAME with its first N patches applied
clone_state() {
    local name="$1" dir="$2" count="$3" base patch i=0
    rm -rf "$RUN/$dir"
    base="$(json "print(d['$name']['base_commit'])")"
    git clone -q --shared --no-checkout "$REPOS_DIR/$name" "$RUN/$dir" || { fail "cannot clone $name"; return 1; }
    git -C "$RUN/$dir" checkout -q --detach "$base" || { fail "$name has no commit $base"; return 1; }
    for patch in $(json "
for c in d['$name']['commits']: print(c['patch'])"); do
        [[ "$i" -lt "$count" ]] || break
        git -C "$RUN/$dir" "${GIT_ID[@]}" am -q --whitespace=nowarn "$OUT/$patch" || { fail "cannot apply $patch"; return 1; }
        i=$((i + 1))
    done
}

# check_commits NAME: every commit and tree after a patch is the one in trees.json, and head is the head of trees.json
check_commits() {
    local name="$1" count n want_commit want_tree got_commit got_tree
    count="$(json "print(len(d['$name']['commits']))")"
    for ((n = 1; n <= count; n++)); do
        clone_state "$name" "commits-$name" "$n" || return 1
        want_commit="$(json "print(d['$name']['commits'][$n - 1]['commit'])")"
        want_tree="$(json "print(d['$name']['commits'][$n - 1]['tree'])")"
        got_commit="$(git -C "$RUN/commits-$name" rev-parse HEAD)"
        got_tree="$(git -C "$RUN/commits-$name" rev-parse 'HEAD^{tree}')"
        if [[ "$want_commit" == "$got_commit" && "$want_tree" == "$got_tree" ]]; then
            ok "$name: patch $n gives commit $got_commit and tree $got_tree"
        else
            fail "$name: patch $n gives commit $got_commit and tree $got_tree, trees.json has $want_commit and $want_tree"
        fi
    done
    want_commit="$(json "print(d['$name']['head_commit'])")"
    want_tree="$(json "print(d['$name']['head_tree'])")"
    got_commit="$(git -C "$RUN/commits-$name" rev-parse HEAD)"
    got_tree="$(git -C "$RUN/commits-$name" rev-parse 'HEAD^{tree}')"
    if [[ "$want_commit" == "$got_commit" && "$want_tree" == "$got_tree" ]]; then
        ok "$name: head is $got_commit, head tree is $got_tree"
    else
        fail "$name: head is $got_commit with tree $got_tree, trees.json has $want_commit with $want_tree"
    fi
    if [[ "$(git -C "$REPOS_DIR/$name" rev-parse 'HEAD^{tree}')" == "$want_tree" ]]; then
        ok "$name: the checkout in the work directory has the same head tree"
    else
        fail "$name: the checkout in the work directory has another head tree"
    fi
}

# check_authors NAME: author of every patch, and no Co-authored-by or Signed-off-by
check_authors() {
    local name="$1" patch bad=0
    for patch in $(json "
for c in d['$name']['commits']: print(c['patch'])"); do
        [[ "$(sed -n 's/^From: //p' "$OUT/$patch" | head -n 1)" == "$AUTHOR" ]] || { fail "author of $patch"; bad=1; }
        if grep -qiE '^(Co-authored-by|Signed-off-by):' "$OUT/$patch"; then fail "$patch has a Co-authored-by or Signed-off-by trailer"; bad=1; fi
    done
    [[ "$bad" == 0 ]] && ok "$name: every patch is by $AUTHOR and has no Co-authored-by or Signed-off-by trailer"
}

# check_states NAME: runs the check of NAME in every state and compares the cases with fixed_by
check_states() {
    local name="$1" count base n harness
    count="$(json "print(len(d['$name']['commits']))")"
    base="$(json "print(d['$name']['base_commit'])")"
    harness="$(harness_of "$name")"
    : > "$RUN/states-$name"
    for ((n = 0; n <= count; n++)); do
        clone_state "$name" "state-$name" "$n" || return 1
        bash "$harness" "$RUN/state-$name" "$base" "$DEPS_DIR" "$REPOS_DIR" 2> "$RUN/stderr-$name-$n" | sed "s/^CASE /$n /" >> "$RUN/states-$name"
        grep -E '^(# |SKIP )' "$RUN/stderr-$name-$n" | sed "s/^/$name state $n: /"
    done
    python3 - "$name" "$RUN/states-$name" "$count" "$(fixed_by "$name" | tr '\n' '\034')" "$(json "print('\034'.join(c['subject'] for c in d['$name']['commits']))")" << 'PY'
import re, sys
name, path, count, rules, subjects = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4], sys.argv[5]
rules = [(int(line.split(" ", 1)[0]), re.compile(line.split(" ", 1)[1])) for line in rules.split("\034") if line]
subjects = subjects.split("\034") if subjects else []
results = {}
order = []
for line in open(path):
    state, case, status = line.split()
    state = int(state)
    if case not in order:
        order.append(case)
    results[(state, case)] = status
bad = []
matched = [0] * len(rules)
for case in order:
    fixed = 0
    for index, (number, regex) in enumerate(rules):
        if regex.match(case):
            fixed = number
            matched[index] += 1
    for state in range(count + 1):
        want = "FAIL" if state < fixed else "PASS"
        got = results.get((state, case), "MISSING")
        if got != want:
            bad.append("%s in state %d: wanted %s, got %s" % (case, state, want, got))
for index, (number, regex) in enumerate(rules):
    if not matched[index]:
        bad.append("rule %d %s matches no case" % (number, regex.pattern))
previous = set()
for state in range(count + 1):
    failing = {case for case in order if results.get((state, case)) == "FAIL"}
    passing = sum(1 for case in order if results.get((state, case)) == "PASS")
    fixed = [case for case in order if case in previous and case not in failing]
    if state == 0:
        print("%s: base: %d cases fail, %d pass" % (name, len(failing), passing))
    else:
        print("%s: after patch %d (%s): fixes %s; %d cases fail, %d pass" % (name, state, subjects[state - 1], ";".join(fixed) if fixed else "no case", len(failing), passing))
    previous = failing
if bad:
    print("MISMATCH")
    for line in bad:
        print("  " + line)
    sys.exit(1)
PY
    if [[ "${PIPESTATUS[0]}" == 0 ]]; then ok "$name: the cases fail before their patch and pass from it on, and all others always pass"; else fail "$name: cases do not behave as expected"; fi
}

for name in "${PATCHED[@]}"; do
    section "$name"
    [[ -d "$REPOS_DIR/$name" ]] || { fail "no checkout of $name in $REPOS_DIR"; continue; }
    check_authors "$name"
    check_commits "$name"
    check_states "$name"
done

section "repositories without patches"
for name in "${UNCHANGED[@]}"; do
    base="$(json "print(d['$name']['base_commit'])")"
    head="$(json "print(d['$name']['head_commit'])")"
    count="$(json "print(len(d['$name']['commits']))")"
    if [[ "$count" == 0 && "$base" == "$head" && "$(git -C "$REPOS_DIR/$name" rev-parse HEAD)" == "$base" && "$(git -C "$REPOS_DIR/$name" rev-parse 'HEAD^{tree}')" == "$(json "print(d['$name']['head_tree'])")" ]]; then
        ok "$name: no commits, head $head is the base"
    else
        fail "$name: is not unchanged"
    fi
done

section "QubesDB entries of a disposable template"
if python3 "$OUT/harnesses/evidence/dvm-template-qubesdb.py" "$CORE_ADMIN"; then
    ok "qubes-core-admin writes no QubesDB entry that tells a disposable template from another AppVM"
else
    fail "the QubesDB entries differ from what the README says"
fi

section "result"
if [[ "$FAILURES" == 0 ]]; then
    echo "ALL CHECKS PASSED"
else
    echo "$FAILURES CHECKS FAILED"
    exit 1
fi
