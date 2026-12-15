
set -u
cd /srv/lanes/RESUBMIT-CODE-core-admin/work/qubes-core-admin
git tag -l 'v4.3.5*' | tr '\n' ' '; echo
git log --oneline v4.3.53..origin/release4.3 | cat
echo "== spec Requires diff v4.3.53..release4.3"
git diff v4.3.53 origin/release4.3 -- rpm_spec/core-dom0.spec.in | grep -E '^[+-](Requires|BuildRequires|Conflicts)' || echo "(no dependency change)"
echo "== PROTECTED_TAG_PREFIXES on release4.3 / v4.3.53"
git show origin/release4.3:qubes/ext/admin.py | grep -n 'PROTECTED_TAG_PREFIXES' | head -3
git show v4.3.53:qubes/ext/admin.py | grep -n 'PROTECTED_TAG_PREFIXES\|startswith' | head -5
for base in origin/release4.3 v4.3.53; do
  for n in 1000 1032 1029; do
    wt=$(mktemp -d /var/tmp/rcca-pick.XXXXXX)
    git worktree add -q --detach "$wt" "$base" 2>/dev/null
    if out=$(cd "$wt" && git -c user.name=x -c user.email=x@x cherry-pick --no-commit rcca/$n 2>&1); then
      echo "PICK $n onto $base: clean; non-test diff identical to main commit: $(cd "$wt" && git diff --cached -- qubes ':!qubes/tests' | grep -E '^[+-]' | grep -v -E '^(\+\+\+|---)' | sha256sum | cut -c1-12) vs $(git diff rcca/$n~1 rcca/$n -- qubes ':!qubes/tests' | grep -E '^[+-]' | grep -v -E '^(\+\+\+|---)' | sha256sum | cut -c1-12)"
    else
      echo "PICK $n onto $base: CONFLICT: $(cd "$wt" && git status --short | grep -E '^(UU|AA|DU|UD)' | tr '\n' ' ')"
    fi
    git worktree remove --force "$wt" 2>/dev/null
  done
done
git worktree prune
