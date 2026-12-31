#!/bin/bash
# Checks the patch series of this directory.
#
# For every repository the script clones the recorded base commit, applies the
# patches with git am --committer-date-is-author-date and compares every commit
# hash and tree with trees.json. Repositories without patches must still be at
# their base commit. Then it runs the check of every fix twice: on the base tree,
# where exactly the checks listed in harnesses/<name>/expected-base-failures.txt
# must fail, and on the patched tree, where all checks must pass.
#
# Settings (environment):
#   REPOS_DIR     required. Clones of the repositories, one directory each, named
#                 as in trees.json. The clones need the base commits.
#   QUBES_PYTHON  a Python 3 with PyQt6 and without PyQt5, for the livecheck and
#                 backlight-tool-dist checks. If the default python3 has none, the
#                 script installs PyQt6 into a temporary virtual environment with
#                 pip.
# Needs git, jq, bash, shellcheck, apparmor_parser, dpkg-buildpackage, root,
# unshare, setpriv, systemd-tmpfiles, xdg-open, xdg-mime and file, and
# fs.protected_symlinks=1. The checks that change mounts run in a private mount
# namespace. The script changes nothing outside its temporary directory, which
# it removes at the end.

OUT="$(cd "$(dirname "$0")" && pwd)"
[ -n "${REPOS_DIR:-}" ] || { echo "REPOS_DIR is not set"; exit 2; }
REPOS_DIR="$(cd "$REPOS_DIR" && pwd)" || exit 2
export TMPDIR="${TMPDIR:-/tmp}"
export GIT_NO_LAZY_FETCH=1
RUN="$(mktemp -d "$TMPDIR/verify-patches.XXXXXX")"
chmod 755 "$RUN"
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

for tool in git jq bash shellcheck apparmor_parser dpkg-buildpackage unshare setpriv systemd-tmpfiles xdg-open xdg-mime file; do
    command -v "$tool" > /dev/null || { echo "missing tool: $tool"; exit 2; }
done
[ "$(id -u)" = 0 ] || { echo "the checks need root"; exit 2; }
[ "$(sysctl -n fs.protected_symlinks)" = 1 ] || { echo "fs.protected_symlinks must be 1"; exit 2; }

PY="${QUBES_PYTHON:-python3}"
if ! "$PY" -c 'import PyQt6.QtWidgets' 2> /dev/null || "$PY" -c 'import PyQt5' 2> /dev/null; then
    python3 -m venv "$RUN/venv" && "$RUN/venv/bin/pip" install --quiet PyQt6 || exit 2
    PY="$RUN/venv/bin/python"
fi

echo "git: $(git --version)"
echo "python: $("$PY" --version)"
echo "PyQt6: $("$PY" -c 'from PyQt6.QtCore import PYQT_VERSION_STR as v; print(v)')"
echo "bash: ${BASH_VERSION}"
echo "shellcheck: $(shellcheck --version | sed -n 2p)"
echo "apparmor_parser: $(apparmor_parser --version | head -n 1)"
echo "xdg-utils: $(xdg-open --version)"
echo "debhelper: $(dpkg-query -W -f='${Version}' debhelper)"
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
        git clone -q --no-hardlinks "$head" "$RUN/base-$repo"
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

# The checks of a harness must fail exactly as listed on the base tree and not
# at all on the patched tree.
compare_harness() {   # LABEL BASE-LOG HEAD-LOG EXPECTED
    local label=$1 base_log=$2 head_log=$3 expected=$4
    grep '^FAIL' "$base_log" | sort > "$RUN/base-fails.txt"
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

# Runs the check of one harness on the base and the patched checkouts.
run_harness() {   # NAME LABEL -- BASE-ARGS... -- PATCHED-ARGS...
    local name=$1 label=$2
    shift 2
    local -a base_args=() head_args=()
    while [ "$1" != -- ]; do base_args+=("$1"); shift; done
    shift
    head_args=("$@")
    bash "$H/$name/check.sh" "${base_args[@]}" > "$RUN/$name-base.log" 2>&1
    bash "$H/$name/check.sh" "${head_args[@]}" > "$RUN/$name-head.log" 2>&1
    grep -E '^(PASS|FAIL)' "$RUN/$name-head.log" | sed 's/^/    /'
    compare_harness "$label" "$RUN/$name-base.log" "$RUN/$name-head.log" "$H/$name/expected-base-failures.txt"
}

echo "== desktop-config-dist (real scripts, real PyQt6 offscreen, private mount namespace)"
export PYTHON_QT6="$PY"
run_harness desktop-config-dist desktop-config-dist "$(B desktop-config-dist)" -- "$(P desktop-config-dist)"
echo

echo "== open-link-confirmation (real xdg-open and xdg-mime, private mount namespace)"
run_harness open-link-confirmation open-link-confirmation "$(B open-link-confirmation)" -- "$(P open-link-confirmation)"
echo

echo "== tb-default-browser"
run_harness tb-default-browser tb-default-browser "$(B tb-default-browser)" -- "$(P tb-default-browser)"
echo

echo "== setup-dist (package build)"
run_harness setup-dist setup-dist "$(B setup-dist)" -- "$(P setup-dist)"
echo

echo "== initializer-dist (real 75_growfs, private mount namespace)"
run_harness initializer-dist initializer-dist "$(B initializer-dist)" -- "$(P initializer-dist)"
echo

echo "== kicksecure-welcome-page"
run_harness kicksecure-welcome-page kicksecure-welcome-page "$(B kicksecure-welcome-page)" -- "$(P kicksecure-welcome-page)"
echo

echo "== apparmor-profile-torbrowser and apparmor-profile-thunderbird (apparmor_parser, package build)"
run_harness apparmor apparmor \
    "$(B apparmor-profile-torbrowser)" "$(B apparmor-profile-thunderbird)" -- \
    "$(P apparmor-profile-torbrowser)" "$(P apparmor-profile-thunderbird)"
echo

echo "== shell syntax and shellcheck"
for repo in desktop-config-dist open-link-confirmation tb-default-browser initializer-dist; do
    for arm in B P; do
        name=base; [ "$arm" = P ] && name=patched
        case "$repo" in
            desktop-config-dist) files="usr/bin/backlight-tool-dist-agent usr/bin/backlight-tool-dist-handler";;
            open-link-confirmation) files="usr/libexec/open-link-confirmation/open-link-confirmation";;
            tb-default-browser) files="usr/bin/whichbrowser";;
            initializer-dist) files="usr/libexec/initializer-dist/75_growfs";;
        esac
        # shellcheck disable=SC2086
        (cd "$($arm $repo)" && bash -n $files)
        result "$?" "$repo ($name): the scripts have valid bash syntax"
        # shellcheck disable=SC2086
        (cd "$($arm $repo)" && shellcheck -x -e SC1090,SC1091 $files) > "$RUN/shellcheck-$repo-$arm.log" 2>&1
        echo "    shellcheck ($name): $(grep -c '^In ' "$RUN/shellcheck-$repo-$arm.log") findings"
    done
    [ "$(grep -c '^In ' "$RUN/shellcheck-$repo-P.log")" -le "$(grep -c '^In ' "$RUN/shellcheck-$repo-B.log")" ]
    result "$?" "$repo: shellcheck finds nothing new"
done
for arm in B P; do
    name=base; [ "$arm" = P ] && name=patched
    "$PY" -m py_compile "$($arm desktop-config-dist)"/usr/lib/python3/dist-packages/livecheck/livecheck.py \
        "$($arm desktop-config-dist)"/usr/lib/python3/dist-packages/backlight_tool_dist/backlight_tool_dist.py
    result "$?" "desktop-config-dist ($name): the Python files compile"
done
for name in desktop-config-dist open-link-confirmation tb-default-browser setup-dist initializer-dist kicksecure-welcome-page apparmor; do
    shellcheck "$H/$name"/check.sh
    result "$?" "the $name harness passes shellcheck"
done
echo

if [ "$failures" = 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$failures checks failed"
fi
exit "$((failures > 0))"
