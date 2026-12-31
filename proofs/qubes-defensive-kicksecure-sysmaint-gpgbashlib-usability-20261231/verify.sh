#!/bin/bash
# Checks the patch series of this directory.
#
# For every repository the script clones the recorded base commit, applies the
# patches with git am --committer-date-is-author-date and compares every commit
# and every tree with trees.json. Then it runs the
# checks of the fixes of each repository twice: on the base tree, where exactly
# the checks listed in harnesses/<repo>/expected-base-failures.txt must fail, and
# on the patched tree, where everything must pass. It also checks the shell and
# Python syntax of the changed files, compares the shellcheck findings of the base
# and the patched tree, runs the unit tests that gpg-bash-lib has in its tree, and
# builds dist-installer-cli-standalone from the base and the patched installer and
# checks the functions of both results.
#
# Settings (environment):
#   REPOS_DIR  clones of the repositories of trees.json and of helper-scripts
#              (required). The clones need the base commits.
# The shellcheck comparison leaves out SC1090 and SC1091, which are about files that
# the scripts source, and SC2034, because the variables of gpg-bash-lib are read by
# the scripts that source it.
# Needs git, jq, gpg, shellcheck, python3 (with yaml), openssl, curl, awk,
# timeout and update-alternatives. When faketime and safe-rm are missing it
# downloads their packages with apt-get download into its temporary directory and
# unpacks them there, and it skips the unit tests of gpg-bash-lib when that
# fails. It changes nothing outside its temporary directory, which it removes at
# the end.

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${REPOS_DIR:?set REPOS_DIR to the directory with the clones of the repositories}"
HELPER_COMMIT=12ff2169266561e0eb205faa2ad4c87365b5ed69
export TMPDIR="${TMPDIR:-/tmp}"
export GIT_NO_LAZY_FETCH=1
RUN="$(mktemp -d "$TMPDIR/verify-kicksecure-fixes.XXXXXX")"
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

echo "git: $(git --version)"
echo "jq: $(jq --version)"
echo "gpg: $(gpg --version | head -n 1)"
echo "bash: ${BASH_VERSION}"
echo "shellcheck: $(shellcheck --version | sed -n 2p)"
echo "python3: $(python3 --version)"
echo "curl: $(curl --version | head -n 1)"
echo "openssl: $(openssl version)"
echo "update-alternatives: $(update-alternatives --version | head -n 1)"
echo

REPOS=(user-sysmaint-split gpg-bash-lib usability-misc tor-control-panel repository-dist anon-apt-sources-list msgcollector)

check_series_metadata() {   # REPO CLONE-DIR
    local repo=$1 head=$2 base bad=0 i total
    local -a commits
    base=$(field "$repo" base_commit)
    git -C "$head" rev-list --reverse "$base..HEAD" > "$RUN/commits-$repo.txt"
    mapfile -t commits < "$RUN/commits-$repo.txt"
    total=$(field "$repo" commits | jq length)
    [ "${#commits[@]}" = "$total" ]
    result "$?" "$repo: the series has ${#commits[@]} commits as recorded"
    for ((i = 0; i < ${#commits[@]}; i++)); do
        [ "$(git -C "$head" rev-parse "${commits[$i]}^{tree}")" = \
          "$(tj --arg r "$repo" ".[] | select(.repo == \$r) | .commits[$i].tree")" ] || bad=$((bad + 1))
    done
    [ "$bad" = 0 ]
    result "$?" "$repo: every commit has the recorded tree"
    bad=0
    for ((i = 0; i < ${#commits[@]}; i++)); do
        [ "${commits[$i]}" = \
          "$(tj --arg r "$repo" ".[] | select(.repo == \$r) | .commits[$i].commit")" ] || bad=$((bad + 1))
    done
    [ "$bad" = 0 ] && [ "$(git -C "$head" rev-parse HEAD)" = "$(field "$repo" head_commit)" ]
    result "$?" "$repo: every commit has the recorded commit hash"
    [ "$(git -C "$head" rev-parse 'HEAD^{tree}')" = "$(field "$repo" head_tree)" ]
    result "$?" "$repo: the patched tree matches the recorded head tree"
    [ "$(git -C "$head" log --format='%an <%ae>|%cn <%ce>' "$base..HEAD" | sort -u)" = \
      "$ID_NAME <$ID_EMAIL>|$ID_NAME <$ID_EMAIL>" ]
    result "$?" "$repo: author and committer of every commit are $ID_NAME"
    [ "$(git -C "$head" log --format=%B "$base..HEAD" | grep -ciE '^(co-authored-by|signed-off-by):')" = 0 ]
    result "$?" "$repo: no Co-authored-by or Signed-off-by trailer"
    [ "$(git -C "$head" log --format=%s "$base..HEAD" | grep -c '.\{61,\}')" = 0 ]
    result "$?" "$repo: no subject is longer than 60 characters"
    [ "$(git -C "$head" log --format=%B "$base..HEAD" | grep -c '.\{73,\}')" = 0 ]
    result "$?" "$repo: no line of a commit message is longer than 72 characters"
    [ "$(git -C "$head" diff --check "$base" HEAD | wc -l)" = 0 ]
    result "$?" "$repo: git diff --check finds no whitespace error"
}

setup_repo() {   # REPO
    local repo=$1 head base i
    local -a commits reversed=()
    head="$RUN/head-$repo"
    base=$(field "$repo" base_commit)
    git clone -q --no-hardlinks "$REPOS_DIR/$repo" "$head" || return 1
    git -C "$head" checkout -q "$base" || return 1
    [ "$(git -C "$head" rev-parse 'HEAD^{tree}')" = "$(field "$repo" base_tree)" ]
    result "$?" "$repo: the base commit has the recorded tree"

    git -C "$head" am -q --committer-date-is-author-date "$OUT"/patches/"$repo"/*.patch
    result "$?" "$repo: the patches apply to the base commit"
    check_series_metadata "$repo" "$head"

    mapfile -t commits < "$RUN/commits-$repo.txt"
    for ((i = ${#commits[@]} - 1; i >= 0; i--)); do
        reversed+=("${commits[$i]}")
    done
    git -C "$head" revert --no-commit "${reversed[@]}" > /dev/null 2>&1
    git -C "$head" diff --quiet "$base" --
    result "$?" "$repo: reverting the whole series restores the base tree"
    git -C "$head" revert --quit > /dev/null 2>&1
    git -C "$head" reset -q --hard HEAD

    git clone -q "$head" "$RUN/base-$repo" || return 1
    git -C "$RUN/base-$repo" checkout -q "$base"
}

for repo in "${REPOS[@]}"; do
    setup_repo "$repo"
done
wizard_base=$(field anon-connection-wizard base_commit)
[ "$(git -C "$REPOS_DIR/anon-connection-wizard" rev-parse HEAD)" = "$wizard_base" ] \
    && [ "$(git -C "$REPOS_DIR/anon-connection-wizard" rev-parse 'HEAD^{tree}')" = "$(field anon-connection-wizard base_tree)" ]
result "$?" "anon-connection-wizard: the clone is at the recorded commit and tree (no patch: tor-control-panel has the code)"
[ "$(git -C "$REPOS_DIR/helper-scripts" rev-parse HEAD)" = "$HELPER_COMMIT" ]
result "$?" "helper-scripts: the clone is at $HELPER_COMMIT, which the harnesses source"
echo

# --- tools of gpg-bash-lib: safe-rm and faketime

TOOLS="$RUN/tools"
mkdir -p "$TOOLS/bin" "$TOOLS/root" "$TOOLS/dl"
provision_tools() {
    if command -v faketime > /dev/null && command -v safe-rm > /dev/null; then
        return 0
    fi
    (cd "$TOOLS/dl" && apt-get download faketime libfaketime safe-rm > /dev/null 2>&1) || return 1
    local deb
    for deb in "$TOOLS"/dl/*.deb; do
        dpkg -x "$deb" "$TOOLS/root" || return 1
    done
    cp "$TOOLS/root/usr/bin/safe-rm" "$TOOLS/bin/safe-rm"
    cat > "$TOOLS/bin/faketime" <<EOF
#!/bin/sh
[ "\$1" = -f ] || exit 2
spec=\$2
shift 2
LD_PRELOAD=$TOOLS/root/usr/lib/x86_64-linux-gnu/faketime/libfaketime.so.1 FAKETIME="\$spec" exec "\$@"
EOF
    chmod +x "$TOOLS/bin/faketime"
}
if provision_tools; then
    unit_tests=yes
    echo "tools: faketime and safe-rm are available"
else
    unit_tests=no
    echo "tools: faketime or safe-rm cannot be installed here, the unit tests of gpg-bash-lib are skipped"
fi
export PATH="$TOOLS/bin:$PATH"
echo

# --- harnesses

failed_checks() {   # LOG
    grep '^FAIL' "$1" | sort
}

# The checks of a harness must fail exactly as listed on the base tree and not
# at all on the patched tree.
compare_harness() {   # LABEL BASE-LOG HEAD-LOG HEAD-RC EXPECTED
    local label=$1 base_log=$2 head_log=$3 head_rc=$4 expected=$5
    failed_checks "$base_log" > "$RUN/base-fails.txt"
    sort "$expected" > "$RUN/expected-fails.txt"
    cmp -s "$RUN/base-fails.txt" "$RUN/expected-fails.txt"
    result "$?" "$label (base): exactly the expected checks fail ($(wc -l < "$RUN/expected-fails.txt"))"
    sed 's/^/    base: /' "$RUN/base-fails.txt"
    [ "$head_rc" = 0 ] && ! grep -q '^FAIL' "$head_log" && [ "$(grep -c '^PASS' "$head_log")" -gt 0 ]
    result "$?" "$label (patched): every check passes ($(grep -c '^PASS' "$head_log"))"
}

# The arguments of the harness contain @ARM@, which becomes base or head.
run_harness() {   # REPO SCRIPT ARGUMENT...
    local repo=$1 script=$2 arm
    shift 2
    echo "== $repo ($script)"
    for arm in base head; do
        local -a args=()
        local a
        for a in "$@"; do
            args+=("${a//@ARM@/$arm}")
        done
        (cd /tmp && bash "$OUT/harnesses/$repo/$script" "${args[@]}") > "$RUN/h-$repo-$arm.log" 2>&1
        echo "$?" > "$RUN/h-$repo-$arm.rc"
    done
    grep -E '^(PASS|FAIL)' "$RUN/h-$repo-head.log" | sed 's/^/    /'
    compare_harness "$repo" "$RUN/h-$repo-base.log" "$RUN/h-$repo-head.log" "$(cat "$RUN/h-$repo-head.rc")" \
        "$OUT/harnesses/$repo/expected-base-failures.txt"
    shellcheck -x -S warning "$OUT/harnesses/$repo/$script"
    result "$?" "the $repo harness passes shellcheck"
    echo
}

# The standalone installer is generated. Build it from the template of each tree
# with the helper-scripts of REPOS_DIR, and check the functions in the result too.
for arm in base head; do
    (cd "$RUN/$arm-usability-misc" && HELPER_SCRIPTS_PATH="$REPOS_DIR/helper-scripts" \
        ./usr/share/usability-misc/build-dist-installer-cli > "$RUN/build-$arm.log" 2>&1)
    result "$?" "usability-misc ($arm): build-dist-installer-cli runs and shellcheck passes on its result"
    cp "$RUN/$arm-usability-misc/usr/share/usability-misc/dist-installer-cli-standalone" "$RUN/standalone-$arm"
    git -C "$RUN/$arm-usability-misc" checkout -q -- usr/share/usability-misc/dist-installer-cli-standalone
done
echo

R=$RUN
run_harness user-sysmaint-split test-sysmaint.sh "$R/@ARM@-user-sysmaint-split"
run_harness gpg-bash-lib test-gpg-bash-lib.sh "$R/@ARM@-gpg-bash-lib"
run_harness usability-misc test-usability-misc.sh "$R/@ARM@-usability-misc" "$R/@ARM@-anon-apt-sources-list" "$R/standalone-@ARM@"
run_harness tor-control-panel test-tor-control-panel.sh "$R/@ARM@-tor-control-panel"
run_harness repository-dist test-repository-dist.sh "$R/@ARM@-repository-dist" "$REPOS_DIR/helper-scripts"
run_harness anon-apt-sources-list test-anon-apt-sources-list.sh "$R/@ARM@-anon-apt-sources-list"
run_harness msgcollector test-msgcollector.sh "$R/@ARM@-msgcollector" "$REPOS_DIR/helper-scripts"
shellcheck -x -S warning "$OUT/harnesses/lib.sh" "$OUT/harnesses/usability-misc/wcurl" > /dev/null
result "$?" "the shared helpers of the harnesses pass shellcheck"
python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$OUT/harnesses/usability-misc/serve.py"
result "$?" "serve.py has valid Python syntax"
echo

# --- the unit tests in the tree of gpg-bash-lib

echo "== gpg-bash-lib (unit tests in the tree)"
UT=usr/share/gpg-bash-lib/unit-tests
if [ "$unit_tests" = yes ]; then
    # The test key of verification expires on 2020-12-12, which gpg rejects
    # today. The copy that runs here expires in 20 years, nothing else changes.
    git clone -q "$RUN/head-gpg-bash-lib" "$RUN/pre-gpg-bash-lib"
    # The commit ids of the clone are the ones that git am wrote, so take them from its log.
    mapfile -t all_commits < "$RUN/commits-gpg-bash-lib.txt"
    fix_ids=()
    for ((i = ${#all_commits[@]} - 1; i >= 0; i--)); do
        [ "$(tj --arg r gpg-bash-lib ".[] | select(.repo == \$r) | .commits[$i].kind")" = fix ] && fix_ids+=("${all_commits[$i]}")
    done
    git -C "$RUN/pre-gpg-bash-lib" revert --no-commit "${fix_ids[@]}" > /dev/null 2>&1
    result "$?" "gpg-bash-lib: the ${#fix_ids[@]} fix commits revert cleanly and leave the tests"
    run_unit_tests() {   # TREE
        local tree=$1 rc=0
        sed -i 's/^      Expire-Date: 2020-12-12$/      Expire-Date: 20y/' "$tree/$UT/verification"
        (cd "$tree" && bash "$UT/traps_and_shopts") > "$RUN/ut-traps.log" 2>&1 || rc=1
        (cd "$tree" && timeout 250 bash "$UT/verification") > "$RUN/ut-verification.log" 2>&1 || rc=$((rc + 2))
        return "$rc"
    }
    for arm in base pre head; do
        tree="$RUN/$arm-gpg-bash-lib"
        run_unit_tests "$tree"
        rc=$?
        case $arm in
            pre)
                [ "$rc" = 1 ] && grep -q 'ERROR #7' "$RUN/ut-traps.log"
                result "$?" "gpg-bash-lib unit tests (fixes reverted, tests kept): only traps_and_shopts fails, with ERROR #7"
                ;;
            *)
                [ "$rc" = 0 ] && [ "$(grep -c '^PASS!' "$RUN/ut-verification.log")" -ge 4 ]
                result "$?" "gpg-bash-lib unit tests ($arm): traps_and_shopts and the $(grep -c '^PASS!' "$RUN/ut-verification.log") runs of verification pass"
                ;;
        esac
    done
else
    echo "SKIP: faketime is not available"
fi
echo

# --- syntax and shellcheck of the changed files

check_static() {   # REPO
    local repo=$1 base head file first nbase nhead bad=0 total_base=0 total_head=0 count=0
    base="$RUN/base-$repo"
    head="$RUN/head-$repo"
    local -a files
    mapfile -t files < <(git -C "$head" diff --name-only "$(field "$repo" base_commit)" HEAD)
    for file in "${files[@]}"; do
        first=$(head -n 1 "$head/$file")
        case $first in
            '#!/bin/bash'* | '#!/usr/bin/env bash'*)
                bash -n "$head/$file" || bad=$((bad + 1))
                nhead=$(shellcheck -f gcc -e SC1090,SC1091,SC2034 "$head/$file" 2> /dev/null | wc -l)
                nbase=0
                [ -f "$base/$file" ] && nbase=$(shellcheck -f gcc -e SC1090,SC1091,SC2034 "$base/$file" 2> /dev/null | wc -l)
                total_base=$((total_base + nbase))
                total_head=$((total_head + nhead))
                count=$((count + 1))
                if [ "$nhead" -gt "$nbase" ]; then
                    echo "    more shellcheck findings in $file: $nbase -> $nhead"
                    bad=$((bad + 1))
                fi
                ;;
            '#!/usr/bin/python3'* | '#!/usr/bin/env python3'*)
                python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$head/$file" || bad=$((bad + 1))
                count=$((count + 1))
                ;;
        esac
    done
    [ "$bad" = 0 ]
    result "$?" "$repo: $count changed scripts have valid syntax and shellcheck findings $total_base -> $total_head, none added"
}

echo "== syntax and shellcheck"
for repo in "${REPOS[@]}"; do
    check_static "$repo"
done
echo

if [ "$failures" = 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "$failures checks failed"
fi
exit "$((failures > 0))"
