#!/bin/bash
# Reproduce the qubes-doc Read the Docs PR build on current main (read-only clone).
set -u
W=/srv/lanes/STYLE-PROSE-DOCS-SEC/tmp/docbuild
rm -rf "$W" && mkdir -p "$W"
git clone -q --depth 1 https://github.com/QubesOS/qubes-doc.git "$W/qubes-doc"
cd "$W/qubes-doc" || exit 1
echo "HEAD $(git rev-parse HEAD)"
python3 -m venv "$W/venv" && . "$W/venv/bin/activate"
python -m pip install -q --upgrade pip setuptools >/dev/null 2>&1
python -m pip install -q --exists-action=w --no-cache-dir -r requirements.txt > "$W/pip.log" 2>&1
echo "PIP_RC=$?"
python -m sphinx --version
# Same command as the RTD PR build (fail_on_warning: true -> -W --keep-going)
python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . "$W/html" > "$W/build.log" 2>&1
echo "BUILD_RC=$?"
grep -c -i 'warning' "$W/build.log" | sed 's/^/WARNING_LINES=/'
tail -n 3 "$W/build.log"
python -m pip install -q sphinx-lint > /dev/null 2>&1
sphinx-lint -i .venv . > "$W/lint.log" 2>&1
echo "LINT_RC=$? LINT_LINES=$(wc -l < "$W/lint.log")"
head -n 5 "$W/lint.log"
echo "DOCBUILD_DONE"
