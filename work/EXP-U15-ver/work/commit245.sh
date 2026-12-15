#!/bin/bash
set -eu
cd /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/src/security-misc
ID="-c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com"
BASE=3e4f1daed7ed948a8f8736bf43e70fae9c16368c
git checkout -q master
git branch -D u15-pam-su-l 2>/dev/null || true; git checkout -q -b u15-pam-su-l $BASE
F="usr/libexec/security-misc/pam_only_if_su#security-misc-shared"
python3 /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/mkpatch02.py "$F"
bash -n "$F" && shellcheck "$F" && echo "02: bash -n + shellcheck clean"
git $ID commit -q -a -F /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/msg02.txt
mkdir -p /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/finding-02/patch; git format-patch -1 --stdout > /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/finding-02/patch/0001-pam_only_if_su-also-match-the-su-l-PAM-service.patch
git log -1 --format='02: %H %an <%ae>' ; git diff --stat HEAD~1 HEAD | tail -1
git branch -D u15-fm-shim-newline 2>/dev/null || true; git checkout -q -b u15-fm-shim-newline $BASE
python3 /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/mkpatch04.py "usr/lib/python3/dist-packages/fm_shim_frontend/fm_shim_frontend.py#security-misc-shared" ci/tests/fm_shim_frontend/test_property.py
python3 -m py_compile "usr/lib/python3/dist-packages/fm_shim_frontend/fm_shim_frontend.py#security-misc-shared" ci/tests/fm_shim_frontend/test_property.py && echo "04: py_compile ok"
find . -name __pycache__ -not -path "./.git/*" -exec rm -rf {} + 2>/dev/null || true
git $ID commit -q -a -F /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/msg04.txt
mkdir -p /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/finding-04/patch; git format-patch -1 --stdout > /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/finding-04/patch/0001-fm_shim_frontend-reject-newlines-in-the-resolved-path-too.patch
git log -1 --format='04: %H %an <%ae>' ; git diff --stat HEAD~1 HEAD | tail -1
git branch -D u15-remount-secure 2>/dev/null || true; git checkout -q -b u15-remount-secure $BASE
git apply --index /srv/qubes-lab/runs/completion-20261212/EXP-U15/finding-05/patch/0001-remount-secure-fix-level-1-check-default-and-cmdline.patch
bash -n "usr/bin/remount-secure#security-misc-shared" && shellcheck -x "usr/bin/remount-secure#security-misc-shared" && echo "05: bash -n + shellcheck clean"
git $ID commit -q -F /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/msg05.txt
mkdir -p /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/finding-05/patch; git format-patch -1 --stdout > /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/finding-05/patch/0001-remount-secure-fix-level-1-check-default-and-cmdline-level.patch
git log -1 --format='05: %H %an <%ae>' ; git diff --stat HEAD~1 HEAD | tail -1
echo "--- do 02 and 04 apply to 54.2-1 (current stable)?"
git checkout -q 54.2-1
for b in u15-pam-su-l u15-fm-shim-newline; do if git diff $BASE $b | git apply --check - 2>/dev/null; then echo "$b: applies to 54.2-1"; else echo "$b: does NOT apply to 54.2-1"; fi; done
git checkout -q master
git status --short | head -5; echo "status clean check done"
