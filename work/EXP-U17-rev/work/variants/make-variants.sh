#!/bin/bash
# Build the two patched variants of the shipped qubes-core-qrexec 4.3.15 parser.py
# from the real commit diffs, so the live run tests exactly those hunks.
set -euo pipefail
RUN=/srv/qubes-lab/runs/completion-20261212
V=$RUN/EXP-U17-rev/work/variants
REPO=$RUN/EXP-U17-rev/work/qubes-core-qrexec
OLDP=$RUN/EXP-U17-ver/patches/finding-02-qubes-core-qrexec.patch
cd "$V"
rm -rf t-rev t-old
mkdir -p t-rev/qrexec/policy t-old/qrexec/policy
cp parser.py.stock t-rev/qrexec/policy/parser.py
cp parser.py.stock t-old/qrexec/policy/parser.py
git -C "$REPO" diff af105736920a03d5ad1baa4c0406c67578404d20 2148ad7ff66428a5c7e8fe6dd71a64521836cf33 \
  -- qrexec/policy/parser.py > rev-parser.diff
python3 - "$OLDP" > old-parser.diff <<'PY'
import re
import sys

text = open(sys.argv[1], encoding="utf-8").read()
for part in re.split(r"(?m)^(?=diff --git )", text):
    if part.startswith("diff --git a/qrexec/policy/parser.py"):
        sys.stdout.write(part)
PY
(cd t-rev && patch -p1 --no-backup-if-mismatch < ../rev-parser.diff)
(cd t-old && patch -p1 --no-backup-if-mismatch < ../old-parser.diff)
cp t-rev/qrexec/policy/parser.py parser.py.rev-2148ad7
cp t-old/qrexec/policy/parser.py parser.py.old-aa6f9c8
rm -rf t-rev t-old
python3 -c 'import ast, sys; [ast.parse(open(f, encoding="utf-8").read()) for f in sys.argv[1:]]; print("AST_OK")' \
  parser.py.rev-2148ad7 parser.py.old-aa6f9c8
sha256sum parser.py.stock parser.py.rev-2148ad7 parser.py.old-aa6f9c8
