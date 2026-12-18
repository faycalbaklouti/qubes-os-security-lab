#!/bin/bash
set -u
export GIT_LFS_SKIP_SMUDGE=1
S=/srv/lanes/DOCS-ADV-01-A2/scratch-check
W=/srv/lanes/DOCS-ADV-01-A2/work2
GHMAIN=$(git ls-remote https://github.com/faycalbaklouti/qubes-os-security-lab refs/heads/main | cut -f1)
echo "date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "host: $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "GitHub main (git ls-remote): $GHMAIN"
test -e "$S" && { echo "scratch dir exists, stopping"; exit 2; }
trap 'cd / && rm -rf "$S"' EXIT
git clone -q --no-checkout /srv/lanes/DOCS-ADV-01-A2/tracker "$S"
cd "$S"
git checkout -q --detach "$GHMAIN" || exit 3
echo "scratch HEAD: $(git rev-parse HEAD)"
run() {
  echo
  echo "== $1"
  if [ -n "$2" ]; then
    echo "patch: $2 (sha256 $(sha256sum "$2" | cut -c1-64))"
    git apply --check "$2" && git apply "$2" || { echo "apply failed"; return; }
  fi
  git add -A
  echo "staged: $(git diff --cached --name-only | wc -l) files"
  python3 verification/maintainer-triage/check_index.py; echo "check_index.py exit code: $?"
  git reset -q --hard HEAD
}
run "GitHub main, no patch" ""
run "GitHub main + previous docs.patch (the one the gate refused)" "$W/docs.patch.prev"
run "GitHub main + new docs.patch" "$W/docs.patch"
cd / && rm -rf "$S"
echo
echo "scratch clone removed: $(test -e "$S" && echo no || echo yes)"
