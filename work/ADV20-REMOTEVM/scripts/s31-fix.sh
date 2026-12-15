set -eu
cd /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qubes-core-qrexec
git config user.name faycalbaklouti
git config user.email 133955468+faycalbaklouti@users.noreply.github.com
git config commit.gpgsign false
git checkout -q -B fix/remotevm-transport-target origin/main
python3 /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/scripts/apply-fix.py .
git diff --stat
git diff -- qrexec/policy/parser.py
python3 - <<'PY'
import ast, pathlib
for f in ("qrexec/policy/parser.py", "qrexec/tests/policy/parser.py"):
    ast.parse(pathlib.Path(f).read_text()); print("syntax ok", f)
long = [(i + 1, len(l)) for i, l in enumerate(pathlib.Path("qrexec/policy/parser.py").read_text().splitlines()) if len(l) > 80]
print("lines over 80 in parser.py:", long)
PY
