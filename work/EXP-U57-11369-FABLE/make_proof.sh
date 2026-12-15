#!/bin/bash
set -eu
SRC=/srv/qubes-lab/runs/completion-20261212/EXP-U57/proof-for-publish/QubesOS__qubes-issues__11369-recheck
DST=/srv/qubes-lab/runs/completion-20261212/EXP-U57-11369-FABLE/proof-for-publish/QubesOS__qubes-issues__11369-recheck
rm -rf "$DST"
mkdir -p "$DST"
cp -a "$SRC/logs" "$SRC/src" "$SRC/tables.md" "$SRC/results.json" "$DST/"
cd "$DST/src"
git mv -k u57_tx.c burst_tx.c 2>/dev/null || mv u57_tx.c burst_tx.c
mv u57lib.sh lib.sh
sed -i -e 's/u57_tx/burst_tx/g' -e 's#/root/recheck/u57lib\.sh#/root/recheck/lib.sh#g' -e 's/id=u57-\$2/id=recheck-$2/' *.sh *.c *.py
cd "$DST"
echo "left-over hits:"; grep -r -n -i "u57" . | head || true
echo "files: $(find . -type f | wc -l)"; du -sh .
for f in src/*.sh; do bash -n "$f" || echo "SYNTAX FAIL $f"; done; echo "bash -n done"
python3 -m py_compile src/*.py && echo "py_compile ok"; rm -rf src/__pycache__
cmp tables.md "$SRC/tables.md" && cmp results.json "$SRC/results.json" && echo "tables and results unchanged"
diff <(cd "$SRC" && find logs -type f | sort | xargs sha256sum) <(find logs -type f | sort | xargs sha256sum) && echo "logs byte-identical to the checked folder"
mkdir -p /tmp/u57f-tables && python3 src/make_tables.py logs /tmp/u57f-tables >/dev/null 2>&1; ls /tmp/u57f-tables; cmp /tmp/u57f-tables/tables.md tables.md && echo "make_tables.py reproduces tables.md"; cmp /tmp/u57f-tables/results.json results.json && echo "make_tables.py reproduces results.json"; rm -rf /tmp/u57f-tables
