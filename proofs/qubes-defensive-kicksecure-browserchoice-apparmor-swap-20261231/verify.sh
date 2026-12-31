#!/bin/bash
# Checks the patch series of this directory.
#
# For every repository the script clones the recorded base commit, applies the
# patches with git am --committer-date-is-author-date and compares every commit
# hash and tree with trees.json. Repositories without patches must still be at
# their base commit. Then it runs the checks of every fix twice: on the base
# tree, where exactly the checks listed in harnesses/<repo>/expected-base-failures.txt
# must fail, and on the patched tree, where everything must pass.
#
# Settings (environment):
#   QUBES_REPOS_DIR  clones of the repositories (default: the work directory
#                    next to this one). The clones need the base commits.
#   QUBES_PYTHON     a Python 3 with PyQt5, for the browser-choice check. If the
#                    default python3 has none, the script installs PyQt5 into a
#                    temporary virtual environment with pip.
# Needs git, jq, bash, shellcheck, apparmor_parser, root, unshare, setpriv, sudo,
# visudo, swapon, readlink, fallocate and mkswap. The checks that change mounts
# run in a private mount namespace. The script changes nothing outside its
# temporary directory, which it removes at the end.

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="$(cd "${QUBES_REPOS_DIR:-$OUT/../work}" && pwd)"
export TMPDIR="${TMPDIR:-/tmp}"
export GIT_NO_LAZY_FETCH=1
RUN="$(mktemp -d "$TMPDIR/verify-patches.XXXXXX")"
trap 'rm -rf -- "$RUN"' EXIT

ID_NAME=faycalbaklouti
ID_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_AUTHOR_NAME=$ID_NAME GIT_AUTHOR_EMAIL=$ID_EMAIL
export GIT_COMMITTER_NAME=$ID_NAME GIT_COMMITTER_EMAIL=$ID_EMAIL
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null

failures=0

git() {
    command git -c advice.detachedHead=false "$@"
}

result() {   # EXIT-STATUS MESSAGE
    if [ "$1" = 0 ]; then
        echo "PASS: $2"
    else
        echo "FAIL: $2"
        failures=$((failures + 1))
    fi
}

tj() {
    jq -r "$@" "$OUT/trees.json"
}

field() {   # REPO FIELD
    tj --arg r "$1" ".[] | select(.repo == \$r) | .$2"
}

for tool in git jq bash shellcheck apparmor_parser unshare setpriv sudo visudo swapon readlink fallocate mkswap; do
    command -v "$tool" > /dev/null || { echo "missing tool: $tool"; exit 2; }
done
[ "$(id -u)" = 0 ] || { echo "the sudo check needs root"; exit 2; }

PY="${QUBES_PYTHON:-python3}"
if ! "$PY" -c 'import PyQt5.QtWidgets, PyQt5.uic' 2> /dev/null; then
    python3 -m venv "$RUN/venv" && "$RUN/venv/bin/pip" install --quiet PyQt5 || exit 2
    PY="$RUN/venv/bin/python"
fi

echo "git: $(git --version)"
echo "python: $("$PY" --version)"
echo "PyQt5: $("$PY" -c 'from PyQt5.QtCore import PYQT_VERSION_STR as v; print(v)')"
echo "bash: ${BASH_VERSION}"
echo "shellcheck: $(shellcheck --version | sed -n 2p)"
echo "apparmor_parser: $(apparmor_parser --version | head -n 1)"
echo "sudo: $(sudo --version | head -n 1)"
echo "jq: $(jq --version)"
echo

setup_repo() {   # REPO
    local repo=$1 head base i bad total
    local -a commits
    head="$RUN/head-$repo"
    base=$(field "$repo" base_commit)
    git clone -q --no-hardlinks "$REPOS_DIR/$repo" "$head" || return 1
    git -C "$head" checkout -q "$base" || return 1
    [ "$(git -C "$head" rev-parse 'HEAD^{tree}')" = "$(field "$repo" base_tree)" ]
    result "$?" "$repo: the base commit has the recorded tree"

    total=$(field "$repo" commits | jq length)
    if [ "$total" = 0 ]; then
        [ "$(git -C "$REPOS_DIR/$repo" rev-parse HEAD)" = "$base" ] \
            && [ "$(git -C "$REPOS_DIR/$repo" rev-parse 'HEAD^{tree}')" = "$(field "$repo" head_tree)" ] \
            && [ "$(field "$repo" head_commit)" = "$base" ]
        result "$?" "$repo: no commits, the head is the base commit and has the recorded tree"
        return 0
    fi

    git -C "$head" am -q --committer-date-is-author-date "$OUT"/patches/"$repo"/*.patch
    result "$?" "$repo: the patches apply to the base commit"
    git -C "$head" rev-list --reverse "$base..HEAD" > "$RUN/commits-$repo.txt"
    mapfile -t commits < "$RUN/commits-$repo.txt"
    [ "${#commits[@]}" = "$total" ]
    result "$?" "$repo: the series has ${#commits[@]} commits as recorded"
    bad=0
    for ((i = 0; i < ${#commits[@]}; i++)); do
        [ "${commits[$i]}" = "$(tj --arg r "$repo" ".[] | select(.repo == \$r) | .commits[$i].commit")" ] || bad=$((bad + 1))
    done
    [ "$bad" = 0 ]
    result "$?" "$repo: every commit has the recorded commit hash"
    bad=0
    for ((i = 0; i < ${#commits[@]}; i++)); do
        [ "$(git -C "$head" rev-parse "${commits[$i]}^{tree}")" = \
          "$(tj --arg r "$repo" ".[] | select(.repo == \$r) | .commits[$i].tree")" ] || bad=$((bad + 1))
    done
    [ "$bad" = 0 ]
    result "$?" "$repo: every commit has the recorded tree"
    [ "$(git -C "$head" rev-parse HEAD)" = "$(field "$repo" head_commit)" ] \
        && [ "$(git -C "$head" rev-parse 'HEAD^{tree}')" = "$(field "$repo" head_tree)" ]
    result "$?" "$repo: the head commit and the patched tree match the recorded ones"
    [ "$(git -C "$head" log --format='%an <%ae>|%cn <%ce>|%ad|%cd' --date=raw "$base..HEAD" \
        | awk -F'|' -v id="$ID_NAME <$ID_EMAIL>" '$1 == id && $2 == id && $3 == $4 { n++ } END { print n }')" = "$total" ]
    result "$?" "$repo: author and committer are $ID_NAME and both dates are the same"
    [ "$(git -C "$head" log --format=%B "$base..HEAD" | grep -ciE '^(co-authored-by|signed-off-by):')" = 0 ]
    result "$?" "$repo: no Co-authored-by or Signed-off-by trailer"
    [ "$(git -C "$head" log --format=%s "$base..HEAD" | grep -c '.\{61,\}')" = 0 ]
    result "$?" "$repo: no subject is longer than 60 characters"
    [ "$(git -C "$head" log --format=%B "$base..HEAD" | grep -c '.\{73,\}')" = 0 ]
    result "$?" "$repo: no line of a commit message is longer than 72 characters"
    git -C "$head" diff --check "$base" HEAD
    result "$?" "$repo: git diff --check finds no whitespace errors"
    local -a reversed=()
    for ((i = ${#commits[@]} - 1; i >= 0; i--)); do
        reversed+=("${commits[$i]}")
    done
    git -C "$head" revert --no-commit "${reversed[@]}" > /dev/null 2>&1
    git -C "$head" diff --quiet "$base" --
    result "$?" "$repo: reverting the whole series restores the base tree"
    git -C "$head" revert --quit > /dev/null 2>&1
    git -C "$head" reset -q --hard HEAD
    git clone -q --no-hardlinks "$head" "$RUN/base-$repo" || return 1
    git -C "$RUN/base-$repo" checkout -q "$base"
}

echo "== series"
for repo in $(tj '.[].repo'); do
    setup_repo "$repo"
done
echo

failed_checks() {   # LOG
    grep '^FAIL' "$1" | sort
}

# The checks of a harness must fail exactly as listed on the base tree and not
# at all on the patched tree.
compare_harness() {   # LABEL BASE-LOG HEAD-LOG EXPECTED
    local label=$1 base_log=$2 head_log=$3 expected=$4
    failed_checks "$base_log" > "$RUN/base-fails.txt"
    sort "$expected" > "$RUN/expected-fails.txt"
    cmp -s "$RUN/base-fails.txt" "$RUN/expected-fails.txt"
    result "$?" "$label (base): exactly the expected checks fail ($(wc -l < "$RUN/expected-fails.txt"))"
    sed 's/^/    base: /' "$RUN/base-fails.txt"
    [ "$(grep -c '^PASS' "$head_log")" -gt 0 ] && ! grep -q '^FAIL' "$head_log"
    result "$?" "$label (patched): $(grep -c '^PASS' "$head_log") checks pass, none fail"
}

H="$OUT/harnesses"
B() { echo "$RUN/base-$1"; }
P() { echo "$RUN/head-$1"; }

echo "== browser-choice (real PyQt5, offscreen)"
"$PY" "$H/browser-choice/check.py" "$(B browser-choice)" "$RUN/plugins-base.json" > "$RUN/bc-base.log" 2>&1
"$PY" "$H/browser-choice/check.py" "$(P browser-choice)" "$RUN/plugins-head.json" > "$RUN/bc-head.log" 2>&1
grep -E '^(PASS|FAIL)' "$RUN/bc-head.log" | sed 's/^/    /'
compare_harness "browser-choice" "$RUN/bc-base.log" "$RUN/bc-head.log" "$H/browser-choice/expected-base-failures.txt"
cmp -s "$RUN/plugins-base.json" "$RUN/plugins-head.json"
result "$?" "browser-choice: the 5 shipped plugins parse to the same repos before and after"
[ "$(grep -c 'pkexec' "$(B browser-choice)/usr/share/browser-choice/live-config/browser-choice-live.conf")" = 1 ] \
    && ! grep -q 'pkexec' "$(P browser-choice)/usr/share/browser-choice/live-config/browser-choice-live.conf"
result "$?" "browser-choice: browser-choice-live.conf has pkexec before and not after"
for arm in B P; do
    name=base; [ "$arm" = P ] && name=patched
    "$PY" -m py_compile "$($arm browser-choice)"/usr/lib/python3/dist-packages/browser_choice/*.py
    result "$?" "browser-choice ($name): the Python files compile"
done
echo

echo "== bootclockrandomization and apparmor-profile-dist (apparmor_parser -Q)"
bash "$H/apparmor/check.sh" "$(B bootclockrandomization)" "$(B apparmor-profile-dist)" > "$RUN/aa-base.log" 2>&1
bash "$H/apparmor/check.sh" "$(P bootclockrandomization)" "$(P apparmor-profile-dist)" > "$RUN/aa-head.log" 2>&1
grep -E '^(PASS|FAIL)' "$RUN/aa-head.log" | sed 's/^/    /'
compare_harness "apparmor" "$RUN/aa-base.log" "$RUN/aa-head.log" "$H/apparmor/expected-base-failures.txt"
shellcheck "$H/apparmor/check.sh"
result "$?" "the apparmor harness passes shellcheck"
echo

echo "== live-config-dist (real sudo in a private mount namespace)"
bash "$H/live-config-dist/check.sh" "$(B live-config-dist)" > "$RUN/lcd-base.log" 2>&1
bash "$H/live-config-dist/check.sh" "$(P live-config-dist)" > "$RUN/lcd-head.log" 2>&1
grep -E '^(PASS|FAIL)' "$RUN/lcd-head.log" | sed 's/^/    /'
compare_harness "live-config-dist" "$RUN/lcd-base.log" "$RUN/lcd-head.log" "$H/live-config-dist/expected-base-failures.txt"
for arm in B P; do
    name=base; [ "$arm" = P ] && name=patched
    bash -n "$($arm live-config-dist)/usr/bin/install-host-calamares-wrapper" \
        && bash -n "$($arm live-config-dist)/usr/bin/install-host"
    result "$?" "live-config-dist ($name): the scripts have valid bash syntax"
    (cd "$($arm live-config-dist)" && shellcheck usr/bin/install-host-calamares-wrapper usr/bin/install-host) > "$RUN/lcd-shellcheck-$arm.log" 2>&1
    echo "    shellcheck ($name): $(grep -c '^In ' "$RUN/lcd-shellcheck-$arm.log") findings"
done
[ "$(grep -c '^In ' "$RUN/lcd-shellcheck-P.log")" -le "$(grep -c '^In ' "$RUN/lcd-shellcheck-B.log")" ]
result "$?" "live-config-dist: shellcheck finds nothing new"
shellcheck "$H/live-config-dist/check.sh"
result "$?" "the live-config-dist harness passes shellcheck"
echo

echo "== rads"
bash "$H/rads/check.sh" "$(B rads)" > "$RUN/rads-base.log" 2>&1
bash "$H/rads/check.sh" "$(P rads)" > "$RUN/rads-head.log" 2>&1
grep -E '^(PASS|FAIL)' "$RUN/rads-head.log" | sed 's/^/    /'
compare_harness "rads" "$RUN/rads-base.log" "$RUN/rads-head.log" "$H/rads/expected-base-failures.txt"
shellcheck "$H/rads/check.sh"
result "$?" "the rads harness passes shellcheck"
echo

echo "== swap-file-creator (stand-in for the kernel swap list)"
bash "$H/swap-file-creator/check.sh" "$(B swap-file-creator)" > "$RUN/swap-base.log" 2>&1
bash "$H/swap-file-creator/check.sh" "$(P swap-file-creator)" > "$RUN/swap-head.log" 2>&1
grep -E '^(PASS|FAIL)' "$RUN/swap-head.log" | sed 's/^/    /'
compare_harness "swap-file-creator" "$RUN/swap-base.log" "$RUN/swap-head.log" "$H/swap-file-creator/expected-base-failures.txt"
S=usr/share/swap-file-creator/swap-file-creator
for arm in B P; do
    name=base; [ "$arm" = P ] && name=patched
    bash -n "$($arm swap-file-creator)/$S"
    result "$?" "swap-file-creator ($name): the script has valid bash syntax"
    (cd "$($arm swap-file-creator)" && shellcheck "$S") > "$RUN/swap-shellcheck-$arm.log" 2>&1
    echo "    shellcheck ($name): $(grep -c '^In ' "$RUN/swap-shellcheck-$arm.log") findings"
done
[ "$(grep -c '^In ' "$RUN/swap-shellcheck-P.log")" -le "$(grep -c '^In ' "$RUN/swap-shellcheck-B.log")" ]
result "$?" "swap-file-creator: shellcheck finds nothing new"
shellcheck "$H/swap-file-creator/check.sh"
result "$?" "the swap-file-creator harness passes shellcheck"
echo

if [ "$failures" = 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$failures checks failed"
fi
exit "$((failures > 0))"
