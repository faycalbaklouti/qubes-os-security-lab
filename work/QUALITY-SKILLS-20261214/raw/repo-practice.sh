#!/bin/bash
set -u
R=/srv/qubes-lab/repos
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
show() {
  local f=$1 n=${2:-150}
  [ -f "$f" ] || return 0
  echo "----- FILE $f ($(wc -l <"$f") lines)"
  sed -n "1,${n}p" "$f"
}
for repo in "$@"; do
  d=$R/$repo
  echo
  echo "=================== REPO $repo"
  if [ ! -d "$d/.git" ]; then echo "MISSING"; continue; fi
  cd "$d" || continue
  REF=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null); for c in origin/main origin/master; do [ -n "$REF" ] && break; git rev-parse -q --verify "$c" >/dev/null && REF=$c; done
  echo "origin=$(git remote get-url origin 2>/dev/null) checked_out=$(git rev-parse --abbrev-ref HEAD)"
  echo "default_ref=$REF ($(git log -1 --format='%h %cs' "$REF"))"
  rm -rf /srv/qubes-lab/runs/completion-20261212/QUALITY-SKILLS-20261214/raw/wt; mkdir -p /srv/qubes-lab/runs/completion-20261212/QUALITY-SKILLS-20261214/raw/wt; git archive "$REF" | tar -x -C /srv/qubes-lab/runs/completion-20261212/QUALITY-SKILLS-20261214/raw/wt; cd /srv/qubes-lab/runs/completion-20261212/QUALITY-SKILLS-20261214/raw/wt || continue
  echo "top-level: $(ls -A | tr '\n' ' ')"
  show .gitlab-ci.yml 200
  for f in .github/workflows/*.yml .github/workflows/*.yaml; do show "$f" 80; done
  for f in Makefile Makefile.builder setup.py setup.cfg pyproject.toml tox.ini pylintrc .pylintrc ci/pylintrc mypy.ini .flake8 .coveragerc run-tests run_tests.sh ci/requirements.txt ci/run-tests ci/codecov-wrapper .qubesbuilder dune-project .ocamlformat Cargo.toml; do show "$f" 120; done
  for f in ci/*; do case "$f" in ci/pylintrc|ci/requirements.txt|ci/run-tests|ci/codecov-wrapper) ;; *) [ -f "$f" ] && show "$f" 60;; esac; done
  echo "----- test dirs:"; find . -type d \( -iname 'test' -o -iname 'tests' -o -iname '*_test*' -o -iname 'test_*' \) -print 2>/dev/null | head -20
  echo "----- test files sample:"; git -C "$d" ls-tree -r --name-only "$REF" | grep -Ei '(^|/)(test_[^/]*\.py|tests?/[^/]+\.(py|c|sh|ml)|[^/]*_test\.(c|py|ml))$' | head -15
  echo "----- recent subjects (no merges):"; git -C "$d" log "$REF" --no-merges -25 --format='%h %cs %an | %s'
  echo "----- subject length over last 300 (min/median/p90/max):"
  git -C "$d" log "$REF" --no-merges -300 --format='%s' | awk '{print length}' | sort -n | awk '{a[NR]=$1} END{if(NR) print a[1], a[int(NR/2)+1], a[int(NR*0.9)], a[NR]}'
  echo "----- subject prefix forms over last 300:"
  git -C "$d" log "$REF" --no-merges -300 --format='%s' | sed -nE 's/^([A-Za-z0-9_.\/{},+-]+): .*/\1/p' | sort | uniq -c | sort -rn | head -12
  echo "prefixed=$(git -C "$d" log "$REF" --no-merges -300 --format='%s' | grep -cE '^[A-Za-z0-9_./{},+-]+: ') of $(git -C "$d" log "$REF" --no-merges -300 --format='%s' | wc -l)"
  echo "----- trailers over last 300: SoB=$(git -C "$d" log "$REF" --no-merges -300 --format='%B' | grep -c '^Signed-off-by:') Fixes-qi=$(git -C "$d" log "$REF" --no-merges -300 --format='%B' | grep -cE '^Fixes:? QubesOS/qubes-issues#') Fixes-any=$(git -C "$d" log "$REF" --no-merges -300 --format='%B' | grep -ciE '^(fixes|closes)[: ]') Related=$(git -C "$d" log "$REF" --no-merges -300 --format='%B' | grep -ciE '^(related|see):? ') Co-authored=$(git -C "$d" log "$REF" --no-merges -300 --format='%B' | grep -ci '^Co-authored-by:')"
  echo "----- top authors over last 300:"; git -C "$d" log "$REF" --no-merges -300 --format='%an' | sort | uniq -c | sort -rn | head -6
  echo "----- sample full messages (3 most recent non-merge commits with a body, by a maintainer):"
  n=0
  for h in $(git -C "$d" log "$REF" --no-merges -80 --format='%h' --author='marmarek\|Marek\|Ben Grande\|ben-grande\|Marta\|marmarta\|Demi\|Rafał\|Frédéric\|Pierre\|Hannes\|HW42\|Simon' 2>/dev/null); do
    body=$(git -C "$d" log -1 --format='%b' "$h" | sed '/^\s*$/d' | wc -l)
    if [ "$body" -ge 2 ]; then echo ">>> $(git -C "$d" log -1 --format='%h %an' "$h")"; git -C "$d" log -1 --format='%B' "$h" | sed -n '1,25p'; n=$((n+1)); fi
    [ $n -ge 3 ] && break
  done
done
rm -rf /srv/qubes-lab/runs/completion-20261212/QUALITY-SKILLS-20261214/raw/wt
