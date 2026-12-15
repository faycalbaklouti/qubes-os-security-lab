#!/bin/bash
# Three arms (C4.2) plus one partial revert per hunk, run on the working
# tree of work/repo.
set -u
W=/srv/lanes/RESUBMIT-CODE-Gizooyx-qubes-os-helper/work
NEW=(
  "tests/test_core.py::TestFormulaScanSnippet::test_detect_formulas_skips_salt_special_names"
  "tests/test_core.py::TestSafeRemoteTarExtractScript::test_only_the_requested_name_is_extracted"
  "tests/test_core.py::TestSafeRemoteTarExtractScript::test_hard_link_to_a_file_in_the_destination_is_rejected"
  "tests/test_core.py::TestSafeRemoteTarExtractScript::test_truncated_archive_with_symlink_is_rejected"
)
py() { python3 -m pytest -q -p no:cacheprovider "$@" 2>&1 | grep -E "passed|failed|^FAILED|error" ; }
cd "$W/repo"
echo "HEAD $(git rev-parse --short HEAD) tree $(git rev-parse HEAD^{tree}) worktree-dirty=$(git status --porcelain | wc -l)"
echo "== arm 2: fix, full suite"; py tests/
rm -rf "$W/arms"; mkdir -p "$W/arms"
git worktree prune
git worktree add -q --detach "$W/arms/base" origin/main
cp tests/test_core.py "$W/arms/base/tests/test_core.py"
echo "== arm 1: main's core.py with the new tests"; (cd "$W/arms/base" && py "${NEW[@]}")
cp -r "$W/repo" "$W/arms/revert" && rm -rf "$W/arms/revert/.git"
cp "$W/arms/base/qubes_helper/core.py" "$W/arms/revert/qubes_helper/core.py"
echo "== arm 3: fix reverted (main's core.py), branch tests, full suite"; (cd "$W/arms/revert" && py tests/)
partial() {
  local name=$1 old=$2 new=$3
  cp -r "$W/repo" "$W/arms/$name" && rm -rf "$W/arms/$name/.git"
  python3 - "$W/arms/$name/qubes_helper/core.py" "$old" "$new" <<'PY'
import sys
p, old, new = sys.argv[1:]
s = open(p).read()
assert s.count(old) == 1, old
open(p, "w").write(s.replace(old, new))
PY
  echo "== partial revert: $name"; (cd "$W/arms/$name" && py tests/)
}
partial name-only ' --no-unquote -C {_shquote(local_dest_dir)} -- {_shquote(remote_name)}' ' -C {_shquote(local_dest_dir)}'
partial listing-first $'TYPES=$(tar tvzf "$TMP" | cut -c1)\nif grep -qv \'^[-d]\' <<<"$TYPES"; then' $'if tar tvzf "$TMP" | cut -c1 | grep -qv \'^[-d]\'; then'
partial allow-list "grep -qv '^[-d]'" "grep -q '^l'"
partial formula-names 'if FORMULA_NAME_RE.match(l.strip())})' 'if l.strip()})'
