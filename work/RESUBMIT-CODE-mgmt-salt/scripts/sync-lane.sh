#!/bin/bash
set -eu
L=/srv/lanes/RESUBMIT-CODE-mgmt-salt
R=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-mgmt-salt
cd $L
tar cf - \
  --exclude='PR-50/ctx/sibling-backup-dispvm.py' \
  NOTES.md PR-50 e2e scripts build/build-rpms.sh build/verify-rpms.sh build/lint.sh build/Containerfile \
  build/out/verify-rpms.log build/out/tree-c4bdb40c build/out/build-main.log build/out/build-fix.log build/out/build-revert.log \
  work/lint/out $(ls -d e2e-logs notes proof-for-publish SUMMARY.md 2>/dev/null) |
  ssh -o BatchMode=yes -o ConnectTimeout=20 aws "mkdir -p $R && tar xf - -C $R"
ssh -n -o BatchMode=yes -o ConnectTimeout=20 aws "cd $R && ls && du -sh ."
