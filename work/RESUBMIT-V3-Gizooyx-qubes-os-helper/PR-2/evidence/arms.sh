#!/bin/bash
# Unit-test arms for Gizooyx/qubes-os-helper#2: run from the repository root with the branch checked out.
set -u
BASE=${BASE:-main}
FIX=$(git rev-parse HEAD~1)
TST=$(git rev-parse HEAD)
run() { python3 -m pytest tests/ -q -p no:cacheprovider 2>&1 | grep -E '^FAILED|passed|failed'; }
one() { python3 -m pytest -q -p no:cacheprovider "tests/test_core.py::$1" 2>&1 | tail -1 | sed 's/ in .*//'; }
echo "run at $(date -u +%FT%TZ): python3 $(python3 -c 'import platform; print(platform.python_version())'), $(python3 -m pytest --version 2>&1), $(tar --version | head -1), $(bash --version | head -1)"
echo "base $(git rev-parse "$BASE"); fix commit $FIX; tests commit $TST; final tree $(git rev-parse "$TST^{tree}")"
for c in "$(git rev-parse "$BASE")" "$FIX" "$TST"; do
    git checkout -q "$c"
    echo "== pytest tests/ -q at $(git rev-parse --short HEAD) ($(git log -1 --format=%s)), $(git status --porcelain | wc -l) uncommitted"
    python3 -m pytest tests/ -q -p no:cacheprovider 2>&1 | tail -1
done
git checkout -q "$TST"
echo "== arm 1 (base): base core.py with the new tests"
git show "$BASE:qubes_helper/core.py" > qubes_helper/core.py
run
echo "   truncated-archive test, 20 runs:"
for i in $(seq 20); do one TestSafeRemoteTarExtractScript::test_symlink_in_a_truncated_archive_is_not_extracted; done | sort | uniq -c
git checkout -q -- qubes_helper/core.py
echo "== arm 2 (fix): branch head"
run
echo "   truncated-archive test, 20 runs:"
for i in $(seq 20); do one TestSafeRemoteTarExtractScript::test_symlink_in_a_truncated_archive_is_not_extracted; done | sort | uniq -c
echo "== arm 3 (reverted): git revert --no-commit $(git rev-parse --short "$FIX"), new tests kept"
git revert --no-commit "$FIX" >/dev/null && git diff --cached --stat | tail -1
run
git revert --abort
echo "== partial reverts, one part of the fix undone at a time (scratch edits of core.py, restored after each)"
partial() {
    local name=$1; shift
    sed -i "$@" qubes_helper/core.py
    if git diff --quiet -- qubes_helper/core.py; then echo "-- $name: sed changed nothing, arm invalid"; return; fi
    echo "-- $name: $(git diff --numstat -- qubes_helper/core.py | cut -f1,2 | tr '\t' '/') lines"
    run
    git checkout -q -- qubes_helper/core.py
}
partial "name-only (extract every member again)" -e 's/ --no-unquote -C {_shquote(local_dest_dir)} -- {_shquote(remote_name)}/ -C {_shquote(local_dest_dir)}/'
partial "listing-first (check inside the if condition again)" -e '/^NOT_PLAIN=\$(tar tvzf/d' -e "s/^if \[ -n \"\$NOT_PLAIN\" \]; then/if tar tvzf \"\$TMP\" | cut -c1 | grep -qv '^[-d]'; then/"
partial "allow-list (refuse symlinks only)" -e "s/tr -d 'd\\\\\\\\n-'/tr -cd 'l'/"
partial "formula-names (keep every name from a qube again)" -e 's/^    if untrusted:$/    if False:/'
echo "   worktree after the arms: $(git status --porcelain | wc -l) changes, HEAD $(git rev-parse --short HEAD)"
