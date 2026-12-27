#!/bin/bash
set -uo pipefail
LAB=/srv/qubes-lab
REPOS="$LAB/repos"
OUT="$LAB/reports/static"
mkdir -p "$OUT"

echo "=== REPO INVENTORY ===" > "$OUT/inventory.txt"
for d in "$REPOS"/*; do
  [ -d "$d" ] || continue
  name=$(basename "$d")
  sha=$(git -C "$d" rev-parse --short HEAD 2>/dev/null || echo "none")
  c_cnt=$(find "$d" -maxdepth 4 -type f \( -name '*.c' -o -name '*.h' \) ! -path '*/.git/*' | wc -l)
  py_cnt=$(find "$d" -maxdepth 4 -type f -name '*.py' ! -path '*/.git/*' | wc -l)
  sh_cnt=$(find "$d" -maxdepth 4 -type f \( -name '*.sh' -o -path '*/qubes-rpc/*' -o -path '*/vm-systemd/*' \) ! -path '*/.git/*' | wc -l)
  printf "%-34s sha=%-10s C/H=%-4s PY=%-4s SH=%-4s\n" "$name" "$sha" "$c_cnt" "$py_cnt" "$sh_cnt" >> "$OUT/inventory.txt"
done
cat "$OUT/inventory.txt"

# Run cppcheck (C/C++ security/memory/null/bounds) and bandit (Python security) in parallel across repos
analyze_repo() {
  local d="$1"
  local name=$(basename "$d")
  local rdir="$OUT/$name"
  mkdir -p "$rdir"

  # C/C++ cppcheck
  if find "$d" -maxdepth 4 -type f -name '*.c' ! -path '*/.git/*' | grep -q .; then
    cppcheck --enable=warning,performance,portability --inconclusive --quiet --force       --template='{file}:{line}: [{severity}:{id}] {message}'       -i "$d/.git" -i "$d/fuzz" "$d" > "$rdir/cppcheck.txt" 2>&1 || true
  fi

  # Python bandit (medium/high confidence & severity focus, full json too)
  if find "$d" -maxdepth 4 -type f -name '*.py' ! -path '*/.git/*' | grep -q .; then
    /srv/qubes-lab/.venv/bin/bandit -r "$d" -x "$d/.git,$d/tests,$d/test" -ll -f txt -o "$rdir/bandit.txt" >/dev/null 2>&1 || true
    /srv/qubes-lab/.venv/bin/bandit -r "$d" -x "$d/.git,$d/tests,$d/test" -ll -f json -o "$rdir/bandit.json" >/dev/null 2>&1 || true
  fi

  # Shell / C dangerous sink quick index (for manual/LLM deep audit seeding)
  rg -n --no-heading --glob '!.git' --glob '!*test*'     '(system\(|popen\(|strcpy\(|strcat\(|sprintf\(|gets\(|scanf\(|memcpy\(|memmove\(|alloca\(|shell=True|eval |exec\(|pickle\.loads|yaml\.load\(|mktemp|/tmp/|chmod 777|setuid|setgid|chown|chroot|realpath|lstat)'     "$d" > "$rdir/sinks.txt" 2>/dev/null || true

  local cc=$(wc -l < "$rdir/cppcheck.txt" 2>/dev/null || echo 0)
  local bn=$(grep -c ">> Issue:" "$rdir/bandit.txt" 2>/dev/null || echo 0)
  local sk=$(wc -l < "$rdir/sinks.txt" 2>/dev/null || echo 0)
  echo "SCANNED $name cppcheck=$cc bandit_med_high=$bn sinks=$sk"
}
export -f analyze_repo
export OUT

ls -1d "$REPOS"/* | xargs -P 16 -I{} bash -c 'analyze_repo "$@"' _ {}

echo "STATIC_ANALYSIS_DONE"
