#!/bin/bash
# Rebuilds the patched tree from the base commit, runs the unit tests on the
# base tree with the test patches only and on the patched tree, and checks
# the changed files with the shell and Python checks.  Needs QUBES_REPOS_DIR
# to point at a directory that holds a clone of qubes-core-agent-linux.
# Prints PASS or FAIL lines and exits non-zero if any check failed.

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-startapp-xdg.XXXXXX)"
trap 'rm -rf -- "$RUN"' EXIT

export GIT_AUTHOR_NAME=faycalbaklouti
export GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME
export GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_CONFIG_SYSTEM=/dev/null
export PYTHONDONTWRITEBYTECODE=1

REPO=qubes-core-agent-linux
TESTS=(qubesagent.test_xdg qubesagent.test_startapp qubesagent.test_qubes_open)
failures=0

result() {   # EXIT-STATUS MESSAGE
    if [ "$1" = 0 ]; then
        echo "PASS: $2"
    else
        echo "FAIL: $2"
        failures=$((failures + 1))
    fi
}

tree_field() {   # FIELD
    awk -v repo="$REPO" -v field="$1" '
        $0 ~ "\"repo\": \"" repo "\"" { found = 1 }
        found && $0 ~ "\"" field "\":" { gsub(/[",]/, "", $2); print $2; exit }
    ' "$OUT/trees.json"
}

python3 --version
echo "pidwait: $(pidwait --version)"
echo "shellcheck: $(shellcheck --version | sed -n 's/^version: //p')"
echo "git: $(git --version)"
echo

# ---- rebuild the base and patched trees ----

base=$(tree_field base_commit)
clone=$RUN/patched
git clone -q --no-hardlinks "$REPOS_DIR/$REPO" "$clone"
git -C "$clone" checkout -q "$base"
[ "$(git -C "$clone" rev-parse 'HEAD^{tree}')" = "$(tree_field base_tree)" ]
result "$?" "base commit has the recorded tree"

git -C "$clone" am -q "$OUT"/patches/"$REPO"/*.patch
result "$?" "the patches apply to the base commit"
[ "$(git -C "$clone" rev-parse 'HEAD^{tree}')" = "$(tree_field patched_tree)" ]
result "$?" "the patched tree matches the recorded tree"

n=$(find "$OUT/patches/$REPO" -name '*.patch' | wc -l)
git -C "$clone" revert --no-commit "HEAD~$n..HEAD" > /dev/null 2>&1
git -C "$clone" diff --quiet "$base" --
result "$?" "reverting the patches restores the base tree"
git -C "$clone" revert --abort > /dev/null 2>&1
git -C "$clone" reset -q --hard HEAD

bad=$(git -C "$clone" log --format=%B "$base..HEAD" | grep -ci 'co-authored-by')
[ "$bad" = 0 ]
result "$?" "no Co-authored-by trailer"
bad=$(git -C "$clone" log --format='%an <%ae>' "$base..HEAD" | sort -u)
[ "$bad" = "$GIT_AUTHOR_NAME <$GIT_AUTHOR_EMAIL>" ]
result "$?" "every patch is authored by $GIT_AUTHOR_NAME"

# fix commits come first, then the commits that only add tests
seen_test=0
order_ok=0
for c in $(git -C "$clone" rev-list --reverse "$base..HEAD"); do
    if git -C "$clone" diff-tree --no-commit-id --name-only -r "$c" | grep -qv 'qubesagent/test_\|rpm_spec/'; then
        [ "$seen_test" = 0 ] || order_ok=1
    else
        seen_test=1
    fi
done
[ "$order_ok" = 0 ] && [ "$seen_test" = 1 ]
result "$?" "every fix commit comes before the commits that only add tests"
echo

# ---- unit tests ----

run_tests() {   # TREE LOG
    (cd "$1" && python3 -m unittest -v "${TESTS[@]}" > "$2" 2>&1)
}

echo "== unit tests, base tree with the test patches only =="
git clone -q --no-hardlinks "$REPOS_DIR/$REPO" "$RUN/base"
git -C "$RUN/base" checkout -q "$base"
git -C "$RUN/base" am -q "$OUT"/patches/"$REPO"/000[5-7]*.patch
result "$?" "the test patches apply to the base commit alone"
run_tests "$RUN/base" "$RUN/base.log"
rc=$?
grep -E '^test_.* \.\.\. ok$' "$RUN/base.log" | sed -e 's/ (.*//' -e 's/^/    passes on base: /'
grep -E '^(FAIL|ERROR): ' "$RUN/base.log" | sed -e 's/^/    fails on base: /' -e 's/: / /2'
grep -E '^(FAIL|ERROR): ' "$RUN/base.log" | sort > "$RUN/base.fails"
sort "$OUT/harnesses/expected-base-failures.txt" > "$RUN/base.want"
[ "$rc" != 0 ] && cmp -s "$RUN/base.fails" "$RUN/base.want"
result "$?" "base: exactly the expected $(wc -l < "$RUN/base.want") tests fail"
echo

echo "== unit tests, patched tree =="
run_tests "$clone" "$RUN/patched.log"
rc=$?
grep -E '^test_.* \.\.\. ok$' "$RUN/patched.log" | sed -e 's/ (.*//' -e 's/^/    passes: /'
grep -E '^(FAIL|ERROR|Ran|OK)' "$RUN/patched.log" | sed 's/^/    /'
[ "$rc" = 0 ] && grep -q '^OK$' "$RUN/patched.log"
result "$?" "patched: all tests pass"
[ -z "$(git -C "$clone" status --porcelain)" ]
result "$?" "the tests leave the tree clean"
echo

# ---- shell and Python checks ----

echo "== static checks =="
sh -n "$clone/qubes-rpc/qubes-open"
result "$?" "qubes-open passes sh -n"
before=$(git -C "$RUN/base" show "$base:qubes-rpc/qubes-open" | shellcheck -e SC1117 -S warning -f gcc - | grep -c .)
after=$(shellcheck -e SC1117 -S warning -f gcc "$clone/qubes-rpc/qubes-open" | grep -c .)
[ "$after" -le "$before" ]
result "$?" "qubes-open: shellcheck warnings $before -> $after, none added"
for f in qubes-rpc/qubes.StartApp qubesagent/xdg.py qubesagent/test_startapp.py \
         qubesagent/test_qubes_open.py qubesagent/test_xdg.py; do
    python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read(), sys.argv[1])' "$clone/$f"
    result "$?" "$f parses"
done
shellcheck -x "$OUT/verify.sh"
result "$?" "verify.sh is clean under shellcheck"
echo

if [ "$failures" = 0 ]; then
    echo "all checks passed"
else
    echo "$failures checks failed"
fi
exit "$((failures > 0))"
