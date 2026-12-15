#!/bin/sh
cd /srv/qubes-lab/tracker || exit 1
echo "HEAD $(git rev-parse HEAD) $(git log -1 --format=%cI)"
echo "===== the two pages at HEAD vs the copies the patch was built on"
git show HEAD:proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md | sha256sum
git show HEAD:proofs/README.md | sha256sum
echo "===== every tracked file that mentions the issue, the PR or the proof folder (ops/ and generated pages listed apart)"
git grep -n -I -l -E "qubes-issues/issues/11414|qubes-issues#11414|qubes-core-admin/pull/1033|qubes-core-admin#1033|backup-restore-default-dispvm" HEAD -- . | sed 's/^HEAD://' | sort
echo "===== mentions outside ops/, docs/submissions.md and the proof folder"
git grep -n -I -E "qubes-issues/issues/11414|qubes-issues#11414|qubes-core-admin/pull/1033|qubes-core-admin#1033|backup-restore-default-dispvm" HEAD -- . ':!ops' ':!docs/submissions.md' ':!proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm' | sed 's/^HEAD://' | cut -c1-260
echo "===== 'default_dispvm' with restore or paranoid in README.md, advisories, docs (not ops)"
git grep -n -I -i -E "default_dispvm.{0,120}(restore|paranoid)|(restore|paranoid).{0,120}default_dispvm" HEAD -- README.md advisories docs ':!docs/submissions.md' | sed 's/^HEAD://' | cut -c1-260 | head -n 12
echo "===== tracker working tree clean?"; git status --short | head -5; echo "(end)"
