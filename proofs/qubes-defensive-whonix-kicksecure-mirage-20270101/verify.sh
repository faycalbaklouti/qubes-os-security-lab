#!/usr/bin/env bash
# Rebuilds every patched tree from patches/ on the pinned base commits and
# checks it. Usage (stdout and stderr carry the whole report):
#   REPOS_DIR=<dir holding clones of the five repositories> bash verify.sh > verification.log 2>&1
# No network access is needed. The tests replace nft, mount, findmnt, ifconfig,
# qubesdb-read, systemctl and the Tor control port with stand-ins, so nothing
# is loaded, mounted, configured or sent anywhere.
set -u -o pipefail

OUT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
FAILS=0

die() { echo "setup error: $*" >&2; exit 2; }
ok() { echo "PASS: $*"; }
fail() { echo "FAIL: $*"; FAILS=$((FAILS + 1)); }

REPOS_DIR="${REPOS_DIR:-}"
[ -n "$REPOS_DIR" ] && [ -d "$REPOS_DIR" ] || die "REPOS_DIR must name a directory holding the clones"
REPOS_DIR=$(cd "$REPOS_DIR" && pwd)
for tool in git python3 shellcheck ocamlfind; do
    command -v "$tool" > /dev/null || die "missing tool: $tool"
done
python3 -c 'import pytest, psutil, stem, yaml' 2> /dev/null \
    || die "python3 needs pytest, psutil, stem and PyYAML"
ocamlfind ocamlopt -package lwt,lwt.unix,ipaddr,threads.posix -version > /dev/null 2>&1 \
    || die "ocamlfind needs the lwt, lwt.unix, ipaddr and threads.posix packages"

SCR=$(mktemp -d) || die "mktemp failed"
trap 'rm -rf "$SCR"' EXIT
export HOME="$SCR/home"
mkdir -p "$HOME" "$SCR/bin"
# The repository's own test calls safe-rm; a plain rm stands in for it.
printf '#!/bin/bash\nexec rm "$@"\n' > "$SCR/bin/safe-rm"
chmod +x "$SCR/bin/safe-rm"

AUTHOR_NAME=faycalbaklouti
AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$AUTHOR_NAME GIT_COMMITTER_EMAIL=$AUTHOR_EMAIL

REPOS=(onion-grater whonix-firewall qubes-whonix security-misc qubes-mirage-firewall)

tjson() { # repo field
    python3 - "$OUT/trees.json" "$1" "$2" <<'PY' || die "cannot read trees.json"
import json, sys
path, repo, field = sys.argv[1:4]
for entry in json.load(open(path))["repositories"]:
    if entry["repo"].split("/")[1] == repo:
        print(entry[field])
        break
else:
    sys.exit(1)
PY
}

echo "git: $(git --version)"
echo "python: $(python3 --version)"
echo "pytest: $(python3 -m pytest --version 2>&1 | head -n 1)"
echo "shellcheck: $(shellcheck --version | sed -n 's/^version: //p')"
echo "ocaml: $(ocamlfind ocamlopt -version)"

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

# run_test repo dir arg ; output goes to $SCR/run.out ; exit code is the test's
run_test() {
    local repo=$1 dir=$2 arg=$3
    case "$repo" in
    onion-grater)
        (cd "$SCR" && TREE="$dir" python3 -m pytest -q -p no:cacheprovider \
            "$OUT/harnesses/test_onion_grater_session.py" -k "$arg") ;;
    whonix-firewall)
        (cd "$dir" && PATH="$SCR/bin:$PATH" bash "tests/$arg") ;;
    qubes-whonix)
        bash "$OUT/harnesses/test_network_proxy_setup.sh" "$dir" "$arg" ;;
    security-misc)
        bash "$OUT/harnesses/test_remount_secure_overmount.sh" "$dir" "$arg" ;;
    qubes-mirage-firewall)
        local b=$SCR/ml-build
        rm -rf "$b"; mkdir -p "$b"
        cp "$OUT"/harnesses/mirage_dns/*.ml "$b/"
        cp "$dir/my_dns.ml" "$b/"
        (cd "$b" && ocamlfind ocamlopt -w -a -thread \
            -package lwt,lwt.unix,ipaddr,threads.posix -linkpkg \
            dns.ml udp_packet.ml my_nat.ml dispatcher.ml mirage_crypto_rng.ml \
            mirage_mtime.ml mirage_sleep.ml rresult.ml my_dns.ml test_my_dns.ml \
            -o t > build.out 2>&1) || { cat "$b/build.out"; return 2; }
        (cd "$b" && ./t "$arg") ;;
    esac > "$SCR/run.out" 2>&1
}

# 3. Three arms for every fix: red without it, green with it, red when reverted.
# repo|fix subject|file copied from the patched tree onto the base for arm A|test argument
CASES=(
"onion-grater|onion-grater: close the tor controller a reconnect replaces||test_reconnect_closes_the_replaced_controller or test_disconnect_closes_the_controller_after_a_reconnect"
"onion-grater|onion-grater: write replies and events under one lock||test_concurrent_writes_do_not_interleave or test_protocolinfo_answer_is_one_write"
"onion-grater|onion-grater: answer request lines that are not a command||test_line_that_is_not_a_command_gets_a_reply"
"whonix-firewall|enable-firewall: clear the failure markers after a good load|tests/test_enable_firewall_failed_markers.sh|test_enable_firewall_failed_markers.sh"
"qubes-whonix|network-proxy-setup: cope with missing or empty gateway keys||no-gateway-key"
"qubes-whonix|network-proxy-setup: cope with missing or empty gateway keys||empty-gateway6"
"security-misc|remount-secure: judge an overmounted folder by its top mount||overmounted-tmp-is-remounted"
"qubes-mirage-firewall|my_dns: free the reserved port when a request is cancelled||cancelled-request-frees-its-port"
)

for c in "${CASES[@]}"; do
    IFS='|' read -r repo subject tfiles targ <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    fix=$(git -C "$d" log --format='%H%x09%s' "$base..HEAD" \
        | awk -F'\t' -v s="$subject" '$2 == s { print $1 }' | sed -n '1p')
    if [ -z "$fix" ]; then fail "$repo: no commit titled '$subject'"; continue; fi
    head=$(git -C "$d" rev-parse HEAD)
    label="'$subject' [$targ]"

    if run_test "$repo" "$d" "$targ"; then
        ok "$repo: $label: test passes with the fix"
    else
        tail -n 20 "$SCR/run.out"; fail "$repo: $label: test fails with the fix"
    fi

    wt=$SCR/wt-a
    git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
    if [ -n "$tfiles" ]; then
        # shellcheck disable=SC2086
        git -C "$wt" checkout -q "$head" -- $tfiles || die "cannot copy tests for $repo"
    fi
    run_test "$repo" "$wt" "$targ"
    rc=$?
    if [ "$rc" -eq 0 ]; then
        fail "$repo: $label: test passes on the base"
    elif [ "$rc" -eq 1 ]; then
        ok "$repo: $label: test fails on the base"
    else
        tail -n 20 "$SCR/run.out"; die "$repo: $label: test exit code $rc on the base"
    fi
    git -C "$d" worktree remove --force "$wt"

    wt=$SCR/wt-c
    git -C "$d" worktree add -q --detach "$wt" "$head" || die "worktree for $repo"
    if ! git -C "$wt" revert --no-commit "$fix" > /dev/null 2>&1; then
        fail "$repo: $label: cannot revert the fix"
    else
        run_test "$repo" "$wt" "$targ"
        rc=$?
        if [ "$rc" -eq 0 ]; then
            fail "$repo: $label: test passes with the fix reverted"
        elif [ "$rc" -eq 1 ]; then
            ok "$repo: $label: test fails with the fix reverted"
        else
            tail -n 20 "$SCR/run.out"
            die "$repo: $label: test exit code $rc with the fix reverted"
        fi
    fi
    git -C "$d" worktree remove --force "$wt"
done

# 4. Normal use: these tests pass on the base and on the patched tree.
# repo|test argument
KEEP=(
"onion-grater|test_filtered_command_still_gets_510 or test_allowed_command_is_still_proxied"
"qubes-whonix|both-addresses"
"security-misc|hardened-tmp-is-left-alone"
"qubes-mirage-firewall|answered-request-frees-its-port"
"qubes-mirage-firewall|timed-out-request-frees-its-port"
)

for c in "${KEEP[@]}"; do
    IFS='|' read -r repo targ <<< "$c"
    d=$SCR/$repo
    base=$(tjson "$repo" base)
    for arm in base patched; do
        if [ "$arm" = base ]; then
            wt=$SCR/wt-k
            git -C "$d" worktree add -q --detach "$wt" "$base" || die "worktree for $repo"
        else
            wt=$d
        fi
        if run_test "$repo" "$wt" "$targ"; then
            ok "$repo: $targ passes on the $arm tree"
        else
            tail -n 20 "$SCR/run.out"; fail "$repo: $targ fails on the $arm tree"
        fi
        [ "$arm" = base ] && git -C "$d" worktree remove --force "$wt"
    done
done

# 5. The repository's own test file and the whole onion-grater harness pass on the patched tree.
for c in "whonix-firewall|test_enable_firewall_failed_markers.sh" "onion-grater|test_"; do
    IFS='|' read -r repo targ <<< "$c"
    if run_test "$repo" "$SCR/$repo" "$targ"; then
        ok "$repo: all new tests pass on the patched tree ($(grep -Eo '[0-9]+ passed|all .* passed' "$SCR/run.out" | head -n 1))"
    else
        tail -n 20 "$SCR/run.out"; fail "$repo: new tests fail on the patched tree"
    fi
done

# 6. Syntax and lint of the changed files: no new shellcheck findings.
sc_count() { # dir file...
    local dir=$1; shift
    (cd "$dir" && shellcheck -x -e SC1117 -f gcc "$@" 2> /dev/null | wc -l)
}
check_shell() { # repo file...
    local repo=$1; shift
    local d=$SCR/$repo base
    base=$(tjson "$repo" base)
    git -C "$d" worktree add -q --detach "$SCR/wt-l" "$base" || die "worktree for $repo"
    local before after
    before=$(sc_count "$SCR/wt-l" "$@")
    after=$(sc_count "$d" "$@")
    git -C "$d" worktree remove --force "$SCR/wt-l"
    for f in "$@"; do
        bash -n "$d/$f" || fail "$repo: bash -n $f"
    done
    if [ "$after" -le "$before" ]; then
        ok "$repo: shellcheck findings $before on the base, $after patched"
    else
        fail "$repo: shellcheck findings rose from $before to $after"
    fi
}
check_shell whonix-firewall usr/libexec/whonix-firewall/enable-firewall
check_shell qubes-whonix usr/lib/qubes-whonix/init/network-proxy-setup
check_shell security-misc 'usr/bin/remount-secure#security-misc-shared'
python3 - "$SCR/onion-grater/usr/lib/onion-grater" <<'PY' \
    && ok "onion-grater compiles" || fail "onion-grater does not compile"
import sys
compile(open(sys.argv[1]).read(), sys.argv[1], "exec")
PY
ocamlfind ocamlc -stop-after parsing -package lwt "$SCR/qubes-mirage-firewall/my_dns.ml" \
    && ok "my_dns.ml parses" || fail "my_dns.ml does not parse"

if [ "$FAILS" -eq 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$FAILS checks failed"
    exit 1
fi
