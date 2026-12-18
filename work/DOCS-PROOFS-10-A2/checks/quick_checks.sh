#!/bin/bash
set -u
L=/srv/lanes/DOCS-PROOFS-10-A2
T=$L/tracker
cd "$L" && python3 checks/assemble.py $(cat checks/names.txt) | grep -v "fences not placed: none"
cd "$T" || exit 1
echo "-- verbatim"; python3 "$L/checks/verbatim_check.py" $(cat "$L/FILES.txt") | grep -v "^OK" || echo "all OK"
echo "-- numbers gone"; python3 "$L/checks/numbers.py" $(cat "$L/FILES.txt") | grep -v "gone \[\] " | sed 's/ | added.*//'
echo "-- link and table check"
for f in $(cat "$L/FILES.txt"); do /srv/lanes/tools/render_md.py "$f" --repo-root "$T" --check 2>&1 | grep -E "^(ERROR|WARN)"; done
echo "-- style"
: > "$L/checks/quick-style.txt"
for f in $(cat "$L/FILES.txt"); do
  echo "== $(basename "$(dirname "$f")")" >> "$L/checks/quick-style.txt"
  ~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab "$f" >> "$L/checks/quick-style.txt" 2>&1
done
awk '/^== /{n=$2} /^FAIL/ && !/model-name/ && !/lab qube name/ && !/public IP/{print "FAIL " n ": " $0} /^FAIL/{f++} /^WARN/{w++; if ($2 != "W11") nw++} END{print "FAIL", f, "WARN", w, "non-W11 WARN", nw}' "$L/checks/quick-style.txt" | cut -c1-220
