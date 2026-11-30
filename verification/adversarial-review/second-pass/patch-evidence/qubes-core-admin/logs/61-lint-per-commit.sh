#!/bin/bash
# lint every commit of the series with the CI commands (pylint .pylintrc on the series' files; black -l80 --check qubes)
R=/srv/qubes-lab/repos/qubes-core-admin; S=/srv/qubes-lab/runs/2026-11-30-hostile2/improve/qubes-core-admin/scratch; LW=$S/lintwt
files=$(git -C $R diff --name-only origin/main fix/security-hardening -- '*.py' | tr '\n' ' ')
[ -e $LW ] && git -C $R worktree remove --force $LW
git -C $R worktree add -q --detach $LW origin/main
for c in origin/main $(git -C $R rev-list --reverse origin/main..fix/security-hardening); do
  git -C $LW checkout -q --detach $c; cd $LW
  ex=""; for f in $files; do [ -f "$f" ] && ex="$ex $f"; done
  n=$(PYTHONPATH=$S/pkgs:test-packages:/srv/qubes-lab/repos/qubes-core-qrexec /srv/qubes-lab/.venv/bin/python -m pylint --rcfile=.pylintrc --reports=n --msg-template='{path}:{line}: {msg_id} {symbol}: {msg}' $ex 2>&1 | grep -cE '^qubes/')
  PYTHONPATH=$S/pkgs /srv/qubes-lab/.venv/bin/python -m black -l80 --check -q --extend-exclude artifacts/ qubes; b=$?
  echo "$(git rev-parse --short HEAD) $(git log -1 --format=%s | cut -c1-60): pylint findings on the series' files=$n, black -l80 --check qubes rc=$b"
done
cd /; git -C $R worktree remove --force $LW

