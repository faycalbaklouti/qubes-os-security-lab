#!/bin/bash
# usage: check-spec-files.sh <tree-dir>
# Lists Python files under qubes/ that setup.py installs but rpm_spec/core-dom0.spec.in does not package.
# rpmbuild fails on any such file ("Installed (but unpackaged) file(s) found").
set -u
cd "$1" || exit 2
echo "# host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) tier=source check"
echo "# tree=$1 commit=$(git rev-parse HEAD) dirty=$(git status --porcelain | wc -l)"
missing=0
for f in $(git ls-files 'qubes/*.py' 'qubes/**/*.py'; git ls-files --others --exclude-standard 'qubes/*.py' 'qubes/**/*.py'); do
  grep -qF "%{python3_sitelib}/$f" rpm_spec/core-dom0.spec.in && continue
  d=$(dirname "$f")
  grep -qE "^(%dir )?%\{python3_sitelib\}/$d/?\$" rpm_spec/core-dom0.spec.in && grep -qE "^%\{python3_sitelib\}/$d/\*" rpm_spec/core-dom0.spec.in && continue
  echo "UNPACKAGED $f"
  missing=$((missing + 1))
done
echo "unpackaged_python_files=$missing"
[ "$missing" -eq 0 ]
