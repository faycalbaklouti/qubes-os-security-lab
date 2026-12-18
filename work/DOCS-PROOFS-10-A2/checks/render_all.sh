#!/bin/bash
set -u
phase=${1:?before or after}
L=/srv/lanes/DOCS-PROOFS-10-A2
T=$L/tracker
out=$L/render-full/$phase
mkdir -p "$out" "$L/checks"
: > "$L/checks/$phase-render-check.txt"
: > "$L/checks/$phase-style.txt"
(cd "$L/img" && find . -name '*.png' | while read -r p; do cp "$p" "$T/proofs/$p"; done)
while read -r f; do
  n=$(basename "$(dirname "$f")")
  /srv/lanes/tools/render_md.py "$T/$f" --repo-root "$T" --out "$out/$n" > "$out/$n.render.log" 2>&1
  {
    echo "== $n"
    /srv/lanes/tools/render_md.py "$T/$f" --repo-root "$T" --check 2>&1
    echo "exit=$?"
  } >> "$L/checks/$phase-render-check.txt"
  {
    echo "== $n"
    ~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab "$T/$f" 2>&1
    echo "exit=$?"
  } >> "$L/checks/$phase-style.txt"
done < "$L/FILES.txt"
(cd "$T" && /srv/lanes/venv-render/bin/python "$L/checks/phone_tables.py" "$T" $(cat "$L/FILES.txt")) > "$L/checks/$phase-phone-tables.txt" 2>&1
(cd "$L/img" && find . -name '*.png' | sed 's#^\./#proofs/#') > "$L/checks/img-paths.txt"
(cd "$T" && GIT_LFS_SKIP_SMUDGE=1 git checkout -- $(cat "$L/checks/img-paths.txt") && git status --short | grep -v README.md | head -20)
echo "done $phase"
